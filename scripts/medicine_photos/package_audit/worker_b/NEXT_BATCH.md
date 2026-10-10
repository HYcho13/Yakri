# 다음 담당5곳 체크포인트

> 초기 다음 배치 안내입니다. 후속 작업은 [연속 결과](CONTINUOUS_REPORT.md)와 [앱 적용 준비 결과](APP_PHOTO_READINESS_REPORT.md), 실제 체크포인트를 먼저 확인합니다. 아래 preflight 재생성으로 후속 검수 상태를 되돌리지 않습니다.

- 12 (주)휴온스: https://www.huons.com/kor/home.php?go=item.list; 200; pending_3_to_5_images_and_identity_checks_before_batch
- 14 알리코제약(주): https://www.arlico.co.kr/sub_products/list.php?cate=search; 200; pending_3_to_5_images_and_identity_checks_before_batch
- 16 (주)동구바이오제약: https://www.dongkoo.co.kr/; None; pending_3_to_5_images_and_identity_checks_before_batch
- 18 대원제약(주): https://www.daewonpharm.com/products/sub02_01.jsp?mb=02&mm=22&ms=221&lang=1; 200; pending_3_to_5_images_and_identity_checks_before_batch
- 20 주식회사제뉴원사이언스: https://www.genuone.kr/shop.php; 200; pending_3_to_5_images_and_identity_checks_before_batch

먼저 next_batch_candidates.json의 제조사별3~5 표본 상세·이미지를 fetch.py로 조회하고 inventory와 함량·제형·포장을 대조한 뒤 목록 페이지네이션 어댑터를 추가한다. 아직 다음5곳 전 제품 수집 완료가 아니다.

fetch.py는 완료 URL을 재사용하고 robots/403/429/TLS 실패를 우회하지 않는다. 제뉴원은 최소60초 간격; 로그인 필요 페이지는 중단한다. 대원은 기존404 원장을 먼저 읽고 같은 실패 URL을 재요청하지 않는다.

휴온스 표본 게이트 재개 명령(3제품, 배치 전 대조 필요):
```sh
python3 scripts/medicine_photos/package_audit/worker_b/fetch.py 'https://www.huons.com/kor/home.php?go=item.view&num=564' https://www.huons.com/file/item/564_1.jpg 'https://www.huons.com/kor/home.php?go=item.view&num=563' https://www.huons.com/file/item/563_1.jpg 'https://www.huons.com/kor/home.php?go=item.view&num=562' https://www.huons.com/file/item/562_1.jpg
python3 scripts/medicine_photos/package_audit/worker_b/next_batch.py
```

## 2026-09-27 후속 배치 결과

최신 상태는 BATCH2_REPORT.md와 batch2_provider_checks.json 기준이다. 위 초기 preflight 상태를 완료 상태로 오인하지 않는다. 휴온스 목록16페이지312제품 및 서비스후보151사진 접근은 완료, 시각/품목/권리 검수는 진행 중. 알리코·제뉴원 각3표본 낱알 전용으로 해당 경로 이미지 배치 보류. 대원 반복404 중단. 동구는 회사공시의dongkoo.com 공식도메인으로3표본 포장 접근, 2이름후보/1미연결로 연결 검증 보완 필요.

재개는 BATCH2_REPORT.md 명령을 사용하며 next_batch.py를 실행하면 초기 preflight 표시로 돌아갈 수 있으므로 후속 검수 결과는 별도 파일을 유지한다. 공개 승인/앱 등록 없음.
