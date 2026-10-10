"""Cumulative worker-only packaging counters; references never equal approvals."""
import csv
import json
from fetch import ROOT


def run():
    first = json.loads((ROOT/'candidates.json').read_text())
    huons = json.loads((ROOT/'huons_candidates.json').read_text())
    candidates = first + huons
    initial = json.loads((ROOT/'visual_reviews.json').read_text())
    samples = json.loads((ROOT/'batch2_sample_reviews.json').read_text())
    batch = json.loads((ROOT/'huons_batch_visual_reviews.json').read_text())
    sample_pack = [r for r in samples if r.get('officialMappedItemSeqs') and r['photoType'] != 'pill_only']
    valid = [r for r in batch if r['normalPackagingItemCountEligible']]
    normal_ids = {r['itemSeq'] for r in initial} | {code for r in sample_pack for code in r['officialMappedItemSeqs']} | {code for r in valid for code in r['possibleItemSeqs']}
    linked = {code for r in candidates for code in r.get('possibleItemSeqs',[])}
    targets = set(json.loads((ROOT.parent/'target_item_seqs.json').read_text()))
    blocked = {code for r in batch if not r['normalPackagingItemCountEligible'] for code in r['possibleItemSeqs']}
    summary = {'scope':'Worker B first5 + Huons batch; other next-batch raw references excluded',
               'candidateLinkedItems':len(linked), 'serviceCandidateLinkedItems':len(linked&targets),
               'normalPackagingPhotoConfirmedItems':len(normal_ids), 'identityFullyComparedItems':0,
               'officialInsuranceCodeLinkedSampleItems':len({c for r in sample_pack for c in r['officialMappedItemSeqs']}),
               'cropPreparedItems':len(normal_ids), 'publicReuseTermsConfirmedItems':0, 'publicRegisteredItems':0,
               'blockedStrengthMismatchItems':len(blocked),
               'candidateImageUrlCount':len({r['imageUrl'] for r in candidates}),
               'huonsCatalogProducts':len(huons),
               'huonsServiceImageAccessDecodedReferences':sum(r.get('accessStatus')=='decoded_unreviewed' for r in huons),
               'photoUrlCountIsNotAcquisitionCount':True}
    (ROOT/'cumulative_summary.json').write_text(json.dumps(summary,ensure_ascii=False,indent=2))
    out=[]
    for r in candidates:
        for code in set(r.get('possibleItemSeqs',[]))&targets:
            out.append({'itemSeq':code,'manufacturer':r['manufacturer'],'productName':r['productName'],
                        'productPage':r['productPage'],'imageUrl':r['imageUrl'],
                        'priority':'blocked_strength_mismatch' if code in blocked else 'visually_reviewed_identity_rights_pending' if code in normal_ids else 'visual_identity_rights_review_pending',
                        'identityApproved':False,'rightsApproved':False})
    with (ROOT/'combined_service_review_queue.csv').open('w',newline='',encoding='utf-8-sig') as f:
        writer=csv.DictWriter(f,fieldnames=list(out[0])); writer.writeheader(); writer.writerows(out)
    text=f'''# Worker B — 계속 조사 결과 (2026-09-27)

원래 짝수 담당 순서를 유지했다. 첫5곳 결과를 덮어쓰지 않고 휴온스 후속 배치를 별도 저장했다.

| 구분 | 누적 고유 품목 |
|---|---:|
| 후보 연결 | {summary['candidateLinkedItems']} |
| 그중 식별 가능한 서비스 대상 | {summary['serviceCandidateLinkedItems']} |
| 정상 포장 사진 확인 | {summary['normalPackagingPhotoConfirmedItems']} |
| 품목 전체 대조 완료 | 0 |
| 크롭 준비 | {summary['cropPreparedItems']} |
| 공개 재사용 조건 확인 완료 | 0 |
| 공개 등록 | 0 |

보험코드 공식 연결 표본3품목은 전체 품목 대조 완료와 구분한다. 원본 URL {summary['candidateImageUrlCount']}개는 확보 완료 수가 아니다.

## 휴온스

- 공개 목록16페이지312제품. 공개 페이지네이션의 마지막에서 종료; 제조사의 모든 허가품목을 의미하지 않는다.
- 후보 연결179품목, 서비스 대상151품목. 해당 후보 사진151개 접근·디코딩 확인. 정상포장 육안 확인은26품목이며 사진151개 전체 검수 완료가 아니다.
- 3표본 보험코드670600490/670604310/670606000을 기존 식약처2026-09-26 원본 EDI_CODE와 대조: 200702549/200712587/201109228. 최종 성분량·제형·포장 및 현재성 검토는 보류.
- 추가24포장 참조를 육안 확인하고23품목을 적합 후보로 남겼다. 휴글리아엠정50/500mg의 목록 사진은50/1000mg 라벨로 불일치: itemSeq202300848, site519. 상세에도50/500 제목과 보험코드670609100이 있어 이미지 연결을 차단했다. 추가 상세 이미지519_2도HTTP200 확인했으나 낱알 전용이므로 포장 불일치를 해결하지 못한다.
- 병30정/300정 등 같은 제품의 여러 포장수량 사진은 variant로 구분하며 여러 다른 제품 홍보 합성과 혼동하지 않는다.
- `huons_candidates.json`, `huons_checkpoint.json`, `huons_batch_visual_reviews.json`, `blocked_photo_mismatches.json`.
- CSS 크롭: `batch2_crop_preview.html`(3표본), `huons_batch_crop_preview.html`(23품목). 원본 바이트·색·글자·함량·상표 보존. 사용권 미확정.

## 나머지 다음 담당 제공처

- 알리코: 상세/이미지3표본 HTTP200, 모두 낱알 전용. 정상 포장 집계 제외; 이 목록 이미지 경로의 배치 다운로드 보류.
- 대원: 기존404 URL을 재요청하지 않았다. 최신 목록의 신규 PNG2개도404. 반복 실패 규칙으로3번째 요청부터 중단, placeholder로 대체하지 않음.
- 동구바이오: co.kr 인증서 오류를 보존하고, 회사 공시에 명시된별도 공식 주소com 확인. https://kind.krx.co.kr/external/2024/11/14/000505/20241114001027/11013.htm . com의robots와홈/공개제품목록200. 사진·상세3표본 모두200, 박스/병+낱알 또는 내용물 사진을 확인. 이름 후보2개·미연결1개로 정확한 연결 표본 게이트 보완 후 배치 여부 결정. 별도 supplemental_sample_reviews.json에 기록하고 누적 품목 수에는 아직 제외. 이전 TLS 검증을 끄지 않았다.
- 제뉴원: 공개 shop 목록에 no-image placeholder와 낱알 표본이 섞임. Crawl-delay60을 지켜 확인한3표본 모두 낱알 사진. 포장 집계 제외, 해당 이미지 경로 배치 다운로드 보류. 주문/로그인 동작 없음. 이 경로의 참조는 확보 품목에 넣지 않았다.

## 코드 연결 한계

한미 기존3표본의 상세 보험코드643507480/643507550/643500170은 기존 낱알식별 스냅샷의EDI_CODE에서 연결되지 않았다. 제품명만으로 공식 코드 연결 완료를 만들지 않았다. 후보 원장 보존, 공식 허가/연결표 필요.

## 재개 명령

```sh
python3 scripts/medicine_photos/package_audit/worker_b/batch_huons.py --pages 30 --images 80
python3 scripts/medicine_photos/package_audit/worker_b/batch2_report.py
python3 -m unittest discover -s scripts/medicine_photos/package_audit/worker_b -p "test_*.py"
```

완료 URL은 캐시 재사용. 다음은 나머지 휴온스 사진의 육안 분류/정확한코드·함량·제형·포장 대조와 다음 제조사 표본 결과에 따른 경로 결정이다. 공통 원장/manifest·앱·웹 수정 없음, 외부 메시지·계약·결제·배포 없음.
'''
    (ROOT/'BATCH2_REPORT.md').write_text(text)
    print(json.dumps(summary,ensure_ascii=False))


if __name__=='__main__': run()
