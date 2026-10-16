"""Offline OCR evaluation and draft logistic regression; Python standard library only."""
import argparse
from collections import Counter
import hashlib
import json
import math
from pathlib import Path
import unicodedata

FEATURES = ('blur_score', 'contrast', 'skew_degrees', 'text_height_px', 'candidate_count')
STATUSES = {'ok', 'recognition_error', 'timeout', 'permission', 'unavailable', 'image_read', 'invalid_result', 'cleanup', 'unexpected'}


def norm(text):
    # Preserve dose, punctuation and case: do not hide medically relevant errors.
    return ' '.join(unicodedata.normalize('NFC', text).split())


def distance(a, b):
    row = list(range(len(b) + 1))
    for i, x in enumerate(a, 1):
        nxt = [i]
        for j, y in enumerate(b, 1):
            nxt.append(min(nxt[-1] + 1, row[j] + 1, row[j - 1] + (x != y)))
        row = nxt
    return row[-1]


def wilson(successes, total):
    if total == 0:
        return None
    z = 1.959963984540054
    p = successes / total
    d = 1 + z*z / total
    m = (p + z*z/(2*total)) / d
    h = z*math.sqrt(p*(1-p)/total + z*z/(4*total*total)) / d
    return [max(0, m-h), min(1, m+h)]


def validate(rows):
    seen = set()
    for r in rows:
        if not isinstance(r, dict):
            raise ValueError('Each record must be an object')
        for k in ('sample_id', 'group_id', 'platform', 'status', 'truth_names', 'predicted_names'):
            if k not in r:
                raise ValueError(f'Missing field: {k}')
        if not isinstance(r['sample_id'], str) or not r['sample_id'] or r['sample_id'] in seen:
            raise ValueError('sample_id must be nonempty and unique')
        seen.add(r['sample_id'])
        if not isinstance(r['group_id'], str) or not r['group_id']:
            raise ValueError('group_id must be nonempty')
        if r['platform'] not in ('ios', 'android') or r['status'] not in STATUSES:
            raise ValueError('Invalid platform or status')
        for k in ('truth_names', 'predicted_names'):
            if not isinstance(r[k], list) or any(not isinstance(v, str) or not norm(v) for v in r[k]):
                raise ValueError('Names must be nonempty strings')
        if not r['truth_names']:
            raise ValueError('Medicine evaluation needs nonempty ground truth')
        if r['status'] != 'ok' and r['predicted_names']:
            raise ValueError('Failed runs must not contain successful predictions')
        if ('truth_text' in r) != ('predicted_text' in r):
            raise ValueError('CER requires both text fields')
        if 'truth_text' in r and (not isinstance(r['truth_text'], str) or not isinstance(r['predicted_text'], str) or not norm(r['truth_text'])):
            raise ValueError('Invalid CER text fields')
    return rows


def exact(r):
    return r['status'] == 'ok' and Counter(map(norm, r['truth_names'])) == Counter(map(norm, r['predicted_names']))


def evaluate(rows):
    validate(rows)
    n = len(rows)
    if not n:
        return {'status': 'no_data', 'samples': 0, 'accuracy': None, 'confidence_interval_95': None}
    tp = truth = predicted = edits = chars = cer_n = 0
    for r in rows:
        t, p = Counter(map(norm, r['truth_names'])), Counter(map(norm, r['predicted_names']))
        tp += sum((t & p).values()); truth += sum(t.values()); predicted += sum(p.values())
        if 'truth_text' in r:
            a, b = norm(r['truth_text']), norm(r['predicted_text'])
            edits += distance(a, b); chars += len(a); cer_n += 1
    # Repeated images of one prescription are correlated. Unit for CI is group.
    groups = {}
    for r in rows:
        groups.setdefault(r['group_id'], []).append(r)
    group_ok = sum(all(exact(r) for r in group) for group in groups.values())
    ok = sum(exact(r) for r in rows)
    completed = [r for r in rows if r['status'] == 'ok']
    return {'status': 'measured', 'samples': n, 'groups': len(groups),
            'prescription_exact_accuracy': ok/n, 'prescription_error_rate': 1-ok/n,
            'recognition_completed_samples': len(completed),
            'recognition_completed_exact_accuracy': sum(exact(r) for r in completed)/len(completed) if completed else None,
            'group_all_captures_exact_accuracy': group_ok/len(groups),
            'group_exact_wilson_95': wilson(group_ok, len(groups)),
            'interval_assumption': 'Independent representative prescription groups; no population guarantee',
            'name_precision': tp/predicted if predicted else None, 'name_recall': tp/truth,
            'character_error_rate': edits/chars if chars else None, 'cer_samples': cer_n,
            'exception_counts': dict(Counter(r['status'] for r in rows if r['status'] != 'ok'))}


