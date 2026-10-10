"""Offline preflight handoff from cached public pages. No network."""
import html
import json
import re
from urllib.parse import urljoin
from fetch import ROOT

ledger = json.loads((ROOT / 'requests.json').read_text())
batch = json.loads((ROOT / 'next_batch.json').read_text())
routes = {
    12: 'https://www.huons.com/kor/home.php?go=item.list',
    14: 'https://www.arlico.co.kr/sub_products/list.php?cate=search',
    16: 'https://www.dongkoo.co.kr/',
    18: 'https://www.daewonpharm.com/products/sub02_01.jsp?mb=02&mm=22&ms=221&lang=1',
    20: 'https://www.genuone.kr/shop.php',
}
candidates = []
for provider in batch['discovery']:
    url = routes[provider['priority']]
    provider['productListUrl'] = url
    provider['accessEvidence'] = ledger.get(url, {'status':None, 'error':'robots_unverified_or_deferred'})
    provider['sampleGate'] = 'pending_3_to_5_images_and_identity_checks_before_batch'
    response = ledger.get(url)
    if not response or not response.get('file'): continue
    text = (ROOT / response['file']).read_text(errors='replace')
    for link, body in re.findall(r'<a[^>]+href=["\x27]([^"\x27]+)["\x27][^>]*>([\s\S]*?)</a>', text, re.I):
        if 'item.view' not in link and '/view.php?' not in link: continue
        image = re.search(r'<img[^>]+src=["\x27]([^"\x27]+)',body,re.I)
        if not image: continue
        name = re.search(r'alt=["\x27]([^"\x27]*)',body,re.I)
        plain = re.sub(r'\s+', ' ', html.unescape(re.sub('<[^>]+>', ' ', body))).strip()
        candidates.append({'manufacturer':provider['manufacturer'], 'productPage':urljoin(url,html.unescape(link)),
                           'imageUrl':urljoin(url,html.unescape(image.group(1))), 'nameEvidence':name.group(1) if name and name.group(1) else plain,
                           'identityStatus':'not_compared', 'photoType':'unreviewed', 'accessStatus':'not_requested', 'rightsStatus':'unconfirmed'})
    provider['routeStatus'] = 'public_list_cached_no_batch_started'
batch['status'] = 'first5_report_saved_next5_preflight_done_samples_pending'
batch['notes'] = 'Dongkoo HTTPS certificate hostname mismatch; do not disable verification. Daewon previous common 404 image evidence retained. Genuone Crawl-delay60 respected for subsequent requests; shop may require login, never bypass.'
(ROOT / 'next_batch.json').write_text(json.dumps(batch,ensure_ascii=False,indent=2))
(ROOT / 'next_batch_candidates.json').write_text(json.dumps(candidates,ensure_ascii=False,indent=2))
(ROOT / 'NEXT_BATCH.md').write_text('# 다음 담당5곳 체크포인트\n\n'+ '\n'.join(f'- {p["priority"]} {p["manufacturer"]}: {p["productListUrl"]}; {p["accessEvidence"].get("status")}; {p["sampleGate"]}' for p in batch['discovery'])+'\n\n먼저 next_batch_candidates.json의 제조사별3~5 표본 상세·이미지를 fetch.py로 조회하고 inventory와 함량·제형·포장을 대조한 뒤 목록 페이지네이션 어댑터를 추가한다. 아직 다음5곳 전 제품 수집 완료가 아니다.\n\nfetch.py는 완료 URL을 재사용하고 robots/403/429/TLS 실패를 우회하지 않는다. 제뉴원은 최소60초 간격; 로그인 필요 페이지는 중단한다. 대원은 기존404 원장을 먼저 읽고 같은 실패 URL을 재요청하지 않는다.\n')
print(f'{len(candidates)} next-batch URL references, unlinked/unreviewed; not counted as first-batch success')
