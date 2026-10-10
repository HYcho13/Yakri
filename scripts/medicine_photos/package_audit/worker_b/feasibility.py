"""Offline service-scope and photo feasibility review; never writes shared files."""
import csv
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent
SHARED = ROOT.parent


def load(name):
    return json.loads((SHARED / name).read_text())


def write_csv(name, rows, fields):
    with (ROOT / name).open('w', newline='', encoding='utf-8-sig') as handle:
        writer = csv.DictWriter(handle, fieldnames=fields)
        writer.writeheader()
        writer.writerows(rows)


def classify(item, service_ids, candidate_ids, visual_ids):
    # Neither a live catalog listing nor database active flag proves supply.
    return {
        'itemSeq': item['itemSeq'], 'name': item.get('name', ''),
        'manufacturer': item.get('manufacturer', ''),
        'serviceScope': 'identified_service_target' if item['itemSeq'] in service_ids else 'photo_index_only_not_excluded',
        'circulationStatus': 'unverified', 'circulationEvidenceUrl': '',
        'usageCount': '', 'usageStatus': 'no_aggregate_usage_export',
        'candidateLinked': item['itemSeq'] in candidate_ids,
        'visualPackagingConfirmed': item['itemSeq'] in visual_ids,
        'identityApproved': False, 'rightsApproved': False,
        'workTier': ('service_visual_sample_identity_rights_review' if item['itemSeq'] in service_ids and item['itemSeq'] in visual_ids
                     else 'service_candidate_review' if item['itemSeq'] in service_ids and item['itemSeq'] in candidate_ids
                     else 'service_provider_inventory_request' if item['itemSeq'] in service_ids
                     else 'scope_reconciliation'),
    }


def run():
    targets = set(load('target_item_seqs.json'))
    scope = load('service_scope_review.json')
    with (SHARED / 'inventory.csv').open(encoding='utf-8-sig') as handle:
        inventory = {row['itemSeq']: row for row in csv.DictReader(handle)}
    for row in load('easy_target_snapshot.json'):
        inventory.setdefault(row['itemSeq'], {'itemSeq': row['itemSeq'], 'name': row['itemName'], 'manufacturer': row['entpName']})
    for code in targets:
        inventory.setdefault(code, {'itemSeq': code})
    candidates = json.loads((ROOT / 'candidates.json').read_text())
    visual = json.loads((ROOT / 'visual_reviews.json').read_text())
    linked = {code for row in candidates for code in row.get('possibleItemSeqs', [])}
    checked = {row['itemSeq'] for row in visual if row.get('photoType') in ('single_product_box', 'single_product_bottle', 'single_product_tube')}
    rows = [classify(item, targets, linked, checked) for item in inventory.values()]
    rows.sort(key=lambda row: (row['workTier'], row['manufacturer'], row['itemSeq']))
    write_csv('service_priority_items.csv', rows, list(rows[0]))
    write_csv('unresolved_service_codes.csv', [{'insuranceCode': code, 'status': 'official_crosswalk_required', 'excludeFromService': False} for code in scope['unmappedCodes']], ['insuranceCode', 'status', 'excludeFromService'])
    providers = json.loads((ROOT / 'providers.json').read_text())
    metrics = []
    for provider in providers:
        items = [row for row in rows if row['manufacturer'] == provider['manufacturer']]
        refs = [row for row in candidates if row['manufacturer'] == provider['manufacturer']]
        denominator = len(items)
        candidate_count = sum(row['candidateLinked'] for row in items)
        metrics.append({'manufacturer': provider['manufacturer'], 'inventoryItems': denominator,
                        'identifiedServiceItems': sum(row['itemSeq'] in targets for row in items),
                        'potentialLinkedItems': candidate_count,
                        'potentialLinkPercent': round(candidate_count / denominator * 100, 2) if denominator else None,
                        'visualPackagingItems': sum(row['visualPackagingConfirmed'] for row in items),
                        'identityApprovedItems': 0, 'reuseApprovedItems': 0,
                        'candidateImageUrls': len({row['imageUrl'] for row in refs}),
                        'accessStatus': provider['status'], 'estimatedAchievableCoveragePercent': None,
                        'note': 'Nonrandom discovery, name/family links only; access failures are unknown, not absence.'})
    write_csv('provider_feasibility.csv', metrics, list(metrics[0]))
    summary = {
        'scope': 'Existing 2026-09-27 service export, 2026-09-26 easy snapshot; no fresh DB export',
        'identifiedServiceItems': len(targets), 'unresolvedServiceRows': len(scope['unmappedCodes']),
        'retainedInventoryItems': len(inventory),
        'currentCirculationVerifiedItems': 0, 'aggregateUsageAvailable': False,
        'workerBServiceLinkedCandidateItems': len(targets & linked),
        'workerBServiceVisualPackagingItems': len(targets & checked),
        'workerBIdentityApprovedItems': 0, 'workerBReuseApprovedItems': 0,
        'achievableCoveragePercent': None,
        'reason': 'No item-level supply evidence, complete approved photo inventory, or reuse permission; do not extrapolate samples.',
        'providers': metrics,
        'inputsSha256': {name: hashlib.sha256((SHARED / name).read_bytes()).hexdigest() for name in ['inventory.csv', 'target_item_seqs.json', 'service_scope_review.json', 'worker_b/candidates.json', 'worker_b/visual_reviews.json']},
    }
    (ROOT / 'feasibility_summary.json').write_text(json.dumps(summary, ensure_ascii=False, indent=2))
    print(json.dumps({key: value for key, value in summary.items() if key not in ('providers', 'inputsSha256')}, ensure_ascii=False))


if __name__ == '__main__':
    run()
