# Worker B 연속 조사 결과

고정 짝수167제조사만 조사했다. 홀수/worker_a/공통 후보·manifest 수정 없음.

| 구분 | 담당 누적 품목 |
|---|---:|
| 후보 연결(미승인·제외 참조 포함) | 1708 |
| 그중 서비스 대상 | 1544 |
| 정상 포장 확인 | 237 |
| 품목 전체 대조 완료 | 3 |
| 크롭 준비 | 237 |
| 사용 조건 확인 완료 | 0 |

이전512후보/29포장과 비교해 후보1196품목·정상포장208품목을 추가했다. 후보에는 검수 전 URL·낱알·차단된 사진 참조가 포함되므로 실제 포장 확보율에 쓰지 않는다. 함량 불일치1건은 공개 연결 금지 유지.

## 일괄 조사

- 동구바이오: 공개 목록33페이지264제품, 후보203품목. 추가2표본은낱알; 앞선3포장 표본 중2품목을 정상 포장 후보로 기록, 나머지1개는 코드 미연결. 사진 대량 다운로드는 아직 수행하지 않았다.
- 경동: 기본 전문약 목록23페이지182제품. 모바일 제목이 잘린 품목은 자동 연결하지 않았다. 상세3표본 전체 이름/표기함량을 대조했고 병포장3개 확인. 일반약/기타 카테고리 전체 완료 아님.
- 신일: 기본 일반약 목록16페이지96제품. 포장2품목 확인, 맥스케어 표본은 여러 포장 구성의 정확한 대응 검토가 남아 정상품목 수에 제외. 전문약 전체 완료 아님.
- 제일: 첫 공개 목록197개 사진 참조. 표본3개 중베오바정은박스+내용물, 나머지2개낱알 전용. 전체 제조사 포장 수로 간주하지 않는다.
- 원본 픽셀·제품 글자·상표·함량을 보존한 크롭8품목 추가: batch3_crop_preview.html. batch3_visual_reviews.json에 좌표·출처·매칭 근거.

## 다음10곳 경로 조사

| 원래 순번 | 제조사 | 상태 |
|---|---|---|
| 22 | 삼진제약(주) | access_unconfirmed_or_stopped |
| 24 | (주)대웅제약 | homepage_access_only_no_photo_success |
| 26 | (주)보령 | access_unconfirmed_or_stopped |
| 28 | 알보젠코리아(주) | homepage_access_only_no_photo_success |
| 30 | 경동제약(주) | homepage_access_only_no_photo_success |
| 32 | 신일제약(주) | homepage_access_only_no_photo_success |
| 34 | 제일약품(주) | homepage_access_only_no_photo_success |
| 36 | (주)메디카코리아 | access_unconfirmed_or_stopped |
| 38 | 대한뉴팜(주) | homepage_access_only_no_photo_success |
| 40 | 동광제약(주) | official_domain_discovery_pending |

홈페이지200은 사진 확보가 아니다. 보령robots timeout·메디카 인증서 오류·삼진robots제한은 실패/제한으로 유지. 동광 공식 주소는 미확정이며 판매점 사진으로 대체하지 않았다.

## 전체 짝수 작업 큐

manufacturer_work_queue.json에167곳과 original sourceRow 고정. remaining_preflight.json은42번 이후147곳을 순서대로 기록하며, 원장에 이미 있는 사이트 후보만 공개 경로 조사했다. 주소가 없는 행은official_domain_discovery_pending으로 보존한다. 전수 완료라는 뜻이 아니다.

## 전체 두 작업자 후보 집계 (읽기 전용 스냅샷)

임시 색인27411품목 / 후보 연결6569 / 후보가 전혀 없는20842품목. 후보 연결은 정확한사진/권리 승인 수가 아니다. 다른 작업자가 계속 수정하므로 overall_linkage_snapshot.json 시각과해시 기준으로 읽는다.

## 재개

```sh
python3 scripts/medicine_photos/package_audit/worker_b/batch_dongkoo.py
python3 scripts/medicine_photos/package_audit/worker_b/batch3_lists.py
python3 scripts/medicine_photos/package_audit/worker_b/remaining_preflight.py
python3 scripts/medicine_photos/package_audit/worker_b/progress_report.py
python3 -m unittest discover -s scripts/medicine_photos/package_audit/worker_b -p "test_*.py"
```

캐시/체크포인트로 완료 URL을 재요청하지 않는다. API/동적 목록은 공개 JS/실제 링크 근거를 먼저 확인한다. 남은 사이트주소확인·제품목록·표본/품목/권리 검수 계속 필요. 업체 연락·결제·계약·배포 없음.
