# 박스 사진 전수 확보 원장

## 현재 원장의 해석 (2026-10-05 문서 대조)

- 아래 공통 수집 숫자·중단 기록은 09-27 배치 이력이다. 이후 분담 조사 수치는 [Worker A](worker_a/BATCH_REPORT.md)와 [Worker B 앱 준비 결과](worker_b/APP_PHOTO_READINESS_REPORT.md)의 개별 원장을 따른다. 자동 합산하면 중복·미승인 후보가 섞이므로 공개 확보율로 사용하지 않는다.
- 현재 공통 `medicine_package_photos.json`의 `items`는 0이다. 후보 다운로드·검토용 크롭은 승인/공개 품목과 다르다.
- 약학정보원 09-28 접수·09-29 사용자 전달 회신(별도 유료 계약 필요)은 [대량 확보 검토](../../../docs/reports/MEDICINE_PACKAGE_PHOTO_BULK_REVIEW.md)에 있다. 제조사 초안은 미발송이다.
- 추가 수집 전 기존 체크포인트·권리·품목 대조와 대량 확보 계획을 확인한다. 이번 문서 최신화에서 네트워크 수집·원장 재생성·앱 등록은 하지 않았다.


공통 색인 27,411품목을 빠짐없이 inventory.csv에 등록한다. 335개 제조사별 상태는 manufacturers.csv다. 원장은 확보 완료 목록이 아니다.

```sh
python3 scripts/medicine_photos/package_audit/audit.py
python3 scripts/medicine_photos/package_audit/audit.py --crawl --pages-per-source 12
python3 -m unittest discover -s scripts/medicine_photos/package_audit -p 'test_*.py'
```

수집기는 제조사 sources.json의 공개 HTML에서 이미지 URL/alt/출처 후보만 기록한다. robots 규칙·오류·HTML 조회 실패를 page_checks.json에 남긴다. 이미지 파일 대량 다운로드·앱 등록·접근 제한 우회는 하지 않는다. 페이지당 1초 간격·4MB 상한·15초 timeout·사이트별 최대12페이지. 사이트별 제품 목록의 페이지네이션/AJAX 어댑터는 아직 없다. 재실행은 후보 원장을 유지하고 완료된 source pass를 건너뛴다. 수동 검수는 별도 검수 원장에 기록해 덮어쓰지 않는다.

- candidates.json: 반복/로고를 포함한 원본 참조480건(재개 전 중복 포함).
- unique_candidates.json: 제조사+URL 기준150건. 이것도 박스 사진만을 의미하지 않는다.
- identity_review_queue.json: 제품 alt와 기존 제조사/이름이 일치한6건. 코드 확정·박스 여부·사용권 승인은 별도 확인한다.
- 앱 manifest 등록은 제품·포장수량·사용권·크롭·치수 검토 후 진행한다. rightsStatus unreviewed를 허용으로 변환하지 않는다.

제조사 사진 사용 요청 시: YakRi 앱/웹의 약품 확인 용도, 광고·유료순위 없음, 원본과 썸네일 제공, 여백 crop/리사이즈, 공개 서비스 사용 범위, 출처표시, 사용기간, 변경·회수 방법, 품목코드·함량·포장수량 목록을 명시한다. 이 문서는 요청 초안 지침이며 실제 연락을 전송하지 않았다.


## 전체 제조사 검색 및 추가 1페이지 조사 (2026-09-27)

335개 제조사 검색 결과는 manufacturer_search.json에 있고 검색 참조600건은 공식 사이트 승인 목록이 아니다.233개 제조사에 참조가 있으며102개는 이번 검색에서 연결하지 못했다. 그 중 이름/제목 기준 추린55개 사이트 후보는 discovered_sources.json(미확인)으로 별도 보존. 기본 sources.json의9개 공식 제공처와 구분한다.

```sh
python3 scripts/medicine_photos/package_audit/audit.py --crawl --sources-file discovered_sources.json --pages-per-source 1
```