def features(r):
    f = r.get('features', {})
    vals = [f.get(k) for k in FEATURES]
    if any(isinstance(v, bool) or not isinstance(v, (int, float)) or not math.isfinite(v) for v in vals):
        raise ValueError('Training requires all finite numeric quality features')
    if any(v < 0 for k, v in zip(FEATURES, vals) if k != 'skew_degrees'):
        raise ValueError('Non-angle features must be nonnegative')
    bounds = [(0, 1_000_000), (0, 255), (-90, 90), (0, 8192), (0, 20)]
    if any(not lo <= v <= hi for v,(lo,hi) in zip(vals,bounds)):
        raise ValueError('Quality feature out of supported range')
    return vals


def sigmoid(x):
    return 1/(1+math.exp(-max(-35, min(35, x))))


def train(rows):
    validate(rows)
    if len({r['platform'] for r in rows}) > 1:
        raise ValueError('Train separate iOS and Android models')
    rows = [r for r in rows if r['status'] == 'ok']
    groups = sorted({r['group_id'] for r in rows}, key=lambda x: hashlib.sha256(x.encode()).hexdigest())
    if len(groups) < 20:
        raise ValueError('Need at least 20 distinct prescription groups; this is a tooling minimum, not a clinical validation target')
    test_groups = set(groups[:max(4, len(groups)//5)])
    tr = [r for r in rows if r['group_id'] not in test_groups]
    te = [r for r in rows if r['group_id'] in test_groups]
    if any(len({int(not exact(r)) for r in split}) < 2 for split in (tr, te)):
        raise ValueError('Both train and held-out groups need correct and incorrect examples')
    xs = [features(r) for r in tr]; ys = [int(not exact(r)) for r in tr]
    means = [sum(v[j] for v in xs)/len(xs) for j in range(len(FEATURES))]
    scales = [math.sqrt(sum((v[j]-means[j])**2 for v in xs)/len(xs)) or 1 for j in range(len(FEATURES))]
    def vector(r):
        return [1] + [(v-m)/s for v,m,s in zip(features(r),means,scales)]
    x = [vector(r) for r in tr]; w = [0.]*(len(FEATURES)+1)
    for _ in range(2000):
        grad = [0.]*len(w)
        for v,y in zip(x,ys):
            err = sigmoid(sum(a*b for a,b in zip(w,v))) - y
            for j in range(len(w)): grad[j] += err*v[j]/len(x)
        w = [a-.05*(g + (.01*a if j else 0)) for j,(a,g) in enumerate(zip(w,grad))]
    probs = [sigmoid(sum(a*b for a,b in zip(w,vector(r)))) for r in te]
    labels = [int(not exact(r)) for r in te]
    # Brier and log loss evaluate probabilities; 0.5 is an untuned reference only.
    brier = sum((p-y)**2 for p,y in zip(probs,labels))/len(te)
    loss = -sum(y*math.log(max(p,1e-12))+(1-y)*math.log(max(1-p,1e-12)) for p,y in zip(probs,labels))/len(te)
    baseline = sum(ys)/len(ys)
    return {'schema_version': 1, 'kind': 'logistic_regression', 'state': 'offline_draft_not_for_app',
            'target': 'needs_manual_review', 'features': FEATURES, 'means': means, 'scales': scales, 'weights': w,
            'train_samples': len(tr), 'test_samples': len(te), 'train_groups': len(groups)-len(test_groups), 'test_groups': len(test_groups),
            'holdout_brier': brier, 'holdout_log_loss': loss,
            'baseline_brier': sum((baseline-y)**2 for y in labels)/len(labels),
            'review_recall_at_0_5': sum(p>=.5 and y==1 for p,y in zip(probs,labels))/sum(labels),
            'note': 'No automatic name correction; held-out evaluation is not calibration or deployment approval'}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('command', choices=['evaluate', 'train'])
    parser.add_argument('input', type=Path)
    parser.add_argument('output', type=Path)
    a = parser.parse_args()
    try:
        rows = [json.loads(line) for line in a.input.read_text().splitlines() if line.strip()]
        if a.command == 'train': result = train(rows)
        else:
            result = evaluate(rows)
            result['by_platform'] = {p: evaluate([r for r in rows if r['platform']==p]) for p in ('ios','android')}
        a.output.write_text(json.dumps(result, ensure_ascii=False, indent=2)+'\n')
    except (ValueError, OSError, TypeError):
        # Do not emit the input record, image path, prescription text or JSON parse content.
        parser.exit(2, 'OCR quality tool failed: check schema, sample counts and file permissions.\n')


if __name__ == '__main__': main()
