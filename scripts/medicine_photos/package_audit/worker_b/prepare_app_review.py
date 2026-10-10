"""Consolidate Worker B package reviews without converting candidates to approvals."""
import csv,hashlib,json
from urllib.parse import urlparse
from fetch import ROOT

FILES=['visual_reviews.json','batch2_sample_reviews.json','huons_batch_visual_reviews.json','batch3_visual_reviews.json','batch5_packaging_reviews.json','batch5_austin_reviews.json','batch6_choa_reviews.json','choa_visual_reviews.json','yuyu_visual_reviews.json','dongsung_visual_reviews.json','hanwha_visual_reviews.json']

def run():
    inventory={r['itemSeq']:r for r in csv.DictReader((ROOT.parent/'inventory.csv').open(encoding='utf-8-sig'))}
    ledger=json.loads((ROOT/'requests.json').read_text());output={}
    for file in FILES:
        for row in json.loads((ROOT/file).read_text()):
            eligible=row.get('normalPackagingItemCountEligible',file=='visual_reviews.json' or file=='batch2_sample_reviews.json' and row['photoType']!='pill_only')
            codes=row.get('possibleItemSeqs',row.get('officialMappedItemSeqs',[row['itemSeq']] if 'itemSeq' in row else []))
            if not eligible or len(codes)!=1:continue
            code=codes[0];access=row.get('imageAccess',ledger.get(row['imageUrl'],{}))
            original=row.get('originalFile',access.get('file'));digest=row.get('sourceHash',row.get('originalSha256',access.get('sha256')))
            dims=row.get('imageDimensions',[row.get('width'),row.get('height')])
            if original:
                actual=hashlib.sha256((ROOT/original).read_bytes()).hexdigest()
                assert not digest or actual==digest
                digest=actual
            box=row.get('cropBox',row.get('cropPixelsXYXY'));crop=row.get('cropNormalizedXYWH')
            if box and all(dims):
                a,b,c,d=box;w,h=dims;assert 0<=a<c<=w and 0<=b<d<=h
                crop=[a/w,b/h,(c-a)/w,(d-b)/h]
            result=dict(itemSeq=code,name=inventory[code]['name'],manufacturer=row['manufacturer'],imageUrl=row['imageUrl'],sourceUrl=row['productPage'],originalFile=original,sourceHash=digest,width=dims[0],height=dims[1],crop=crop,packageLabel=row.get('packageLabel',row.get('visualPackLabel',row.get('visiblePackLabel',''))),strengthEvidence=row.get('strengthEvidence',row.get('visibleStrengthEvidence','')),photoType=row['photoType'],sourceReviewFiles=[file],identityApproved=False,rightsApproved=False,appEligible=False,remainingChecks=['exact_product_strength_form_package_comparison','public_app_display_permission','crop_and_cache_permission'],candidateEvidence=row.get('matchingEvidence',row.get('packagingEvidence','')),officialInsuranceCode=row.get('insuranceCode',''))
            key=(code,row['imageUrl'])
            if key in output:
                output[key]['sourceReviewFiles'].append(file)
            else:output[key]=result
    rows=list(output.values())
    (ROOT/'app_review_bundle.json').write_text(json.dumps(dict(schemaVersion=1,scope='worker_b private staging only',items=rows),ensure_ascii=False,indent=2))
    with (ROOT/'app_review_bundle.csv').open('w',encoding='utf-8-sig',newline='') as handle:
        writer=csv.DictWriter(handle,fieldnames=list(rows[0]));writer.writeheader();writer.writerows(rows)
    print('unique items',len({r['itemSeq'] for r in rows}),'image variants',len(rows),'providers',len({r['manufacturer'] for r in rows}))

if __name__=='__main__':run()
