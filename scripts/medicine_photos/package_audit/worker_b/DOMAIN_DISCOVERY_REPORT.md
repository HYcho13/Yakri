# Worker B 공식 도메인 조사 체크포인트

주소 미확정 제조사 119곳 중 119곳 검색 근거 저장. 고정 짝수 순서 유지.

검색 결과에는 무관한 업체·유통사·동명 회사가 섞여 있다. 공식 도메인 확정이나 제품 조사 완료로 집계하지 않는다. 이전 검색을 재사용한 첫 4곳도 포함하며, 공식 회사 소개·공시·제품 문서로 신원을 확인한 후 robots와 공개 제품 목록을 조사한다.

다음 작업: 원래 순서에서 미완료 제조사의 공식 도메인 검증 → 3~5제품 표본 → 공개 목록 배치 수집. 403·429·robots 제한·반복 실패 시 중단. 검색과 접근 기록만으로 사진 확보 수를 늘리지 않는다.

체크포인트 재계산: `python3 scripts/medicine_photos/package_audit/worker_b/discovery_report.py`
품목 집계 재계산: `python3 scripts/medicine_photos/package_audit/worker_b/progress_report.py`

추가 표본 결과: 동광제약 robots 제한으로 중단. 진양제약 공개 목록·상세는 접근되지만 /upload/goods 이미지 경로는 robots 제한으로 원본 수집 중단. 위더스 이미지 2개(298×217)는 육안 확인 결과 낱알 전용이며 정상 포장·크롭 대상 제외. 위더스 3~5개 표본 게이트는 아직 미완료이며 배치 사진 수집 미승인.

검증: 단위 테스트 22개·Python compileall·범위 지정 git diff --check 통과. 앱·웹 등록 없음.
