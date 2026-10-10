# Worker B 유유제약 공개 제품 조사

고정짝수98행 유유제약만 조사. 공식 제품 목록 footer의 회사명·주소·사업자번호를 확인했다. 공개 pagination 링크14경로(기본1페이지의?page=1중복 포함), 중복 제거 사진참조111건, 품목 연결 후보62개. 전체 제조사 재고·유통 확인이나 품목 전체 대조 완료 아님.

표본5개 모두 박스/블리스터 확인 뒤 연결 사진65개 전부HTTP200 접근·치수·육안 검수. 정상 포장 적격58참조/57품목, 함량코드 모호6개·여러 함량의 펙소지엔 합성1개 제외. 미확정 후보 연결 자체는 원래 목록에 보존했다. 신규 후보62개/정상 포장57품목. 누적 후보1563/정상포장165/크롭165/전체대조0/공개 재사용 조건 확인0.

크롭: 표본5개 제품 외곽 수동 좌표, 나머지는 회색 촬영 배경의 외곽4px만 보수적으로 가린 CSS 후보. 더 큰 여백 정리는 추가검수 필요. 이미지 글자·함량·각인·로고·상표·워터마크·포장수량을 재작성하지 않음. 원본 SHA256·좌표검증.

이용약관 https://yuyu.co.kr/ko/etc/info/ 실제200접근 및 원본 저장. 사용자 의무에 사전 동의 없는 서비스 영리 이용과 지적재산권 침해 제한이 명시돼 있다. 제품사진 공개 재사용 허용 문구는 확인되지 않으므로rightsStatus=unconfirmed 및 공개등록0 유지. 업체 연락 없음.

산출물: BATCH8_REVIEWS.csv/yuyu_visual_reviews.json(출처·원본URL·매칭후보·제외사유·치수·해시·크롭), yuyu_candidates.json(전체 참조), yuyu_image_access.json(HTTP접근), batch8_yuyu_provider_terms.json(회사 신원·약관근거), yuyu_crop_preview.html 및 yuyu_batch8_sheet_1~6.jpg.

체크포인트: yuyu_checkpoint.json/yuyu_image_checkpoint.json/manufacturer_work_queue.json/requests.json. 이어서 `python3 scripts/medicine_photos/package_audit/worker_b/yuyu_image_batch.py`(연결사진 남은0으로 추가요청 없음), `python3 scripts/medicine_photos/package_audit/worker_b/yuyu_review_batch.py`, `python3 scripts/medicine_photos/package_audit/worker_b/progress_report.py`. 수집기는 동시에 실행하지 않는다. 다음은 고정짝수동성제약100행의 공개목록 표본과 기존 미연결 후보46참조·함량/제형/수량·사진권리 검토.

검증34테스트·compileall·범위 지정diff체크 통과. 홀수/worker_a/공통 원장/앱·웹 변경 없음.
