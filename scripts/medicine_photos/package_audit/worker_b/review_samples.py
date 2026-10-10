"""Write visually checked samples and CSS-only crop previews; originals unchanged."""
import html
import json
from pathlib import Path
from fetch import ROOT
from PIL import Image

samples = [
    ('760', '201508272', '까스앤프리츄정80밀리그램(시메티콘)', '17d816aa-57f9-45f5-a0ec-0cec1e27b853.jpg', '12정', '시메티콘 80mg', [72,52,343,248]),
    ('1484', '201602427', '나인나인정', '193881b7-ebf4-4748-81de-87d81b5b8688.jpg', '100정', '28성분 복합제; 전체 성분량 MFDS 대조 대기', [112,19,329,288]),
    ('330', '199202073', '나졸액(케토코나졸)', '9ebd2fb5-18e6-444c-9239-31c54a98b714.png', '90mL', '케토코나졸; 함량 MFDS 대조 대기', [140,16,315,287]),
]
ledger = json.loads((ROOT / 'requests.json').read_text())
reviews = []
cards = []
for product_id, item, name, filename, pack, strength, box in samples:
    url = 'https://common.hanmi.co.kr/upfile/ces/product/' + filename
    request = ledger[url]
    with Image.open(ROOT / request['file']) as image:
        width, height = image.size
    x, y, right, bottom = box
    row = dict(itemSeq=item, name=name, manufacturer='한미약품(주)', productPage=f'https://www.hanmi.co.kr/business/product/finder/detail-{product_id}.hm',
               imageUrl=url, photoType='single_product_box', visualReviewedAt='2026-09-27', packageLabel=pack, width=width, height=height,
               identityStatus='candidate_name_manufacturer_strength_pack_evidence_not_code_confirmed', strengthEvidence=strength,
               packagingEvidence='official detail 포장단위 and visible box label; inventory code is a candidate, not source-site MFDS mapping',
               cropPixelsXYXY=box, cropNormalizedXYWH=[x/width,y/height,(right-x)/width,(bottom-y)/height],
               cropStatus='outer_margin_candidate_visual_review_required', cropBasis='white outer margins only, 10px beyond detected content/shadow; preserve full text and logos',
               rightsStatus='permission_unconfirmed', rightsEvidenceUrl='https://www.hanmi.co.kr/business/product/finder/list.hm', publishStatus='not_approved', originalSha256=request['sha256'])
    reviews.append(row)
    cards.append(f'<article><h2>{html.escape(name)} / {item}</h2><p>{html.escape(strength)} · {pack} · 권리/품목코드 최종 대조 대기</p><div class="pair"><div><p>원본</p><img width="400" height="300" src="{request["file"]}"></div><div><p>여백 크롭 후보 {box}</p><div style="width:{right-x}px;height:{bottom-y}px;overflow:hidden"><img style="max-width:none;transform:translate(-{x}px,-{y}px)" width="{width}" height="{height}" src="{request["file"]}"></div></div></div><a href="{row["productPage"]}">공식 상세</a></article>')
(ROOT / 'visual_reviews.json').write_text(json.dumps(reviews,ensure_ascii=False,indent=2))
(ROOT / 'crop_preview.html').write_text('<!doctype html><meta charset="utf-8"><title>Worker B private crop review</title><style>body{font:14px system-ui;background:#eee;color:#222;padding:24px}article{padding:24px;background:white;margin-bottom:24px}.pair{display:flex;gap:40px;flex-wrap:wrap}img{object-fit:contain}</style><h1>비공개 검수 · 원본 픽셀 불변 / 사용 승인 아님</h1>'+''.join(cards))
print('3 sample reviews and CSS crop previews saved')
