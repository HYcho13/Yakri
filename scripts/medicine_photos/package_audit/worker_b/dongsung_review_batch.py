"""Contact-sheet reviewed classifications; original bytes retained, CSS crops only."""
import csv
import hashlib
import html
import json
from PIL import Image, ImageChops
from fetch import ROOT

PACKAGING = set(range(2, 7)) | set(range(12, 27)) | set(range(28, 32)) | set(range(33, 38))

def crop_box(path, dimensions):
    # Include all visible non-white pixels, including shadows and product markings.
    with Image.open(path) as source:
        rgba = source.convert('RGBA')
        white = Image.new('RGBA', rgba.size, 'white')
        white.alpha_composite(rgba)
        rgb = white.convert('RGB')
        difference = ImageChops.difference(rgb, Image.new('RGB', rgb.size, 'white'))
        mask = difference.convert('L').point(lambda value: 255 if value > 3 else 0)
        box = mask.getbbox()
    w, h = dimensions
    if box is None:
        return None
    a, b, c, d = box
    return [max(0, a-12), max(0, b-12), min(w, c+12), min(h, d+12)]

def run():
    rows = json.loads((ROOT/'dongsung_image_access.json').read_text())
    assert len(rows) == 74
    output = []
    parts = ['<meta charset="utf-8"><h1>동성제약 원본 보존 여백 크롭 후보</h1><p>품목 전체 대조와 재사용 권리 미확정. 원본 색상·글자·상표·그림자 보존.</p>']
    for index, row in enumerate(rows, 1):
        access = row['imageAccess']
        assert access['status'] == 200
        path = ROOT/access['file']
        assert hashlib.sha256(path.read_bytes()).hexdigest() == access['sha256']
        packaging = index in PACKAGING
        eligible = packaging and len(row['possibleItemSeqs']) == 1
        result = {k: row[k] for k in ['manufacturer','productName','productPage','imageUrl','possibleItemSeqs','matchingEvidence']}
        result.update(index=index, reviewed=True, photoType='single_product_packaging' if packaging else 'pill_only', normalPackagingItemCountEligible=eligible, identityFullyCompared=False, rightsStatus='unconfirmed', originalFile=access['file'], sourceHash=access['sha256'], imageDimensions=row['imageDimensions'], termsEvidence='batch9_provider_terms.json', reviewEvidence='dongsung_batch9_sheet_1.jpg through sheet_7.jpg; manually reviewed every numbered image', identityPending='MFDS code, printed strength, dosage form and each package quantity require final comparison')
        if eligible:
            box = crop_box(path, row['imageDimensions'])
            result.update(cropBox=box, cropStatus='outer_whitespace_css_candidate', cropRule='non-white foreground incl shadows +12px padding; original bytes unchanged')
            a,b,c,d = box
            parts.append(f'<h2>{index}. {html.escape(row["productName"])}</h2><p>{box} · {row["imageDimensions"]}</p><a href="{html.escape(row["productPage"])}">출처</a><div style="position:relative;width:{c-a}px;height:{d-b}px;overflow:hidden"><img src="{access["file"]}" style="max-width:none;position:absolute;left:{-a}px;top:{-b}px"></div>')
        else:
            result['cropStatus'] = 'excluded_pill_only' if not packaging else 'deferred_ambiguous_identity'
        output.append(result)
    (ROOT/'dongsung_visual_reviews.json').write_text(json.dumps(output, ensure_ascii=False, indent=2))
    (ROOT/'dongsung_crop_preview.html').write_text('\n'.join(parts))
    with (ROOT/'BATCH9_REVIEWS.csv').open('w', newline='', encoding='utf-8-sig') as handle:
        writer = csv.DictWriter(handle, fieldnames=list(output[0]) + ['cropBox','cropRule'])
        writer.writeheader()
        writer.writerows(output)
    checkpoint = json.loads((ROOT/'dongsung_image_checkpoint.json').read_text())
    checkpoint.update(visualReviewComplete=True, manufacturerComplete=False)
    (ROOT/'dongsung_image_checkpoint.json').write_text(json.dumps(checkpoint, indent=2))
    print('packaging references', sum(r['normalPackagingItemCountEligible'] for r in output), 'items', len({c for r in output if r['normalPackagingItemCountEligible'] for c in r['possibleItemSeqs']}))

if __name__ == '__main__':
    run()
