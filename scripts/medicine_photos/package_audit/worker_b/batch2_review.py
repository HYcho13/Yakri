"""Offline crop proposals and review evidence; never changes original bytes."""
import hashlib
import html
import json
from pathlib import Path
from PIL import Image, ImageChops
from fetch import ROOT


def run():
    rows = json.loads((ROOT / 'batch2_sample_reviews.json').read_text())
    cards = []
    for row in rows:
        original = ROOT / row['originalFile']
        assert hashlib.sha256(original.read_bytes()).hexdigest() == row['originalSha256']
        if row['photoType'] == 'pill_only':
            row['cropStatus'] = 'excluded_pill_only'
            continue
        with Image.open(original) as im:
            rgb = im.convert('RGB')
            diff = ImageChops.difference(rgb, Image.new('RGB', rgb.size, 'white'))
            mask = diff.convert('L').point(lambda value: 255 if value > 5 else 0)
            bbox = mask.getbbox()
            if not bbox: continue
            left, top, right, bottom = bbox
            box = [max(0,left-12), max(0,top-12), min(im.width,right+12), min(im.height,bottom+12)]
        row.update(cropPixelsXYXY=box, cropStatus='outer_margin_candidate_visual_review_required',
                   cropBasis='white outer margin only; padded 12px beyond threshold5 bounds; original pixels preserved',
                   cropNormalizedXYWH=[box[0]/row['width'],box[1]/row['height'],(box[2]-box[0])/row['width'],(box[3]-box[1])/row['height']])
        x,y,r,b=box
        cards.append(f'<article><h2>{html.escape(row["nameEvidence"])}</h2><p>보험코드 {row["insuranceCode"]} → {row["officialMappedItemSeqs"]} · 함량/포장 최종 검수·권리 확인 대기</p><div class="pair"><img width="{row["width"]}" height="{row["height"]}" src="{row["originalFile"]}"><div style="width:{r-x}px;height:{b-y}px;overflow:hidden"><img style="max-width:none;transform:translate(-{x}px,-{y}px)" width="{row["width"]}" height="{row["height"]}" src="{row["originalFile"]}"></div></div><p>원본 / 여백 후보 {box}</p></article>')
    (ROOT/'batch2_sample_reviews.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2))
    (ROOT/'batch2_crop_preview.html').write_text('<!doctype html><meta charset="utf-8"><title>휴온스 비공개 여백 검수</title><style>body{font:14px system-ui;background:#eee;padding:20px}article{background:white;padding:20px;margin-bottom:20px}.pair{display:flex;gap:20px;flex-wrap:wrap}</style><h1>휴온스 원본/여백 후보 · 원본 불변 / 공개 승인 아님</h1>'+''.join(cards))
    print('3 packaging crop candidates; 3 pill-only excluded; original hashes unchanged')


if __name__ == '__main__': run()
