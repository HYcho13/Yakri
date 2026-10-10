import csv
import json
import html
from fetch import ROOT

def write_report():
    candidates = json.loads((ROOT / 'candidates.json').read_text())
    reviews = json.loads((ROOT / 'visual_reviews.json').read_text())
    assignments = json.loads((ROOT / 'assigned_manufacturers.json').read_text())['manufacturers']
    inventory = list(csv.DictReader((ROOT.parent / 'inventory.csv').open(encoding='utf-8-sig')))
    linked = {seq for row in candidates for seq in row['possibleItemSeqs']}
    metrics = dict(candidateLinkedItems=len(linked), normalPackagePhotoConfirmedItems=len({row['itemSeq'] for row in reviews}),
                   itemIdentityComparisonCompletedItems=0, cropPreparedItems=len({row['itemSeq'] for row in reviews}), reuseTermsConfirmedItems=0,
                   candidateUrlCount=len({row['imageUrl'] for row in candidates}), decodedImageUrls=sum(bool(row.get('width')) for row in candidates),
                   note='Names/families are candidates only; decoded images are not visually confirmed packaging. No public reuse grant verified.')
    (ROOT / 'summary.json').write_text(json.dumps(metrics,ensure_ascii=False,indent=2))
    gallery = []
    for row in candidates:
        if row.get('localOriginal'):
            gallery.append(f'<article><img loading="lazy" src="{html.escape(row["localOriginal"])}"><h2>{html.escape(row["productName"])}</h2><p>{html.escape(str(row["possibleItemSeqs"]))}</p><p>{html.escape(row["identityStatus"])} · 육안 미분류 · 재사용 미승인</p><a href="{html.escape(row["productPage"])}">공식 상세</a></article>')
    (ROOT / 'gallery.html').write_text('<!doctype html><meta charset="utf-8"><title>Worker B private packaging classification</title><style>body{font:13px system-ui;background:#eee;padding:24px}.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(250px,1fr));gap:12px}article{background:white;padding:12px;overflow-wrap:anywhere}img{width:100%;height:210px;object-fit:contain}h2{font-size:15px}</style><h1>원본 이미지 비공개 분류 대기 — 확보 완료 아님</h1><div class="grid">'+''.join(gallery)+'</div>')
    fields = sorted({key for row in candidates for key in row})
    with (ROOT / 'candidates.csv').open('w',encoding='utf-8-sig',newline='') as file:
        writer = csv.DictWriter(file,fieldnames=fields); writer.writeheader()
        writer.writerows({key:json.dumps(value,ensure_ascii=False) if isinstance(value,(list,dict)) else value for key,value in row.items()} for row in candidates)
    target_names = {row['manufacturer'] for row in assignments[:5]}
    unresolved = [dict(row, reviewReason='candidate_not_finally_verified' if row['itemSeq'] in linked else 'no_candidate_in_current_pass_not_proof_of_no_photo') for row in inventory if row['manufacturer'] in target_names]
    (ROOT / 'unconfirmed_items.json').write_text(json.dumps(unresolved,ensure_ascii=False,indent=2))
    products = json.loads((ROOT / 'hanmi_products.json').read_text())
    (ROOT / 'missing_image_references.json').write_text(json.dumps([
        {'manufacturer':'한미약품(주)', 'siteProductId':row['prodSeq'], 'name':row['prodNm'],
         'reason':'public_list_sysFileNm_empty; site fallback symbol is not product packaging; detail not yet checked'}
        for row in products if not row.get('sysFileNm')], ensure_ascii=False, indent=2))
    providers = [
        dict(manufacturer='한미약품(주)',domain='www.hanmi.co.kr',identityEvidence='main.hm manufacturer name/contact/footer and product links to common.hanmi.co.kr',status='public_catalog_complete_image_access_pass', bulkRoute='/business/product/finder/listAjax.hm?page=N',catalogProducts=384,catalogPages=43,sampleProducts=['760','1484','330'],rightsStatus='permission_unconfirmed',rightsEvidence='©Hanmi Pharm.Co.,Ltd. All Rights Reserved.',rightsUrl='https://www.hanmi.co.kr/business/product/finder/list.hm'),
        dict(manufacturer='하나제약(주)',domain='www.hanaph.co.kr',identityEvidence='https://www.hanaph.co.kr/investment/financeInfo.do; KRX https://kind.krx.co.kr/external/2023/08/11/001167/20230811003259/11012.htm',status='stopped_two_TLS_handshake_failures',sampleProducts=[],rightsStatus='unverified',reason='robots and homepage SSLV3_ALERT_HANDSHAKE_FAILURE; no TLS bypass; photos not declared absent'),
        dict(manufacturer='대웅바이오(주)',domain='www.daewoongbio.co.kr',identityEvidence='homepage company/contact/product navigation',status='stopped_image_host_403',bulkRoute='/api/product/list?pcateNo=2&page=N&category=2',listMetadata={'professional':188,'pages':16},sampleProducts=['177','175','179'],rightsStatus='unverified',rightsUrl='https://www.daewoongbio.co.kr/ko/privacy',reason='admin.daewoongbio.co.kr/robots.txt HTTP403; image requests not made; main-site metadata not packaging proof'),
        dict(manufacturer='(주)유한양행',domain='www.yuhan.co.kr',identityEvidence='existing official sources.json',status='stopped_robots_disallow_all',sampleProducts=[],rightsStatus='unverified',rightsUrl='https://www.yuhan.co.kr/robots.txt',reason='User-agent * Disallow /; no impersonation of allowed crawlers'),
        dict(manufacturer='(주)마더스제약',domain='www.motherspharm.com',identityEvidence='KHIDI https://www.khidi.or.kr/board/view?linkId=48740806&menuId=MENU02294; cached homepage company footer',status='stopped_web_403',sampleProducts=[],rightsStatus='unverified',rightsUrl='https://www.motherspharm.com/',reason='web tool 403 via https://errdoc.gabia.io/403.html, local GET previously200; no choosing different client to continue. motherspharm.co.kr is a different company and not used.')
    ]
    (ROOT / 'providers.json').write_text(json.dumps(providers,ensure_ascii=False,indent=2))
    lines = ['# Worker B — 첫 담당 제조사 5곳 조사 결과', '', '고정 목록: 원래 데이터 행 2·4·6·8·10. 다른 작업자와 공통 원장은 수정하지 않았다.', '', '| 구분 | 고유 품목 수 |','|---|---:|']
    lines += [f'| {label} | {metrics[key]} |' for label,key in [('후보 연결 품목','candidateLinkedItems'),('정상 포장 사진 확인 품목','normalPackagePhotoConfirmedItems'),('품목 대조 완료','itemIdentityComparisonCompletedItems'),('크롭 준비','cropPreparedItems'),('공개 재사용 조건 확인 완료','reuseTermsConfirmedItems')]]
    lines += ['', f'후보 URL {metrics["candidateUrlCount"]}개, 디코딩 이미지 {metrics["decodedImageUrls"]}개는 확보 완료 수가 아니다. 시각 검수는 3표본만 완료; 품목 코드·함량·제형·포장수량 전체 대조와 사용 허용은 미확정.', '', '## 제조사별 결과']
    lines += [f'- **{row["manufacturer"]}**: {row["status"]}. '+row.get('reason','공개 목록 384제품 수집, 목록의 의료기기·복수함량 이미지도 미승인 후보로 구분. 제품 상세·포장 표본3개 확인.') for row in providers]
    lines += ['', '## 검수와 출처', '- `candidates.json/csv`: 출처 페이지·원본 URL·가능 품목코드·매칭 근거·접근/치수/해시. 사이트 제품 번호는 MFDS 품목코드가 아니다.', '- `visual_reviews.json`: 박스 표본3건, 12정·100정·90mL 육안 표기 및 상세 포장 근거. 나인나인 전체 성분량/나졸 함량 등 공식 허가자료 대조 대기.', '- `crop_preview.html`: 바깥 흰 여백만 CSS로 가리는 비공개 후보. 원본 바이트·제품 글자·색·그림·상표 보존. 공개 등록/이미지 재게시 승인 아님.', '- `providers.json`, `stopped_hosts.json`, `requests.json`: 공식 도메인/일괄 경로/조건·실패 증거. 개인정보 방침은 사진 이용 허락이 아니다.', '- `unconfirmed_items.json`: 첫5곳 임시 색인 전체를 유지. 조회 실패를 미제공으로 단정하지 않음.', '', '## 재개', '```sh','python3 scripts/medicine_photos/package_audit/worker_b/harvest.py --catalog','python3 scripts/medicine_photos/package_audit/worker_b/harvest.py --images 500','python3 scripts/medicine_photos/package_audit/worker_b/review_samples.py','python3 scripts/medicine_photos/package_audit/worker_b/report.py','python3 -m unittest discover -s scripts/medicine_photos/package_audit/worker_b -p "test_*.py"','```', '', '목록/응답은 캐시와 체크포인트로 재요청하지 않음. 403/429·robots 금지·반복 오류는 자동 재시도하지 않는다. 중단 제공처는 원인 해결/승인 근거 확보 후 주 담당이 검토해야 하며 stop 파일을 임의 제거하지 않는다.', '', '## 다음 배치', '원래 순번12 휴온스 →14 알리코→16 동구바이오→18 대원→20 제뉴원. 첫5곳 결과 저장 뒤 다음5곳 공식 도메인·일괄 경로 준비에 이어간다. 전체 짝수 제조사 수집 완료가 아니다. 실제 앱/웹 등록은 주 담당의 통합 검수 후 별도 진행한다.']
    (ROOT / 'REPORT.md').write_text('\n'.join(lines)+'\n')
    print(json.dumps(metrics,ensure_ascii=False))

if __name__ == '__main__': write_report()
