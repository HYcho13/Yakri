"""Report references separately from files, code candidates and approvals."""
import csv
import json
from collections import Counter
from pathlib import Path
HERE = Path(__file__).parent

def main():
    candidates = json.loads((HERE / 'candidates.json').read_text())
    checks = json.loads((HERE / 'sample_checks.json').read_text())
    images = [r for r in checks if r['status'] == 'valid_image']
    current = {(r['imageUrl'],r['productLabel']) for r in candidates}
    scoped = [r for r in images if (r['imageUrl'],r['productLabel']) in current]
    reviews = json.loads((HERE / 'visual_reviews.json').read_text())
    excluded_hashes = {r['sha256'] for r in reviews if r['photoType'] in {
        'non_product_placeholder', 'identity_mismatch',
        'non_medicine_scope_review_pending', 'contents_only',
        'third_party_watermark_review_pending',
        'manufacturer_mismatch_review_pending',
        'package_artwork_review_pending',
        'product_status_review_pending',
        'package_identity_review_pending'}}
    eligible_hashes = {r['sha256'] for r in scoped} - excluded_hashes
    pill_hashes = {r['sha256'] for r in reviews if r['photoType'] == 'pill_only'}
    package_hashes = eligible_hashes - pill_hashes
    crops = json.loads((HERE / 'crop_proposals.json').read_text())
    box_crops = [r for r in crops if r['photoType'] in
                 {'box', 'box_and_bottle', 'box_and_contents'}]
    reviewed = {(r['imageUrl'], r['productLabel']) for r in reviews}
    summary = {
        'date': '2026-09-28', 'candidateReferences': len(candidates),
        'candidateItemCodes': len({i for r in candidates for i in r['possibleItemSeqs']}),
        'downloadChecks': len(checks), 'validImageReferences': len(images),
        'uniqueOriginalFiles': len({r['sha256'] for r in images}),
        'downloadedCurrentCandidateReferences': len(scoped),
        'uniqueCurrentCandidateFiles': len({r['sha256'] for r in scoped}),
        'targetUniqueCandidateFiles': 5000,
        'visuallyRejectedFiles': len({r['sha256'] for r in scoped} & excluded_hashes),
        'uniqueCandidateFilesExcludingVisualRejects': len(eligible_hashes),
        'knownPillOnlyFiles': len(eligible_hashes & pill_hashes),
        'uniquePackageCandidateFiles': len(package_hashes),
        'remainingToFileTarget': max(0, 5000 - len(package_hashes)),
        'downloadedOtherSourceReferences': len(images)-len(scoped),
        'downloadedCandidateItemCodes': len({i for r in candidates if r['imageUrl'] in {x['imageUrl'] for x in images} for i in r['possibleItemSeqs']}),
        'failedDownloads': sum(r['status'] == 'failed' for r in checks),
        'visualReviewedReferences': len(reviews),
        'pendingScopedVisualReviewReferences': sum((r['imageUrl'],r['productLabel']) not in reviewed for r in scoped),
        'unreviewedImageReferences': sum((r['imageUrl'],r['productLabel']) not in reviewed for r in images),
        'visualTypes': dict(Counter(r['photoType'] for r in reviews)),
        'cropProposals': len(crops), 'published': 0, 'identityApproved': 0, 'rightsApproved': 0,
        'targetDistinctMedicineItems': 18000,
        'approvedDistinctMedicineItems': 0,
        'remainingDistinctMedicineItems': 18000,
        'visuallyConfirmedBoxPhotoReferences': len(box_crops),
        'visuallyConfirmedBoxPhotoFiles': len({r['sha256'] for r in box_crops}),
        'visuallyConfirmedPackageOrContainerFiles': len({r['sha256'] for r in crops}),
        'byManufacturer': dict(Counter(r['manufacturer'] for r in images)),
    }
    (HERE / 'summary.json').write_text(json.dumps(summary, ensure_ascii=False, indent=2) + '\n')
    with (HERE / 'candidates.csv').open('w') as output:
        writer = csv.DictWriter(output, fieldnames=['manufacturer','productLabel','productUrl','imageUrl','possibleItemSeqs'])
        writer.writeheader()
        writer.writerows({k: ';'.join(r[k]) if k == 'possibleItemSeqs' else r[k] for k in writer.fieldnames} for r in candidates)
    # A durable review queue includes every downloaded image without claiming approval.
    queue = [r for r in scoped if (r['imageUrl'],r['productLabel']) not in reviewed]
    (HERE / 'pending_visual_review.json').write_text(json.dumps(queue,ensure_ascii=False,indent=2)+'\n')
    print(json.dumps(summary,ensure_ascii=False))

if __name__ == '__main__':
    main()
