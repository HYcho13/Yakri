# Worker B 한화제약 공개 제품 포장 조사

고정 짝수102행 한화제약(주) 조사. https://www.hwpharm.com 의 제품목록 제목·회사명·주소·copyright 근거는 batch10_provider_terms.json에 보존했다. 일반약0002_/전문약0001_만 조사했고 의료기기/기타 카테고리는 제외했다.

표본5개 접근·검수 후 실제 공개 pagination 10경로(첫페이지 별칭 포함)를 조회했다. 상세 페이지 idx를 정규화해 같은 제품의 카테고리 query 중복을 제거: 사진참조89건, 품목 연결 후보74개. 사진 URL60개 전부HTTP200·치수·원본SHA256·육안 검수. 여러 함량 합성13개와 아목살린375mg의 복수코드 후보1개는 단일품목 집계 제외. 625mg 별도사진은 별도 후보로 보존. 미연결29참조는 hanwha_unmatched.json에 보존했다.

| 지표 | 한화 추가 | Worker B 누적 |
|---|---:|---:|
| 후보 연결 품목 |74|1708|
| 정상 포장 사진 확인 품목 |46|237|
| 품목 전체 대조 완료 |0|0|
| 크롭 준비 |46|237|
| 공개 재사용 조건 확인 완료 |0|0|

사진 종류 확인은 최종 코드 연결 승인이 아니다. 제조사+제품명/함량 가족 후보로만 기록했다. 최종 품목코드·함량·제형·포장수량 대조와 고해상도 확인이 남아 있다. 일부 목록 원본은330×255 수준이며 확대해서 읽히는 것으로 간주하지 않는다. 단일품목 여러 포장수량 사진은 variant로 보존하고 품목 중복 집계하지 않았다.

46품목 외곽 여백 CSS좌표·미리보기 준비. 비백색 제품·글자·그림자 포함 영역에12px 여백을 남겼고 원본 파일을 변경하지 않았다. hanwha_crop_qa.jpg의46개 후보를 육안 검수했다. 홈페이지 copyright는 공개 재사용 허가가 아니며 명시적 사용 허용 근거 미확인: rightsStatus=unconfirmed/공개등록0. 업체 연락·계약·결제·배포 없음.

산출물: hanwha_candidates.json, hanwha_unmatched.json, BATCH10_REVIEWS.csv, hanwha_visual_reviews.json, hanwha_image_access.json, batch10_provider_terms.json, hanwha_crop_preview.html, hanwha_crop_qa.jpg, hanwha_batch10_sheet_1~5.jpg, batch10_hanwha_samples.json 및 표본검수원장.

전체 두 작업자의 읽기 전용 스냅샷: 임시색인27411품목 / 후보연결6569 / 후보 없음20842. 포장 확보율이 아니며 Worker A 수정에 따라 달라진다. overall_linkage_snapshot.json의시각·해시 참조.

재개:
```sh
python3 scripts/medicine_photos/package_audit/worker_b/batch10_hanwha.py bulk
python3 scripts/medicine_photos/package_audit/worker_b/batch10_hanwha.py images
python3 scripts/medicine_photos/package_audit/worker_b/hanwha_review_batch.py
python3 scripts/medicine_photos/package_audit/worker_b/progress_report.py
python3 -m unittest discover -s scripts/medicine_photos/package_audit/worker_b -p 'test_*.py'
```
체크포인트 hanwha_checkpoint.json/hanwha_image_checkpoint.json/requests.json/manufacturer_work_queue.json. 연결사진 남은0; 캐시 재사용. 수집기는 동시에 실행하지 않는다. 다음짝수제조사 및 미연결29참조·복수함량·품목/사용권 대조 필요. 제조사 전체 완료 아님.42테스트·compileall·범위 지정diff검증. worker_a/홀수/공통 원장/앱·웹 수정 없음.
