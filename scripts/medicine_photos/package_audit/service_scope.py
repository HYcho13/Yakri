"""Reconcile public catalogue codes without guessing unmatched product identities."""
import json
from collections import defaultdict
from pathlib import Path

HERE = Path(__file__).parent
ROOT = HERE.parents[2]


def reconcile(codes, photos, easy):
    codes = set(codes)
    index = defaultdict(set)
    for item in photos:
        for code in item.get('insuranceCodes', []):
            index[code].add(item['itemSeq'])
    matched = {code: next(iter(index[code])) for code in codes if len(index[code]) == 1}
    ambiguous = {code: sorted(index[code]) for code in sorted(codes) if len(index[code]) > 1}
    unresolved = sorted(codes - matched.keys() - ambiguous.keys())
    mapped_items = set(matched.values())
    easy_items = {item['itemSeq'] for item in easy}
    union = mapped_items | easy_items
    return {
        'serviceDatabaseRows': len(codes),
        'uniquelyMappedInsuranceCodes': len(matched),
        'mappedMfdsItems': len(mapped_items),
        'ambiguousInsuranceCodes': len(ambiguous),
        'unmappedInsuranceCodes': len(unresolved),
        'easySnapshotItems': len(easy_items),
        'overlapMfdsItems': len(easy_items & mapped_items),
        'knownUnionMfdsItems': len(union),
        'unresolvedServiceRows': len(unresolved) + len(ambiguous),
        # Unresolved rows may overlap other items: this is a planning upper bound.
        'conservativeTargetUnits': len(union) + len(unresolved) + len(ambiguous),
        'provisionalPhotoIndexItems': len(photos),
        'ambiguousCodes': ambiguous,
        'unmappedCodes': unresolved,
    }, sorted(union)


def main():
    codes = json.loads((HERE / 'service_product_codes.json').read_text())
    photos = json.loads((ROOT / 'apps/patient_app/assets/data/medicine_photos.json').read_text())['items']
    easy = json.loads((HERE / 'easy_target_snapshot.json').read_text())
    review, targets = reconcile(codes, photos, easy)
    review['reviewedAt'] = '2026-09-27'
    review['snapshotScope'] = 'DB 2026-09-27 read-only export (all 22,045 active); e약은요 2026-09-26 snapshot; current photo-index crosswalk. Not a final live MFDS denominator.'
    (HERE / 'service_scope_review.json').write_text(json.dumps(review, ensure_ascii=False, indent=2) + '\n')
    (HERE / 'target_item_seqs.json').write_text(json.dumps(targets) + '\n')
    print({key: value for key, value in review.items() if key not in {'ambiguousCodes', 'unmappedCodes'}})


if __name__ == '__main__':
    main()
