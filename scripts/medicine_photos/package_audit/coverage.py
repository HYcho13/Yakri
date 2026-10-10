"""Rebuild coverage from evidence. Discovery references never count as published photos."""
import csv
import json
import math
from collections import Counter
from pathlib import Path

HERE = Path(__file__).parent
ROOT = HERE.parents[2]
PACKAGE_TYPES = {'box', 'bottle', 'box_and_contents', 'box_and_bottle', 'tube', 'bottle_and_contents', 'pouch', 'box_and_tube'}


def load(path, default):
    return json.loads(path.read_text()) if path.exists() else default



def deduplicate(candidates):
    references = {}
    for candidate in candidates:
        key = (candidate['manufacturer'], candidate['imageUrl'])
        old = references.get(key)
        if old is None:
            references[key] = dict(candidate)
            continue
        codes = sorted(set(old.get('possibleItemSeqs', [])) | set(candidate.get('possibleItemSeqs', [])))
        if not old.get('possibleItemSeqs') and candidate.get('possibleItemSeqs'):
            references[key] = dict(candidate)
        references[key]['possibleItemSeqs'] = codes
        if len(codes) > 1:
            references[key]['identityStatus'] = 'ambiguous_same_image_multiple_items'
    return list(references.values())


def build(items, candidates, reviews, published):
    codes = {item['itemSeq'] for item in items}
    linked = {code for candidate in candidates for code in candidate.get('possibleItemSeqs', [])} & codes
    inspected = {review['itemSeq'] for review in reviews if review.get('photoType') in PACKAGE_TYPES} & codes
    excluded = {review['itemSeq'] for review in reviews if review.get('photoType') in {'pill_only', 'mixed_product_family'}} & codes
    approved = {photo['itemSeq'] for photo in published if photo.get('rightsEvidence', '').strip()
                and photo.get('sourceUrl', '').startswith('https://')
                and photo.get('imageUrl', '').startswith('https://')
                and photo.get('reviewedAt')} & codes
    rows = []
    for item in items:
        code = item['itemSeq']
        state = ('published' if code in approved else 'visual_review_pending_identity_or_rights'
                 if code in inspected else 'reviewed_reference_not_single_product_packaging' if code in excluded
                 else 'candidate_pending_visual_review' if code in linked
                 else 'not_found_in_current_discovery')
        rows.append({'itemSeq': code, 'name': item['name'], 'manufacturer': item['manufacturer'],
                     'status': state})
    target = math.ceil(len(codes) * .95)
    return rows, {'denominatorScope': 'local_shared_photo_index_provisional_not_live_service_export',
                  'uniqueInventoryItems': len(codes), 'targetPercent': 95, 'targetItems': target,
                  'linkedCandidateItems': len(linked), 'visuallyInspectedItems': len(inspected),
                  'publishedItems': len(approved), 'publishedPercent': round(len(approved) / len(codes) * 100, 4) if codes else 0,
                  'remainingToTarget': max(0, target - len(approved))}


def main():
    items = load(ROOT / 'apps/patient_app/assets/data/medicine_photos.json', {})['items']
    candidates = load(HERE / 'candidates.json', [])
    # Different source pages and thumbnails are separate references, not separate medicines.
    unique = deduplicate(candidates)
    reviews = load(HERE / 'visual_reviews.json', [])
    published = load(ROOT / 'apps/patient_app/assets/data/medicine_package_photos.json', {})['items']
    rows, coverage = build(items, unique, reviews, published)
    (HERE / 'coverage.json').write_text(json.dumps(coverage, ensure_ascii=False, indent=2))
    (HERE / 'unique_candidates.json').write_text(json.dumps(unique, ensure_ascii=False, indent=2))
    queue = [c for c in unique if c.get('possibleItemSeqs')]
    (HERE / 'identity_review_queue.json').write_text(json.dumps(queue, ensure_ascii=False, indent=2))
    with (HERE / 'coverage_items.csv').open('w', newline='') as output:
        writer = csv.DictWriter(output, fieldnames=['itemSeq', 'name', 'manufacturer', 'status'])
        writer.writeheader()
        writer.writerows(rows)
    summary = load(HERE / 'summary.json', {})
    summary.update({'imageChecks': dict(Counter(c['status'] for c in load(HERE / 'image_checks.json', []))),'uniqueImageReferences': len(unique), 'uniqueNameMatchedCandidates': len(queue),
                    'visuallyInspectedPackages': sum(r.get('photoType') in PACKAGE_TYPES for r in reviews),
                    'visuallyInspectedReferences': len(reviews),
                    'reviewedPhotoTypes': dict(Counter(r.get('photoType', 'unreviewed') for r in reviews)),
                    'boxesOrBoxesAndContents': sum(r.get('photoType') in {'box', 'box_and_contents', 'box_and_bottle'} for r in reviews),
                    'bottles': sum(r.get('photoType') == 'bottle' for r in reviews), 'approvedPublishedPackagePhotos': coverage['publishedItems'],
                    'pageChecks': dict(Counter(c['status'] for c in load(HERE / 'page_checks.json', []))),
                    'coverage': coverage})
    (HERE / 'summary.json').write_text(json.dumps(summary, ensure_ascii=False, indent=2))
    print(json.dumps(coverage, ensure_ascii=False))


if __name__ == '__main__':
    main()
