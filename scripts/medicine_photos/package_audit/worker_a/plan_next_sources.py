"""Rank existing manufacturer candidates by observed box-photo yield.

This is an acquisition planning aid, not a coverage or publication report.
"""
import json
from collections import Counter, defaultdict
from pathlib import Path

HERE = Path(__file__).parent
BOX_KINDS = {'box', 'box_and_bottle', 'box_and_contents'}


def main():
    candidates = json.loads((HERE / 'candidates.json').read_text())
    checks = json.loads((HERE / 'sample_checks.json').read_text())
    reviews = json.loads((HERE / 'visual_reviews.json').read_text())
    by_maker = defaultdict(list)
    for row in candidates:
        by_maker[row['manufacturer']].append(row)
    checked_urls = {row['imageUrl'] for row in checks}
    reviewed = defaultdict(list)
    for row in reviews:
        reviewed[row['manufacturer']].append(row)
    failures = defaultdict(Counter)
    for row in checks:
        if row['status'] == 'failed':
            reason = row.get('reason') or str(row.get('httpStatus') or row.get('error'))
            failures[row['manufacturer']][reason] += 1

    makers = []
    for maker, rows in by_maker.items():
        pending = len({row['imageUrl'] for row in rows} - checked_urls)
        seen = reviewed[maker]
        box_count = sum(row['photoType'] in BOX_KINDS for row in seen)
        sample_count = len(seen)
        robots_blocked = failures[maker]['robots_disallowed'] >= 3
        makers.append({
            'manufacturer': maker,
            'remainingCandidateUrls': pending,
            'visuallyReviewedReferences': sample_count,
            'boxVisibleReferences': box_count,
            'observedBoxYield': round(box_count / sample_count, 4) if sample_count else None,
            'robotsBlockedSample': robots_blocked,
            'failedByReason': dict(failures[maker]),
            'estimatedAdditionalBoxes': None if robots_blocked or not sample_count else
                                        round(pending * box_count / sample_count),
        })
    makers.sort(key=lambda row: (
        row['robotsBlockedSample'],
        -(row['estimatedAdditionalBoxes'] if row['estimatedAdditionalBoxes'] is not None else -1),
        -row['remainingCandidateUrls'],
    ))
    output = {
        'note': ('Observed visual yield is source selection only. It does not '
                 'predict approvals, usage rights or 18,000-item coverage. '
                 'Repeated robots denials are a stop condition.'),
        'makers': makers,
    }
    (HERE / 'source_yield_plan.json').write_text(
        json.dumps(output, ensure_ascii=False, indent=2) + '\n')
    for row in makers:
        if row['remainingCandidateUrls']:
            print(row['manufacturer'], row['remainingCandidateUrls'],
                  row['visuallyReviewedReferences'], row['boxVisibleReferences'],
                  row['estimatedAdditionalBoxes'],
                  'robots_blocked' if row['robotsBlockedSample'] else '')


if __name__ == '__main__':
    main()
