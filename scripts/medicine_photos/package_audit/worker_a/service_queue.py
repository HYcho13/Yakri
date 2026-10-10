"""Use the existing MFDS-to-insurance crosswalk for service review candidates."""
import csv
import json
from pathlib import Path
HERE=Path(__file__).parent
ROOT=HERE.parents[3]

def build_queue(candidates, images, index, service_codes):
    by_item={r['itemSeq']:r for r in index}
    by_url={r['imageUrl']:r for r in images if r['status']=='valid_image'}
    rows=[]
    for candidate in candidates:
        original=by_url.get(candidate['imageUrl'])
        if not original: continue
        for item_seq in candidate['possibleItemSeqs']:
            item=by_item.get(item_seq)
            if not item: continue
            codes=sorted(set(item['insuranceCodes']) & set(service_codes))
            for code in codes:
                rows.append({'serviceCode':code,'itemSeq':item_seq,'manufacturer':candidate['manufacturer'],'productLabel':candidate['productLabel'],'referenceName':item['name'],'imageUrl':candidate['imageUrl'],'productUrl':candidate['productUrl'],'localFile':original['localFile'],'status':'candidate_only_identity_quantity_rights_pending'})
    return rows

def build_easy_queue(candidates, images, easy):
    by_item={r['itemSeq']:r for r in easy}
    by_url={r['imageUrl']:r for r in images if r['status']=='valid_image'}
    rows=[]
    for candidate in candidates:
        original=by_url.get(candidate['imageUrl'])
        if not original: continue
        for item_seq in candidate['possibleItemSeqs']:
            item=by_item.get(item_seq)
            if not item or item['entpName'] != candidate['manufacturer']:continue
            rows.append({'serviceCode':'easy:'+item_seq,'itemSeq':item_seq,'manufacturer':candidate['manufacturer'],'productLabel':candidate['productLabel'],'referenceName':item['itemName'],'imageUrl':candidate['imageUrl'],'productUrl':candidate['productUrl'],'localFile':original['localFile'],'status':'candidate_only_identity_quantity_rights_pending'})
    return rows

def main():
    candidates=json.loads((HERE/'candidates.json').read_text())
    checks=json.loads((HERE/'sample_checks.json').read_text())
    items=json.loads((ROOT/'apps/patient_app/assets/data/medicine_photos.json').read_text())['items']
    codes=json.loads((HERE.parent/'service_product_codes.json').read_text())
    easy=json.loads((HERE.parent/'easy_target_snapshot.json').read_text())
    rows=build_queue(candidates,checks,items,codes)+build_easy_queue(candidates,checks,easy)
    crops=json.loads((HERE/'crop_proposals.json').read_text())
    crop_keys={(r['imageUrl'],r['productLabel']) for r in crops}
    package_candidates=[r for r in candidates if (r['imageUrl'],r['productLabel']) in crop_keys]
    package_rows=build_queue(package_candidates,checks,items,codes)+build_easy_queue(package_candidates,checks,easy)
    fields=['serviceCode','itemSeq','manufacturer','productLabel','referenceName','imageUrl','productUrl','localFile','status']
    with (HERE/'service_candidate_review_queue.csv').open('w') as output:
        writer=csv.DictWriter(output,fieldnames=fields);writer.writeheader();writer.writerows(rows)
    with (HERE/'package_crop_service_review_queue.csv').open('w') as output:
        writer=csv.DictWriter(output,fieldnames=fields);writer.writeheader();writer.writerows(package_rows)
    summary={'proposedPackageMfdsItems':len({r['itemSeq'] for r in package_rows}),'proposedPackageServiceCodes':len({r['serviceCode'] for r in package_rows}),'candidateRows':len(rows),'candidateServiceCodes':len({r['serviceCode'] for r in rows}),'candidateMfdsItems':len({r['itemSeq'] for r in rows}),'published':0,'note':'Insurance codes joined through MFDS crosswalk; easy: identifiers are e약은요 snapshot MFDS codes. Unique MFDS items deduplicate overlap. Candidates include pills and mixed packages; not coverage or identity approval.'}
    (HERE/'service_queue_summary.json').write_text(json.dumps(summary,ensure_ascii=False,indent=2)+'\n')
    print(summary)

if __name__=='__main__':main()
