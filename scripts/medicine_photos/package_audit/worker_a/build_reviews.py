"""Apply explicit visual decisions and propose conservative outer-margin frames."""
import json
from collections import Counter
from html import escape
from pathlib import Path
from PIL import Image, ImageChops

HERE = Path(__file__).parent


def margin_box(image):
    if image.mode in {'RGBA', 'LA'} or 'transparency' in image.info:
        rgba = image.convert('RGBA')
        alpha = rgba.getchannel('A')
        if alpha.getextrema()[0] == 0:
            box = alpha.getbbox()
            if box:
                return [max(0, box[0] - 8), max(0, box[1] - 8), min(image.width, box[2] + 8), min(image.height, box[3] + 8)]
    rgb = image.convert('RGB')
    delta = ImageChops.difference(rgb, Image.new('RGB', rgb.size, (255, 255, 255)))
    mask = delta.convert('L').point(lambda value: 255 if value > 12 else 0)
    box = mask.getbbox() or (0, 0, *rgb.size)
    return [max(0, box[0] - 8), max(0, box[1] - 8), min(rgb.width, box[2] + 8), min(rgb.height, box[3] + 8)]


def main():
    rows = [r for r in json.loads((HERE / 'sample_checks.json').read_text()) if r['status'] == 'valid_image']
    decisions = json.loads((HERE / 'review_decisions.json').read_text())
    # These decisions cover a frozen first batch. Additional downloads are unreviewed.
    rows = rows[:decisions['reviewedReferenceCount']]
    kinds = {number: kind for kind, numbers in decisions.items() if isinstance(numbers, list) for number in numbers}
    current = {(r['imageUrl'],r['productLabel']): r for r in json.loads((HERE / 'candidates.json').read_text())}
    reviews, crops = [], []
    for number, row in enumerate(rows, 1):
        if number not in kinds:
            continue
        kind = kinds[number]
        candidate = current.get((row['imageUrl'],row['productLabel']), row)
        record = {**row, 'possibleItemSeqs': candidate['possibleItemSeqs'], 'reviewIndex': number, 'photoType': kind, 'reviewedAt': decisions['reviewedAt'], 'reviewEvidence': f'review_sheets/sheet-{(number - 1) // 12}.png', 'identityStatus': 'candidate_name_only; MFDS code, strength and package quantity not approved', 'publicationStatus': 'not_published'}
        if kind == 'identity_mismatch':
            record['identityStatus'] = 'rejected: label says 듀비엠폴서방정 0.5/25/1000mg, image shows 듀비엠파정 0.5/25mg; identical sha256 to review 133'
        reviews.append(record)
        if kind in {'box', 'bottle', 'box_and_bottle', 'box_and_contents', 'pouch', 'tube'}:
            image = Image.open(HERE / row['localFile'])
            crops.append({**record, 'cropPixels': margin_box(image), 'cropStatus': 'proposed_outer_margin_only', 'originalBytesPreserved': True})
    (HERE / 'visual_reviews.json').write_text(json.dumps(reviews, ensure_ascii=False, indent=2) + '\n')
    (HERE / 'crop_proposals.json').write_text(json.dumps(crops, ensure_ascii=False, indent=2) + '\n')
    html = ['<!doctype html><html lang="ko"><meta charset="utf-8"><title>포장 사진 여백 검토</title><style>body{background:#edf3f3;color:#13242c;font:16px sans-serif;margin:32px}article{display:inline-block;vertical-align:top;width:350px;margin:12px;padding:20px;background:white;border-radius:20px}.crop{overflow:hidden;background:white}img{display:block}small{display:block;overflow-wrap:anywhere}</style><h1>원본 보존 · 바깥 여백 크롭 제안</h1><p>미공개 검토용. 품목·함량·수량·사용 조건 승인 전입니다.</p>']
    for row in crops:
        x, y, right, bottom = row['cropPixels']
        scale = min(320 / (right - x), 280 / (bottom - y))
        html.append(f'<article><h2>{escape(row["productLabel"])}</h2><div class="crop" style="width:{(right-x)*scale}px;height:{(bottom-y)*scale}px"><img src="{row["localFile"]}" style="width:{row["width"]*scale}px;transform:translate({-x*scale}px,{-y*scale}px)"></div><p>{row["cropPixels"]}</p><small>{escape(row["imageUrl"])}</small></article>')
    (HERE / 'crop_preview.html').write_text(''.join(html))
    print('Visual decisions', Counter(r['photoType'] for r in reviews), 'crop proposals', len(crops))


if __name__ == '__main__':
    main()
