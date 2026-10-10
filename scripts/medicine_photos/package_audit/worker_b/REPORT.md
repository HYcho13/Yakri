# Worker B — 첫 담당 제조사 5곳 조사 결과

고정 목록: 원래 데이터 행 2·4·6·8·10. 다른 작업자와 공통 원장은 수정하지 않았다.

| 구분 | 고유 품목 수 |
|---|---:|
| 후보 연결 품목 | 333 |
| 정상 포장 사진 확인 품목 | 3 |
| 품목 대조 완료 | 0 |
| 크롭 준비 | 3 |
| 공개 재사용 조건 확인 완료 | 0 |

후보 URL 392개, 디코딩 이미지 228개는 확보 완료 수가 아니다. 시각 검수는 3표본만 완료; 품목 코드·함량·제형·포장수량 전체 대조와 사용 허용은 미확정.

## 제조사별 결과
- **한미약품(주)**: public_catalog_complete_image_access_pass. 공개 목록 384제품 수집, 목록의 의료기기·복수함량 이미지도 미승인 후보로 구분. 제품 상세·포장 표본3개 확인.
- **하나제약(주)**: stopped_two_TLS_handshake_failures. robots and homepage SSLV3_ALERT_HANDSHAKE_FAILURE; no TLS bypass; photos not declared absent
- **대웅바이오(주)**: stopped_image_host_403. admin.daewoongbio.co.kr/robots.txt HTTP403; image requests not made; main-site metadata not packaging proof
- **(주)유한양행**: stopped_robots_disallow_all. User-agent * Disallow /; no impersonation of allowed crawlers
- **(주)마더스제약**: stopped_web_403. web tool 403 via https://errdoc.gabia.io/403.html, local GET previously200; no choosing different client to continue. motherspharm.co.kr is a different company and not used.

## 검수와 출처
- `candidates.json/csv`: 출처 페이지·원본 URL·가능 품목코드·매칭 근거·접근/치수/해시. 사이트 제품 번호는 MFDS 품목코드가 아니다.
- `visual_reviews.json`: 박스 표본3건, 12정·100정·90mL 육안 표기 및 상세 포장 근거. 나인나인 전체 성분량/나졸 함량 등 공식 허가자료 대조 대기.
- `crop_preview.html`: 바깥 흰 여백만 CSS로 가리는 비공개 후보. 원본 바이트·제품 글자·색·그림·상표 보존. 공개 등록/이미지 재게시 승인 아님.
- `providers.json`, `stopped_hosts.json`, `requests.json`: 공식 도메인/일괄 경로/조건·실패 증거. 개인정보 방침은 사진 이용 허락이 아니다.
- `unconfirmed_items.json`: 첫5곳 임시 색인 전체를 유지. 조회 실패를 미제공으로 단정하지 않음.

## 재개
```sh
python3 scripts/medicine_photos/package_audit/worker_b/harvest.py --catalog
python3 scripts/medicine_photos/package_audit/worker_b/harvest.py --images 500
python3 scripts/medicine_photos/package_audit/worker_b/review_samples.py
python3 scripts/medicine_photos/package_audit/worker_b/report.py
python3 -m unittest discover -s scripts/medicine_photos/package_audit/worker_b -p "test_*.py"
```

목록/응답은 캐시와 체크포인트로 재요청하지 않음. 403/429·robots 금지·반복 오류는 자동 재시도하지 않는다. 중단 제공처는 원인 해결/승인 근거 확보 후 주 담당이 검토해야 하며 stop 파일을 임의 제거하지 않는다.

## 다음 배치
원래 순번12 휴온스 →14 알리코→16 동구바이오→18 대원→20 제뉴원. 첫5곳 결과 저장 뒤 다음5곳 공식 도메인·일괄 경로 준비에 이어간다. 전체 짝수 제조사 수집 완료가 아니다. 실제 앱/웹 등록은 주 담당의 통합 검수 후 별도 진행한다.
