"""Manual package classification and conservative outer-frame CSS crop proposals."""
import hashlib,html,json
from PIL import Image
from fetch import ROOT

EXCLUDED={15,42,44,52,56,58,64}

def run():
    rows=json.loads((ROOT/'yuyu_image_access.json').read_text());samples={x['imageUrl']:x for x in json.loads((ROOT/'batch8_yuyu_sample_reviews.json').read_text())}
    output=[];parts=['<meta charset="utf-8"><h1>유유제약 원본 보존 크롭 후보</h1><p>회색 촬영 배경: 표본5개 수동 좌표, 나머지는 검수한 외곽4px만 보수적으로 가림. 추가 크롭·품목 전체대조·권리 미확정.</p>']
    for i,row in enumerate(rows,1):
        result={k:row[k] for k in ['manufacturer','productName','productPage','imageUrl','possibleItemSeqs']};eligible=i not in EXCLUDED and len(row['possibleItemSeqs'])==1
        result.update(index=i,reviewed=True,photoType='multiple_strength_family_photo_excluded' if i==64 else 'single_product_packaging_identity_ambiguous' if i in EXCLUDED else 'single_product_packaging',normalPackagingItemCountEligible=eligible,identityFullyCompared=False,rightsStatus='unconfirmed',originalFile=row['imageAccess']['file'],sourceHash=row['imageAccess']['sha256'],imageDimensions=row['imageDimensions'],termsEvidence='batch8_yuyu_provider_terms.json')
        if eligible:
            sample=samples.get(row['imageUrl']);w,h=row['imageDimensions'];box=sample['cropBox'] if sample else [4,4,w-4,h-4]
            result.update(cropBox=box,cropStatus='outer_background_css_candidate',cropRule='manual sample bounds or visually clear outer4px border only; no color/text edits; more aggressive crop deferred')
            a,b,c,d=box;parts.append(f'<h2>{i}. {html.escape(row["productName"])}</h2><p>{box} · {w}×{h}</p><div style="position:relative;width:{c-a}px;height:{d-b}px;overflow:hidden"><img src="{result["originalFile"]}" style="max-width:none;position:absolute;left:{-a}px;top:{-b}px"></div>')
        else:result['cropStatus']='deferred_identity_or_multiple_strength'
        assert hashlib.sha256((ROOT/result['originalFile']).read_bytes()).hexdigest()==result['sourceHash']
        output.append(result)
    (ROOT/'yuyu_visual_reviews.json').write_text(json.dumps(output,ensure_ascii=False,indent=2));(ROOT/'yuyu_crop_preview.html').write_text('\n'.join(parts))

if __name__=='__main__':run()
