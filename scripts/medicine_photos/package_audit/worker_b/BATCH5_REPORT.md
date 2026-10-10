# Worker B 연속 조사 5차

고정 짝수 담당 한국파마(46)·아주약품(48)·오스틴(52). 영진(50)은 기존 robots 미검증 접근 중단 상태 보존. 홀수 제조사·worker_a·공통 원장·앱/웹 변경 없음.

한국파마 공개 16페이지 216참조/168품목 후보. 목록 표본5개 및 상세 대체 이미지1개 낱알 제외. 액제·주사제 추가8개 포장 사진 확인: 크리롤액·파라멜액2개 품목 연결 후보 있음;6개 품목 미연결. 아주 순환기계 첫목록20후보/표본3낱알. 오스틴 첫목록13후보/13이미지 육안 검수: 다나핀크림25g 박스·쎈다실크림 박스/튜브2개, 낱알11개 제외. 공개 상세 경로는 POST 폼 참조로 보존; 추측 GET 조회 안함.

이번 추가 후보 연결201품목, 정상 포장4품목, 크롭 준비4품목. 전체 누적 후보1308/포장41/크롭41/품목 전체대조0/사용조건 확인0. 공식 출처·All Rights Reserved는 재사용 허용 근거 아님. 신규4포장도 명칭 기반 연결 후보이며 함량·제형·수량 전체 대조 전 공개 등록 불가. 크롭은 외곽 여백 좌표와 CSS 미리보기만; 원본 해시 보존.

`batch5_candidates.csv`, 각 JSON의 제품페이지/원본URL/매칭근거/접근결과/치수 참조. `batch5_crop_preview.html`은4개 크롭 검수 후보. 표본 원본과 검수 시트는 cache 및 batch5_*sheet.jpg.

체크포인트: `koreapharma_checkpoint.json`, `manufacturer_work_queue.json`, `requests.json`. 품목 전체대조·사용조건 미확정, 아주 다른 카테고리·오스틴 다른 분류 미조사. 제조사 완료로 표시하지 않음. 캐시 요청 원장은 하나의 실행기만 순차 사용한다.

이어 실행: `python3 scripts/medicine_photos/package_audit/worker_b/batch5_koreapharma.py --bulk`(완료16페이지 캐시 재사용), `python3 scripts/medicine_photos/package_audit/worker_b/progress_report.py`; 다음 신규 수집은 원래 순서의 미완료 업체 공개 목록/표본 게이트부터.

검증: 단위 테스트26개, compileall, 범위 지정 diff --check.
