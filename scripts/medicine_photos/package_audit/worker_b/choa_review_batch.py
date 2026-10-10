"""Manual visual decisions, conservative whitespace-only CSS previews."""
import hashlib,html,json
from PIL import Image,ImageChops
from fetch import ROOT

PACKAGING={1,2,3,4,5,7,9,10,11,12,13,14,17,18,19,20,22,23,
27,30,32,33,34,36,37,39,40,41,42,43,47,49,51,52,56,57,58,
61,62,64,66,67,68,69,70,71,72,73,74,75,76,77,78,79,81,82,83,84,
85,86,87,88,89,90,91,92,93}
PILLS={8,15,16,21,24,25,26,28,29,31,35,38,45,46,48,50,53,54,55,59,60,63,65,80,94,95}
AMBIGUOUS={6,44}

def run():
    rows=json.loads((ROOT/'choa_image_access.json').read_text());output=[];parts=['<meta charset="utf-8"><h1>조아 포장 검수: 원본 보존·외곽 여백 후보</h1><p>품목 전체 대조 및 재사용 권리 미확정</p>']
    for i,row in enumerate(rows,1):
        result={k:row[k] for k in ['manufacturer','productName','productPage','imageUrl','possibleItemSeqs']}
        reviewed=i in PACKAGING|PILLS|AMBIGUOUS
        eligible=i in PACKAGING and len(row['possibleItemSeqs'])==1
        result.update(reviewed=reviewed,photoType='packaging' if i in PACKAGING else 'pill_only' if i in PILLS else 'multi_product_promotion_excluded' if i==44 else 'strength_ambiguous' if i in AMBIGUOUS else 'pending_visual_review',normalPackagingItemCountEligible=eligible,identityFullyCompared=False,rightsStatus='unconfirmed',index=i)
        if reviewed and row['imageAccess'].get('status')==200:
            result.update(originalFile=row['imageAccess']['file'],sourceHash=row['imageAccess']['sha256'])
        if eligible:
            path=ROOT/result['originalFile'];assert hashlib.sha256(path.read_bytes()).hexdigest()==result['sourceHash']
            with Image.open(path) as image:
                image=image.convert('RGB');w,h=image.size;mask=ImageChops.difference(image,Image.new('RGB',image.size,'white')).convert('L').point(lambda p:255 if p>5 else 0);a,b,c,d=mask.getbbox();box=[max(0,a-12),max(0,b-12),min(w,c+12),min(h,d+12)]
            result.update(cropBox=box,cropStatus='outer_whitespace_css_preview',cropRule='all non-white pixels plus 12px safety margin; retain text, marks and shadows')
            a,b,c,d=box;parts.append(f'<h2>{i}. {html.escape(row["productName"])}</h2><p>{box} · {w}×{h}</p><div style="width:{c-a}px;height:{d-b}px;overflow:hidden;position:relative"><img src="{result["originalFile"]}" style="max-width:none;position:absolute;left:{-a}px;top:{-b}px"></div>')
        output.append(result)
    (ROOT/'choa_visual_reviews.json').write_text(json.dumps(output,ensure_ascii=False,indent=2));(ROOT/'choa_crop_preview.html').write_text('\n'.join(parts))

if __name__=='__main__':run()
