# Worker B 조아제약 연결 사진 전체 검수

고정 짝수 제조사 조아제약(원래64행)의 연결 후보95개 사진을 체크포인트로 순차 확인했다. 95개 모두HTTP200·이미지 치수 확인·육안검수 기록. 정상 제품 포장67품목(같은 품목의 상이한 포장수량 조합 포함), 낱알26개 제외, 가레오250mg 함량 연결 애매함1개 제외, 시크린 순/쿨/쿨하이 여러 제품 홍보합성1개 제외. 기존 확인 다펜덱시1개는 중복 집계하지 않아 신규 정상 포장은66품목.

후보 연결 누적1501/정상 포장108/크롭 준비108/품목 전체대조0/사용 조건 확인0. 사진이 실제 포장이라는 검수와 품목코드·함량·제형·포장수량을 모두 확정하는 작업은 분리된다. 목록 제품명만으로 연결된 후보는 등록 승인 아님.

크롭67개: 외곽 배경과12px안전 여백 좌표·CSS 미리보기만 준비. 원본 파일·제품 글자·로고·상표·각인·함량·워터마크 보존; SHA256 재검증. 원본 pixels를 편집하지 않았다. 같은 상품 다수 포장 사진도 박스수량을 지우지 않았다.

공식 목록 footer의 `Copyright ... CHO-A PHARM CO.,LTD. All righsts reserved.` 문구를 확인했으며 공개 재사용 허용 근거는 확인되지 않았다. rightsStatus는unconfirmed 유지. 공식 출처라는 이유로 사용허가로 표시하지 않는다.

산출물: BATCH7_REVIEWS.csv/choa_visual_reviews.json(제품·코드후보·출처·치수·크롭·해시·판정), choa_image_access.json(원본URL·접근 결과), choa_crop_preview.html, choa_batch7_sheet_* 및 choa_batch7_followup_* 검수 시트. 미확정: 후보 함량/제형/포장수량 최종대조·재사용권리 전체, 코드와 연결되지 않은73개 원래 사진참조 추가대조.

이어 실행: `python3 scripts/medicine_photos/package_audit/worker_b/choa_image_batch.py --limit 95`(현재 남은 연결사진0으로 추가 요청 없음), `python3 scripts/medicine_photos/package_audit/worker_b/choa_review_batch.py`, `python3 scripts/medicine_photos/package_audit/worker_b/progress_report.py`. 다음 제조사 표본은 batch6_route_checks.json과 manufacturer_work_queue.json에 남아 있다. 네트워크 수집기는 requests.json 원장을 공유하므로 동시에 실행하지 않는다.

검증: 단위 테스트30개·compileall·범위 지정git diff --check. 홀수 제조사/worker_a/공통 원장/앱·웹 수정 없음. 제조사 전체 확보·공개등록 완료로 표시하지 않았다.
