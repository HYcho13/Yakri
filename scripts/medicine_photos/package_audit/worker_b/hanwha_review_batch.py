"""Manual review of all 60 numbered source photos; no final identity approval."""
import csv,hashlib,html,json
from fetch import ROOT
from dongsung_review_batch import crop_box

MIXED={2,17,38,39,40,44,46,47,48,56,58,59,60}
AMBIGUOUS={29}

def run():
    rows=json.loads((ROOT/'hanwha_image_access.json').read_text())
    assert len(rows)==60
    output=[];parts=['<meta charset="utf-8"><h1>한화제약 포장 여백 CSS 후보</h1><p>목록 썸네일 원본 보존. 함량·제형·수량 최종 대조와 사용 허락 미확정.</p>']
    for index,row in enumerate(rows,1):
        a=row['imageAccess'];path=ROOT/a['file'];assert hashlib.sha256(path.read_bytes()).hexdigest()==a['sha256']
        eligible=index not in MIXED|AMBIGUOUS and len(row['possibleItemSeqs'])==1
        r={k:row[k] for k in ['manufacturer','productName','productPage','imageUrl','possibleItemSeqs','matchingEvidence']}
        r.update(index=index,reviewed=True,photoType='multiple_strength_composite' if index in MIXED else 'single_product_packaging_identity_ambiguous' if index in AMBIGUOUS else 'single_product_packaging',normalPackagingItemCountEligible=eligible,identityFullyCompared=False,rightsStatus='unconfirmed',termsEvidence='batch10_provider_terms.json',originalFile=a['file'],sourceHash=a['sha256'],imageDimensions=row['imageDimensions'],reviewEvidence='hanwha_batch10_sheet_1 through 5, every numbered image manually inspected',identityPending='MFDS code/strength/dosage form/package quantity comparison',resolutionLimitation='public product list thumbnail; larger source and small-label comparison pending')
        if eligible:
            box=crop_box(path,row['imageDimensions']);r.update(cropBox=box,cropStatus='outer_whitespace_css_candidate',cropRule='all non-white foreground incl shadows +12px; no original image edits')
            x,y,z,t=box;parts.append(f'<h2>{index}. {html.escape(row["productName"])}</h2><p>{box} · {row["imageDimensions"]}</p><a href="{html.escape(row["productPage"])}">출처</a><div style="position:relative;width:{z-x}px;height:{t-y}px;overflow:hidden"><img src="{a["file"]}" style="max-width:none;position:absolute;left:{-x}px;top:{-y}px"></div>')
        else:r['cropStatus']='deferred_multiple_strength_or_ambiguous_identity'
        output.append(r)
    (ROOT/'hanwha_visual_reviews.json').write_text(json.dumps(output,ensure_ascii=False,indent=2));(ROOT/'hanwha_crop_preview.html').write_text('\n'.join(parts))
    with (ROOT/'BATCH10_REVIEWS.csv').open('w',newline='',encoding='utf-8-sig') as f:
        writer=csv.DictWriter(f,fieldnames=list(output[0])+['cropBox','cropRule']);writer.writeheader();writer.writerows(output)
    checkpoint=json.loads((ROOT/'hanwha_image_checkpoint.json').read_text());checkpoint.update(visualReviewComplete=True,manufacturerComplete=False);(ROOT/'hanwha_image_checkpoint.json').write_text(json.dumps(checkpoint,indent=2))

if __name__=='__main__':run()