sourceComplete는 지정된 페이지 상한 내 조사 pass가 끝났다는 표시이며 해당 제조사의 전 제품 검사가 끝났다는 뜻이 아니다. robots timeout5초·404/410만 공개 없음으로 처리하고401/403 제한은 보존한다. 추가 홈페이지 후보는 원본 업체/연락처와 다시 대조해야 한다. 임의 사이트를 자동 승인하지 않는다.

최신 숫자는 summary.json을 기준으로 읽는다. unique_candidates/identity_review_queue는 URL 중복 제거 후 갱신한다. 초기 위 숫자는 이전 스냅샷이며 현재840개 이미지 참조 중 로고·홍보이미지 등은 미분류다.9개 검수후보에서8개 박스/박스+내용물·1개 병 포장을 육안 확인. 여백 좌표는 원본 RGB를 분석한 뒤 비공개 CSS 프레임으로 검수했으며 편집 파일이나 공개 manifest로 등록하지 않았다. visual_reviews.json은 사용 허용/함량 대조까지 완료한 승인 목록이 아니다.


## 상품 포장 사진 확보 목표 (2026-09-27 사용자 지정)

- 최소 95%. 분모는 실제 서비스에서 검색·선택 가능한 고유 품목 코드 목록으로 확정해야 한다. 현재 조사 색인 27,411품목을 임시 분모로 쓰면 목표는 26,041품목이다.
- 분자는 해당 품목·함량과 일치하고 사용 조건을 확인한 실제 판매 포장 사진이 공개 manifest에 등록된 품목 수다. 박스 외 병·튜브 등은 포장 종류를 정확히 표시한다.
- 낱알 사진, 로고, 이름만 유사한 제품, 승인 전 후보, 동일 이미지의 중복 URL은 분자에 포함하지 않는다. 사진이 없다는 판정과 접근/조회 실패를 구분한다.
- 공식 제공처에서 확보되지 않는 품목은 제조사 제공 자료·직접 촬영 등 추가 경로가 필요하다. 현재 승인 등록 0건이며 95% 달성을 보장한 상태가 아니다.
- 수집 재개는 완료 마커의 pageLimit을 비교한다. 이전 1페이지 조사 때문에 확대 조사가 건너뛰어지는 문제를 수정했다. 같은 제조사·출처·이미지·alt 후보의 재수집도 방지한다.


## 95% 확보 전략 전환

개별 상세 페이지 수집을 사용자 피드백 후 중단했다. [대량 확보 계획](../../../docs/reports/MEDICINE_PACKAGE_PHOTO_ACQUISITION_PLAN.md)이 다음 실행 순서의 기준이다. `manufacturer_priority.csv`는 임시 색인 품목 수에 따른 보완 우선순위이며 사진 확보율이 아니다.

`python3 scripts/medicine_photos/package_audit/coverage.py`로 후보·검수·공개 등록 지표를 재집계한다. `coverage_items.csv`의 not_found_in_current_discovery는 사진 미제공 확정이 아니다. `image_checks.json`은 별도 브라우저 검수 배치의 로딩 결과이며 실패 전체를 HTTP 404로 단정하지 않는다. 페이지 상한 내 조사 종료, 이미지 URL 발견, 실제 포장 확인, 공개 등록을 서로 구분한다.

site_adapters.py는 대원 목록의 figure 제목/페이징, 동화의 onclick 상세/페이징, 종근당의 data-prod-code 상세 링크를 해석한다. 이 proprietary 제품 코드를 MFDS 품목코드로 오인하지 않는다. 대원 필터 중복은 집중 조사 설정의 canonicalProductQueries로 제외한다. 원본 후보를 지우지 않았고 공식 제조사 제공처가 아닌 업체 디렉터리 3곳은 future crawl에서 제외하도록 라벨링했다. robots 오류와 제한은 보존한다.
