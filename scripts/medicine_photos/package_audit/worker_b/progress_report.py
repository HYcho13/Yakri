"""Worker-only cumulative and read-only overall snapshots, exact item-code sets."""
import csv
import hashlib
import json
from datetime import datetime,timezone
from fetch import ROOT

FILES=['candidates.json','huons_candidates.json','dongkoo_candidates.json','batch3_candidates.json','batch4_sample_access.json','koreapharma_candidates.json','aju_preflight_candidates.json','aju_category_candidates.json','austin_preflight_candidates.json','choa_candidates.json','yuyu_candidates.json','dongsung_candidates.json','hanwha_candidates.json']


def read(name):return json.loads((ROOT/name).read_text())


def run():
    assignment=read('assigned_manufacturers.json')['manufacturers']
    assigned_names={r['manufacturer'] for r in assignment}
    all_rows=[]
    for name in FILES:
        all_rows+=read(name)
    all_rows=list({(r['manufacturer'],r['productPage'],r['imageUrl']):r for r in all_rows}.values())
    assert all(r['manufacturer'] in assigned_names for r in all_rows)
    assert all(r['sourceRow']%2==0 for r in assignment)
    linked={c for r in all_rows for c in r.get('possibleItemSeqs',[])}
    service=set(json.loads((ROOT.parent/'target_item_seqs.json').read_text()))
    old=read('cumulative_summary.json')
    newest=read('batch3_visual_reviews.json')
    new_normal={c for r in newest if r['normalPackagingItemCountEligible'] for c in r['possibleItemSeqs']}
    # Previous report's 29 unique sample items are disjoint by manufacturer/product.
    original_ids={r['itemSeq'] for r in read('visual_reviews.json')}
    original_ids|={c for r in read('batch2_sample_reviews.json') for c in r.get('officialMappedItemSeqs',[]) if r['photoType']!='pill_only'}
    original_ids|={c for r in read('huons_batch_visual_reviews.json') if r['normalPackagingItemCountEligible'] for c in r['possibleItemSeqs']}
    packaging_followup=read('batch5_packaging_reviews.json')+read('batch5_austin_reviews.json')+read('batch6_choa_reviews.json')+read('choa_visual_reviews.json')
    normal_ids=original_ids|new_normal|{c for r in packaging_followup if r['normalPackagingItemCountEligible'] for c in r['possibleItemSeqs']}
    crop_ids=set(normal_ids)
    yuyu_reviews=read('yuyu_visual_reviews.json')
    normal_ids|={c for r in yuyu_reviews if r['normalPackagingItemCountEligible'] for c in r['possibleItemSeqs']}
    crop_ids|={c for r in yuyu_reviews if r['normalPackagingItemCountEligible'] and r.get('cropBox') for c in r['possibleItemSeqs']}
    dongsung_reviews=read('dongsung_visual_reviews.json')
    normal_ids|={c for r in dongsung_reviews if r['normalPackagingItemCountEligible'] for c in r['possibleItemSeqs']}
    crop_ids|={c for r in dongsung_reviews if r['normalPackagingItemCountEligible'] and r.get('cropBox') for c in r['possibleItemSeqs']}
    hanwha_reviews=read('hanwha_visual_reviews.json')
    normal_ids|={c for r in hanwha_reviews if r['normalPackagingItemCountEligible'] for c in r['possibleItemSeqs']}
    crop_ids|={c for r in hanwha_reviews if r['normalPackagingItemCountEligible'] and r.get('cropBox') for c in r['possibleItemSeqs']}
    approvals=read('identity_approvals.json') if (ROOT/'identity_approvals.json').exists() else []
    compared_ids={r['itemSeq'] for r in approvals if r.get('identityApproved')}
    summary={'scope':'Worker B only; unapproved name/family candidates, NOT available photo coverage', 'updatedAt':datetime.now(timezone.utc).isoformat(),
             'candidateLinkedItems':len(linked), 'serviceCandidateLinkedItems':len(linked&service),
             'normalPackagingPhotoConfirmedItems':len(normal_ids),'identityFullyComparedItems':len(compared_ids),
             'officialInsuranceCodeLinkedSampleItems':3,'cropPreparedItems':len(crop_ids),
             'publicReuseTermsConfirmedItems':0,'publicRegisteredItems':0,'blockedStrengthMismatchItems':1,
             'candidateReferences':len(all_rows),'rawCandidateImageUrlCount':len({r['imageUrl'] for r in all_rows}),
             'candidatesIncludeKnownRejectedReferences':True,
             'byManufacturer':{m:{'references':sum(r['manufacturer']==m for r in all_rows),'potentialLinkedItems':len({c for r in all_rows if r['manufacturer']==m for c in r['possibleItemSeqs']})} for m in dict.fromkeys(r['manufacturer'] for r in all_rows)}}
    (ROOT/'latest_summary.json').write_text(json.dumps(summary,ensure_ascii=False,indent=2))
    # Keep common/worker_a completely read-only. Numbers are a timestamped snapshot.
    with (ROOT.parent/'inventory.csv').open(encoding='utf-8-sig') as f:inventory={r['itemSeq'] for r in csv.DictReader(f)}
    paths=['candidates.json','unique_candidates.json','worker_a/candidates.json']+['worker_b/'+f for f in FILES]
    union=set(); hashes={}
    for name in paths:
        raw=(ROOT.parent/name).read_bytes(); hashes[name]=hashlib.sha256(raw).hexdigest()
        union|={str(c) for r in json.loads(raw) for c in r.get('possibleItemSeqs',[])}&inventory
    overall={'updatedAt':summary['updatedAt'],'denominatorScope':'provisional shared inventory, NOT finalized service denominator','inventoryItems':len(inventory),'rawCandidateLinkedItems':len(union),'withoutAnyCandidateLink':len(inventory-union),'notes':'Raw potential links may be pill-only, ambiguous, or blocked; not approved packaging coverage. Worker A may update after this snapshot.','inputSha256':hashes}
    (ROOT/'overall_linkage_snapshot.json').write_text(json.dumps(overall,ensure_ascii=False,indent=2))
    next_checks=read('batch3_preflight.json')
    table='\n'.join(f'| {r["sourceRow"]} | {r["manufacturer"]} | {r["status"]} |' for r in next_checks)
    text=f'''# Worker B 연속 조사 결과

고정 짝수167제조사만 조사했다. 홀수/worker_a/공통 후보·manifest 수정 없음.

| 구분 | 담당 누적 품목 |
|---|---:|
| 후보 연결(미승인·제외 참조 포함) | {len(linked)} |
| 그중 서비스 대상 | {len(linked&service)} |
| 정상 포장 확인 | {len(normal_ids)} |
| 품목 전체 대조 완료 | {len(compared_ids)} |
| 크롭 준비 | {len(crop_ids)} |
| 사용 조건 확인 완료 | 0 |

이전512후보/29포장과 비교해 후보{len(linked)-512}품목·정상포장{len(normal_ids)-29}품목을 추가했다. 후보에는 검수 전 URL·낱알·차단된 사진 참조가 포함되므로 실제 포장 확보율에 쓰지 않는다. 함량 불일치1건은 공개 연결 금지 유지.

## 일괄 조사

- 동구바이오: 공개 목록33페이지264제품, 후보203품목. 추가2표본은낱알; 앞선3포장 표본 중2품목을 정상 포장 후보로 기록, 나머지1개는 코드 미연결. 사진 대량 다운로드는 아직 수행하지 않았다.
- 경동: 기본 전문약 목록23페이지182제품. 모바일 제목이 잘린 품목은 자동 연결하지 않았다. 상세3표본 전체 이름/표기함량을 대조했고 병포장3개 확인. 일반약/기타 카테고리 전체 완료 아님.
- 신일: 기본 일반약 목록16페이지96제품. 포장2품목 확인, 맥스케어 표본은 여러 포장 구성의 정확한 대응 검토가 남아 정상품목 수에 제외. 전문약 전체 완료 아님.
- 제일: 첫 공개 목록197개 사진 참조. 표본3개 중베오바정은박스+내용물, 나머지2개낱알 전용. 전체 제조사 포장 수로 간주하지 않는다.
- 원본 픽셀·제품 글자·상표·함량을 보존한 크롭8품목 추가: batch3_crop_preview.html. batch3_visual_reviews.json에 좌표·출처·매칭 근거.

## 다음10곳 경로 조사

| 원래 순번 | 제조사 | 상태 |
|---|---|---|
{table}

홈페이지200은 사진 확보가 아니다. 보령robots timeout·메디카 인증서 오류·삼진robots제한은 실패/제한으로 유지. 동광 공식 주소는 미확정이며 판매점 사진으로 대체하지 않았다.

## 전체 짝수 작업 큐

manufacturer_work_queue.json에167곳과 original sourceRow 고정. remaining_preflight.json은42번 이후147곳을 순서대로 기록하며, 원장에 이미 있는 사이트 후보만 공개 경로 조사했다. 주소가 없는 행은official_domain_discovery_pending으로 보존한다. 전수 완료라는 뜻이 아니다.

## 전체 두 작업자 후보 집계 (읽기 전용 스냅샷)

임시 색인{len(inventory)}품목 / 후보 연결{len(union)} / 후보가 전혀 없는{len(inventory-union)}품목. 후보 연결은 정확한사진/권리 승인 수가 아니다. 다른 작업자가 계속 수정하므로 overall_linkage_snapshot.json 시각과해시 기준으로 읽는다.

## 재개

```sh
python3 scripts/medicine_photos/package_audit/worker_b/batch_dongkoo.py
python3 scripts/medicine_photos/package_audit/worker_b/batch3_lists.py
python3 scripts/medicine_photos/package_audit/worker_b/remaining_preflight.py
python3 scripts/medicine_photos/package_audit/worker_b/progress_report.py
python3 -m unittest discover -s scripts/medicine_photos/package_audit/worker_b -p "test_*.py"
```

캐시/체크포인트로 완료 URL을 재요청하지 않는다. API/동적 목록은 공개 JS/실제 링크 근거를 먼저 확인한다. 남은 사이트주소확인·제품목록·표본/품목/권리 검수 계속 필요. 업체 연락·결제·계약·배포 없음.
'''
    (ROOT/'CONTINUOUS_REPORT.md').write_text(text)
    print(json.dumps({k:v for k,v in summary.items() if k!='byManufacturer'},ensure_ascii=False))
    print('overall raw linked',len(union),'no candidate',len(inventory-union))


if __name__=='__main__':run()
