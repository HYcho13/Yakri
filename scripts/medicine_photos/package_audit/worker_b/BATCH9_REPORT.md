# Worker B 동성제약 공개 포장 사진 조사

고정 짝수100행 동성제약(주)만 조사했다. 공식 도메인 https://www.dongsung-pharm.com/ 의 회사명·사업자번호211-81-25288·copyright를 확인했다. 일반약70/전문약71의 공개 목록13경로(첫 페이지 별칭 포함), 중복 제거95사진참조에서71품목 연결 후보를 기록했다. 사이트 제품 번호를 MFDS 코드로 간주하지 않았다.

표본5개(포장3/낱알2) 먼저 확인 후 연결 사진74건 전부HTTP200·치수·해시·육안 검수했다. 포장29사진참조/26고유품목, 낱알45참조. 디렉스10정/30정·디퓨탭10정/30정·디클리어 국내/수출 사진은 각각 같은 품목 후보의 별도 포장으로 보존하고 중복 집계하지 않았다. 연결되지 않은21참조는 삭제하지 않았다. 전체 제조사 완료 아님.

| 지표 | 이번 동성 | Worker B 누적 |
|---|---:|---:|
| 후보 연결 품목 |71|1634|
| 정상 포장 사진 확인 품목 |26|191|
| 품목 전체 대조 완료 |0|0|
| 크롭 준비 |26|191|
| 공개 재사용 조건 확인 완료 |0|0|

포장 확인은 사진 종류 검수이며 최종 품목 승인과 다르다. 제조사+이름/함량 가족 후보 연결만으로 확정하지 않았다. MFDS 품목코드·함량·제형·포장수량 최종 대조 대기. 공식 사이트 copyright는 사용 허락이 아니며 공개 재사용 허용 문구 미확인: rightsStatus=unconfirmed, 공개등록0. 업체 연락 없음.

크롭26품목: 비백색 영역과 그림자에12px 외곽 여백을 남긴 CSS 좌표. 원본SHA256 보존, 색상·제품 글자·함량·상표·워터마크 변경 없음. dongsung_crop_qa.jpg의29개 포장 변형 전부 눈으로 확인했다. 원본 자체가 가장자리에 닿은 부분은 추가로 자르지 않았다.

산출물: dongsung_candidates.json, BATCH9_REVIEWS.csv, dongsung_visual_reviews.json, dongsung_image_access.json, batch9_provider_terms.json, dongsung_crop_preview.html, dongsung_crop_qa.jpg, dongsung_batch9_sheet_1~7.jpg. 체크포인트 dongsung_checkpoint.json/dongsung_image_checkpoint.json/requests.json/manufacturer_work_queue.json. 모든 수집기는 직렬 실행한다.

전체 두 작업자 읽기 전용 스냅샷: 임시색인27411품목 중 후보연결6495, 후보 전혀 없음20916. 이 숫자는 포장 확보율이 아니며 Worker A가 계속 수정한다. 스냅샷 시각·원본해시 overall_linkage_snapshot.json 참조.

재개:
```sh
python3 scripts/medicine_photos/package_audit/worker_b/dongsung_image_batch.py
python3 scripts/medicine_photos/package_audit/worker_b/dongsung_review_batch.py
python3 scripts/medicine_photos/package_audit/worker_b/progress_report.py
python3 -m unittest discover -s scripts/medicine_photos/package_audit/worker_b -p 'test_*.py'
```
연결 사진 남은0이므로 첫 명령은 캐시를 사용한다. 다음 짝수102행 한화제약의 공개 제품목록 표본/배치 및 기존 미연결·권리 대조 계속 필요. 홀수/worker_a/공통 원장/앱·웹 변경 없음. 검증38테스트·compileall·범위 지정diff 체크.
