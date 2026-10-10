# Worker B 연속 조사 6차

고정 짝수 담당만 조사. 홀수/worker_a/공통 원장/앱·웹 변경 없음.

아주약품 공개 분류9개 첫페이지: 사진 참조142건. 조아제약 공개52페이지: 파싱된 사진 참조168건/품목 연결 후보95개. 건강기능식품·비의약품 혼재하며 이름만으로 의약품 확정 안함. 표본3개 육안 확인 중 다펜덱시연질캡슐10캡슐 박스1개 정상 포장 확인·여백 좌표 준비. 나머지2개 품목 미연결 포장 제외. 추가 표본의 초대형121MP 이미지는 원본만 보존하고 디코딩 검수 보류. 제조사 전체 품목 대조 완료 아님.

남은 공식 출처 후보16개 제조사의 공개 제품 경로18건 접근 결과·제목·사용조건 문구 저장. 경로가 없던 업체도 미완료 사유 기록. 경로 접근은 표본 검수나 확보 완료와 다름. 다음은 각 업체 공식 신원 검증과3~5제품 표본 확인.

현재 담당 후보1501/정상 포장42/크롭42/품목 전체대조0/재사용 조건0. 두 작업자+기존 원장 스냅샷 후보 미연결21096개. 후보는 낱알·접근 제한·애매한 연결을 포함하므로 확보율 아님.

출처·매칭·미확정 목록: batch6_choa_candidates.csv/choa_candidates.json/aju_category_candidates.json. 접근·사용조건 근거: batch6_route_checks.json. 원본 보존 크롭 미리보기: batch6_crop_preview.html. 체크포인트: choa_checkpoint.json/aju_category_checkpoint.json/manufacturer_work_queue.json/requests.json.

재개 명령: `python3 scripts/medicine_photos/package_audit/worker_b/batch6_choa.py --bulk`, `python3 scripts/medicine_photos/package_audit/worker_b/batch6_aju_categories.py`, `python3 scripts/medicine_photos/package_audit/worker_b/progress_report.py`. 완료 URL은 캐시 사용. 모든 네트워크 수집기는 원장을 공유하므로 동시에 실행하지 않는다.

26개 기존+신규2개 단위 테스트, compileall, 범위 지정 diff 검사. 각 업체 나머지 분류/페이지·이미지 육안검수·함량/제형/수량 대조·권리확인은 계속 필요.
