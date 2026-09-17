# AI 협업·인계 보드

모든 AI와 팀원은 이 문서 한 곳에서 작업 점유, 결과, 질문을 공유합니다. 긴 개발 보고서를 복제하지 말고 변경된 핵심과 검증 근거만 남깁니다.

## 공통 사용법

1. 작업 전 `진행 중`에 한 줄을 추가합니다.
2. 같은 경로를 다른 작업자가 수정 중이면 먼저 범위를 조정합니다.
3. 완료하면 `진행 중`에서 지우고 `최근 완료` 맨 위에 옮깁니다.
4. 결정이 필요한 내용은 `결정 대기`에 적고 임의로 제품 범위를 넓히지 않습니다.

## 진행 중

| 시작일 | 담당 | 작업 | 수정 예정 경로 | 상태 |
|---|---|---|---|---|

## 최근 완료

| 완료일 | 담당 | 변경 | 검증 | 다음 인계 |
|---|---|---|---|---|
| 2026-09-18 | Codex | 약품 카탈로그 후속 작업을 Claude의 독립 QA와 Gemini의 공식 공공데이터 원천 조사로 분리하고, 수정 금지 경로·결과 형식·완료 기준을 아래 담당별 최신 요청에 명시 | 두 작업의 범위가 서로 겹치지 않으며 모두 코드·원격 DB 변경 없이 `AI_HANDOFF.md`의 지정 결과 절만 작성하도록 제한 | Gemini 조사 결과로 DEC-003을 정원·형우가 결정하고, Claude의 Blocker/High·Medium 결과를 Codex가 선별 반영 |
| 2026-09-18 | Codex | 공공 약품 기준정보용 `medicines` 테이블·활성 품목 RLS·읽기 전용 권한·한글 `pg_trgm` 인덱스·제한형 `search_medicines` 함수를 원격 Yakri DB에 적용. 출처·버전·매핑 신뢰도를 검색 계약에 포함하고, 식약처/심평원 CSV 헤더 정규화·중복 충돌·중단 상태·시간대·길이 검증 ETL과 pgTAP 회귀 테스트 추가 | 원격 트랜잭션 후 ROLLBACK 검증: 활성 1건만 노출/검색, 중단 품목 숨김, 출처 반환, `%` 리터럴 처리, 1글자 검색 0건, anon SELECT 허용·INSERT 차단, 함수 `SECURITY INVOKER`. Python 테스트 6개·OpenAPI YAML 파싱·`git diff --check` 통과, 원격 migration dry-run up-to-date. Advisor: 신규 보안 경고 0; 기존 유출 비밀번호 보호 비활성 경고 1, 빈 테이블 신규 인덱스 미사용 INFO 3건 | 정원·형우가 DEC-003의 실제 원천 파일/필드·이용조건·기준월을 확정한 뒤 `scripts/medicine_catalog/normalize_medicines.py`로 첫 정규화 배치를 생성하고 검수 후 적재. 가짜 약품 데이터는 운영 DB에 넣지 않음 |
| 2026-09-18 | Codex | Supabase 대시보드 프로젝트 표시 이름을 `Yakri`로 변경하고, 원격 Auth 허용 URL·iOS URL Scheme·Android App Link를 `kr.ac.daelim.yakri://login-callback/`로 통일. 회원가입 후 이메일 확인 콜백 세션이 들어오면 확인 대화상자와 인증 화면을 순서대로 닫아 보류 중인 문의를 재개하도록 연결 | `supabase config diff`에서 선언 항목 미적용 0건 및 기존 원격 설정 16개 유지 확인, plist·Manifest XML 검사 통과, `dart format` 변경 0건, `flutter analyze` 무결점, 전체 테스트 23개 통과, iOS Simulator debug build 성공, `simctl openurl`로 커스텀 Scheme 실행 성공. Android SDK 미설치로 APK 빌드는 대기 | 실제 수신 가능한 이메일 1개로 가입→메일 링크→앱 복귀→약관 기록→문의 재개를 수동 확인. Android SDK 설치 후 APK·실기 딥링크 확인 |
| 2026-09-18 | Codex | Supabase `user_agreements`를 사용하는 별도 Repository·ViewModel 계층을 연결하고, 회원가입 세션 생성 시 필수 약관 2종을 서버 시각으로 일괄 기록. 로그인·기존 세션은 문의 직전 최신 문서 버전을 확인하며 누락·버전 변경·철회 상태이면 재동의 화면을 완료한 뒤에만 보류 문의를 재개 | `dart format`, `flutter analyze` 무결점, 전체 테스트 22개 통과, iOS Simulator debug build 성공. 원격 DB에서 authenticated 역할로 필수 약관 2행 일괄 INSERT/RLS 검사 후 ROLLBACK 통과(`inserted_required_agreements=2`) | Claude가 이메일 인증 포함 실제 기기 E2E와 네트워크 실패·큰 글자·스크린리더를 독립 QA. 출시 전 전문 약관 확정 시 `RequiredAgreementVersions`를 새 버전으로 올리고 전문 링크 연결 |
| 2026-09-17 | Codex | 원격 `rehearsallab` 프로젝트의 인증 기준선을 로컬 이력과 동기화하고 Yakri 표준 `profiles`·`user_agreements`로 이관. 기존 `consent_records`는 삭제하지 않고 private 보관본으로 격리했으며 기존 인증 사용자 프로필을 백필하고 신규 가입 프로필 트리거를 설치 | 전체 이관 SQL 트랜잭션 dry-run 후 원격 적용, RLS 본인 SELECT·UPDATE·INSERT 허용 및 타 사용자 SELECT·UPDATE 차단 검사와 임시 Auth 사용자 INSERT→프로필 자동 생성→ROLLBACK 검증 통과. anon 권한 0·private 함수 공개 실행권 0, 성능 Advisor 0건. 보안 Advisor는 프로젝트 설정의 유출 비밀번호 보호 비활성 경고 1건만 남음 | Supabase 대시보드 표시 이름을 `Yakri`로 변경하고 앱에서 실제 회원가입·약관 기록 E2E 검증 |
| 2026-09-17 | Claude | 약품 기준정보 ETL 사전 설계(Sprint 3 대비, 읽기 전용·설계만): 심평원·식약처 연계 `medicines` 정규화 스키마, ingredientCode 매핑 5원칙(공식 코드만/신뢰도 구분/판정 필드 금지/제형·함량 노출/데이터 시점 명시), RLS(조회 전체공개·쓰기 완전차단)·트라이그램 검색 인덱스·멱등 upsert 설계. 상세는 위 "Claude 결과: 약품 기준정보 ETL 사전 설계" | 문서·계약(`ARCHITECTURE.md`/`LEGAL_GUARDRAILS.md`/`openapi.yaml`/`PROJECT_PLAN.md` Sprint 3) 교차 검토. 실제 SQL 실행은 Docker·원격 프로젝트 없어 미검증 — Codex가 `backend/supabase/migrations/` 작업 중이라 실제 마이그레이션 파일·scripts/도 만들지 않음(경로 충돌 방지 + DEC-003 미결정) | DEC-003 결정 후 형우가 이 설계를 실제 마이그레이션·ETL 스크립트로 구현 |
| 2026-09-17 | Gemini·Codex | 약국 응답 상태를 색상만이 아닌 아이콘·텍스트 배지로 구분하고 모든 카드에 `약국 직접 응답` 출처와 거리 순위 시맨틱을 추가 | Codex 재검증: `dart format`, `flutter analyze` 무결점, 전체 테스트 16개 통과(상태별 아이콘·시맨틱·응답 3건 출처 표시 포함) | 큰 글자 2.0배·VoiceOver/TalkBack 실기 확인 |
| 2026-09-17 | Claude | Gemini가 제안한 "추천 작업 후보 1번"(약국 응답 카드 상태 배지·출처 명확화·접근성)을 다울님 지시로 대신 구현 — **Gemini는 이 항목 착수하지 마세요.** `PharmacyResponseStatusBadge`(아이콘+색상 칩, tokens.json success/warning/teal 매핑)와 `PharmacySourceTag`("약국 직접 응답" 고정 표시) 위젯 신설, `yakri_colors.dart`에 누락돼 있던 success/warning/danger 토큰 추가, 순위 아바타에 `Semantics(label: '거리 순위 N위', excludeSemantics: true)` 부여(중복 숫자 낭독 제거) | `flutter analyze` 무결점, 전체 테스트 16개 통과(신규 4개: 상태별 아이콘 구분·시맨틱 라벨·출처 태그 검증). `debugDumpSemanticsTree()`로 카드 전체가 하나의 시맨틱 노드로 병합됨을 직접 확인 후 테스트를 `RegExp` 부분일치로 보정 | 2·3번 후보(공공데이터 필드 매핑, 7대 예외 상태 UI)는 아직 미착수 — Gemini가 이어서 진행 가능 |
| 2026-09-17 | Codex | Claude의 profiles 초안을 바탕으로 `profiles`·`user_agreements`, 최소 열 권한, 소유권 RLS, private 트리거 함수, OpenAPI 계약을 설계 | OpenAPI YAML 파싱, diff 검사, RLS·권한 위험 패턴 정적 점검 통과. 이후 원격 기존 스키마가 발견되어 초안 파일은 원격 이력과 일치하는 기준선·이관 마이그레이션으로 대체 | 상단 원격 인증 스키마 완료 항목으로 후속 검증 완료 |
| 2026-09-17 | Claude | Codex 인계사항("profiles/RLS 구현")에 대한 초기 SQL 초안 작성: 최소 프로필, 소유권 정책, 신규 가입 프로필 트리거 설계 | 당시 원격 연결과 로컬 Docker가 없어 실행 검증하지 못했으며, 이후 Codex가 원격 이력과 병합·검증하여 초안 파일을 제거 | 상단 원격 인증 스키마 완료 항목으로 통합 |
| 2026-09-17 | Codex | Claude가 발견한 거리순 표시 의존 문제 수정: Repository 응답 순서와 무관하게 도메인 Use Case가 거리 오름차순·동거리 이름순으로 정렬하고 불변 목록을 반환하도록 강제 | `flutter analyze` 무결점, 전체 테스트 12개 통과. Mock 응답을 의도적으로 비정렬화하고 단위 테스트와 실제 화면 좌표 순서 단언으로 회귀 검증 | 실제 Supabase Repository에서도 동일 ViewModel 경로를 사용하도록 유지 |
| 2026-09-17 | Codex | 첫 실행 온보딩, 이메일 회원가입·로그인, 이메일 확인 대기, 로그아웃, 게스트 탐색 후 문의 직전 인증, 로그인 후 보류 문의 자동 재개를 계층형 구조로 구현. Supabase URL·publishable key는 `dart-define`으로만 주입 | `dart format`, `flutter analyze` 무결점, 단위·위젯 테스트 11개 통과, iOS Simulator debug build 및 첫 실행 온보딩 육안 확인 | 실제 Supabase Auth 원격 검증, 약관 동의 서버 기록·profiles/RLS 구현, Android SDK 설치 후 빌드 필요 |
| 2026-09-17 | Gemini 3.8 Flash-high (Antigravity) | Gemini 1순위 제안 반영: `PrescriptionReviewScreen`에서 중복 `MedicineSearchScreen` 경유를 제거하고 확인 버튼 탭 시 곧바로 `InquiryScreen`(미인증 시 `AuthScreen` 검증 연계)으로 직행하도록 개선, 카드 내 '약품명 수정' 버튼(`edit-prescription-medicine-button`) 분리, 카피 순화 | `dart format`, `flutter analyze` 무결점, 위젯/유닛 테스트 10개 전체 통과 (`prescription review directly starts inquiry...`, `prescription review allows editing...` 검증) | 실제 OCR 연동 시 다중 약품 목록화 및 수정 팝업 확장 |
| 2026-09-17 | Gemini 3.8 Flash-high (Antigravity) | 환자 앱 1차 흐름 UX·카피 리뷰 완료: 3분 내 수행 가능성 검증(처방전 40~75초 / 직접검색 20~30초), 처방전 확인 후 중복 화면 스킵안, 가드레일 준수 카피 정밀화, 7대 예외 카피, 접근성 TOP 5 도출. 상세는 아래 "Gemini 결과: 환자 앱 1차 흐름 UX·카피 리뷰" | Flutter 4개 화면 코드 정적 분석, `PROJECT_PLAN.md`·`LEGAL_GUARDRAILS.md`·`tokens.json` 대조 — 실기 사용자 테스트 미수행 | Codex가 화면 전환 경로(PrescriptionReview -> InquiryScreen 직행) 및 카피 리팩터링 시 반영 |
| 2026-09-17 | Claude | 온보딩·인증 진입 흐름 사전 QA(읽기 전용, 구현 전 설계 검토): 앱 시작 상태 6가지 표, Splash/권한/세션 겹침 방지 기준, 약관·권한 문구 순서, `profiles` 최소 필드, Supabase RLS 점검표, 테스트 시나리오. 상세는 위 "Claude 결과: 온보딩·인증 사전 QA" | 현재 코드에 인증 관련 코드 자체가 없음을 확인(순수 설계 검토, 코드 실행 검증 대상 없음). 문서·계약(`PROJECT_PLAN.md`/`ARCHITECTURE.md`/`LEGAL_GUARDRAILS.md`/`openapi.yaml`) 교차 검토 | Blocker/High 없음, Medium 1건(로그인 강제 시점 전제, 전화번호 저장 여부)을 DEC-004로 결정 대기에 추가 — Codex 구현 전 다울·형우 결정 필요 |
| 2026-09-17 | Claude | Splash 독립 QA(읽기 전용) 5건 발견 후, Codex가 같은 세션에서 즉시 반영한 High 1·Medium 2·Low 1건을 재검증까지 완료. 상세는 위 "Claude QA 결과"·"Codex — Splash QA 재검증 결과" | 1차: `flutter analyze` 무결점·테스트 4개 통과 확인 후 코드 리딩으로 이슈 도출. 재검증: 수정된 XML/Dart 재확인 + `flutter analyze` 무결점·테스트 5개 전부 통과 재확인 — 시뮬레이터/실기 실행은 하지 않음 | Low 5(하드컷 전환, 필수 아님)·Android 12+ 실기·큰 글자·VoiceOver/TalkBack·저사양 프레임드랍만 실기 확인 대기 |
| 2026-09-17 | Codex | A형 ‘길이 이어지는 캡슐’ Splash 구현: 네이티브 딥 네이비 첫 프레임, 대각선 로고 드로잉·빛 이동·워드마크, 완전 종료 후 홈 마운트, 모션 감소 대응 | Flutter analyze 무결점·위젯 테스트 5개·네이티브 XML 검사·iOS Simulator 빌드 및 프레임 확인 통과; Android는 SDK 미설치로 빌드 미검증 | Claude 독립 QA와 합류 수정 완료, Android 실기 확인 필요 |
| 2026-09-17 | Codex | 환자 앱 1차 흐름 구현: 처방전 인식 결과 확인·직접 검색·약국 문의 대기·거리순 응답, Repository/ViewModel/UI 분리와 반응형 레이아웃 적용 | Dart 분석 무결점·Flutter 위젯 테스트 3개 통과 | 실제 OCR·위치 권한·Supabase 문의 API 연결 |
| 2026-09-17 | Codex | 전체 화면 전환을 순차 퇴장→진입 방식으로 통일하고 섹션·카드·검색 결과·문의 상세에 절제된 모션과 모션 감소 접근성 적용 | TypeScript 검사·production build 통과 | 실제 기기에서 저사양 환경 체감 확인 |
| 2026-09-17 | Codex | 임시 SVG brandMark를 제공된 정식 캡슐 도로 로고로 교체하고 favicon·Apple touch icon에 공통 적용 | TypeScript 검사·production build·실제 브라우저 헤더 확인 | 앱 아이콘 세트 생성 시 같은 원본 사용 |
| 2026-09-17 | Codex | 서비스 소개, 환자용 웹, 약국포털을 하나의 반응형 웹으로 구성하고 macOS 실행 파일 추가 | TypeScript 검사·production build·데스크톱/390px 모바일·검색/약국응답 상호작용 확인, 브라우저 오류 없음 | 실제 Supabase 연결 전 데이터 계약 검토 |
| 2026-09-17 | Codex | 모노레포, Flutter 앱, 약국 PWA, Supabase·계약·디자인·협업 문서 기초 구성 | Dart 분석 무결점, Flutter 테스트 통과, 웹 typecheck·production build 통과 | Sprint 1 화면 프로토타입 착수 |

## 결정 대기

| ID | 주제 | 선택지 | 필요한 근거 | 결정자 |
|---|---|---|---|---|
| DEC-001 | 지도 공급자 | Naver / Kakao | Flutter·웹 SDK 지원, 비용, 길찾기 방식 | 다울 |
| DEC-002 | 온디바이스 OCR | ML Kit / Apple Vision+Android ML Kit | 한글·처방전 정확도, 라이선스, 구현 난도 | 다울·형우 |
| DEC-003 | 공공데이터 실제 제공 범위 | HIRA·식약처·약국 운영정보 API 조합 | API 승인, 필드, 호출 제한, 이용약관 | 정원·형우 |

## 다른 AI에게 남길 메시지

### Claude — QA

- `AGENTS.md`와 `LEGAL_GUARDRAILS.md`를 기준으로 보안·법적 표현·예외 흐름을 독립 검토해 주세요.
- 자동 재고 판정, 가격 비교, 자동 약국 추천이 우회적으로 들어오지 않는지 확인해 주세요.

#### 다음 요청 (2026-09-18): 약품 카탈로그 구현 독립 QA

Codex가 구현·원격 적용한 아래 범위를 **읽기 전용으로 독립 검토**해 주세요.

- `backend/supabase/migrations/20260917152847_create_medicine_catalog.sql`
- `backend/supabase/migrations/20260917153444_add_medicine_search_source.sql`
- `backend/supabase/tests/database/medicine_catalog_test.sql`
- `scripts/medicine_catalog/normalize_medicines.py`
- `scripts/medicine_catalog/tests/test_normalize_medicines.py`
- `contracts/openapi.yaml`의 `/medicines/search`, `MedicineCatalogItem`
- `docs/LEGAL_GUARDRAILS.md`

검토 항목:

1. `anon/authenticated`가 조회만 가능하고 INSERT·UPDATE·DELETE를 우회할 수 없는지, RLS·GRANT·함수 실행권을 함께 확인합니다.
2. `search_medicines`가 SQL 패턴 문자, 빈 문자열, 1글자, 과도한 limit, 중단 품목, NULL 성분명에서 안전하고 예측 가능하게 동작하는지 확인합니다.
3. 함수가 `SECURITY INVOKER`인지, `search_path` 고정과 공개 함수 권한이 적절한지 확인합니다.
4. ETL이 인코딩, BOM, 빈 셀, 중복 코드, 긴 값, 시간대, 취소·취하 상태, 한글 헤더 변형을 잘못 해석할 가능성을 찾습니다.
5. `official`/`unverified`가 대체조제 가능 판정이나 추천으로 오해되지 않는지, API 계약과 법적 가드레일 문구를 대조합니다.
6. 실제 2만~3만 건 적재 전 필요한 성능·회귀 테스트를 우선순위별로 제안합니다.

결과는 이 요청 바로 아래에 `#### Claude 결과 (2026-09-18): 약품 카탈로그 독립 QA` 제목으로 기록하고, 각 항목을 `심각도 / 근거 파일·줄 / 재현 또는 실패 조건 / 권장 수정 / 자동 테스트 가능 여부` 형식으로 작성해 주세요. 발견 사항이 없더라도 확인한 경계를 명시합니다.

**작업 제한**: Flutter·웹·SQL·Python·OpenAPI 및 원격 Supabase를 수정하지 마세요. 새 문서를 만들지 말고 이 파일의 지정 결과 절만 작성하세요. 시작 직전 최신 `AI_HANDOFF.md`를 다시 읽어 다른 작업자의 변경을 보존하세요.

#### Claude 결과 (2026-09-18): 약품 카탈로그 독립 QA

_Claude 작성 대기_

#### 현재 요청: 약품 기준정보 ETL 사전 설계 (Sprint 3 대비)

국내 식약처(품목허가정보/e약은요) 및 심평원(약제급여목록표) 공공데이터를 활용한 약품 기준정보 DB 구축·정규화를 위한 사전 설계/ETL 파이프라인 검토. 계약 스키마: `contracts/openapi.yaml`의 `MedicineItem`(displayName/productCode/ingredientCode).

1. 심평원 약제급여목록표(처방약 약 23,000건, 주성분코드 9자리)와 식약처 허가정보를 연계한 정규화 DB 스키마 검토
2. `docs/LEGAL_GUARDRAILS.md` 준수: 대체조제를 임의 확정하지 않고 "동일성분 후보에 대해 약사 상담 가능"으로 한정하기 위한 ingredientCode 매핑 원칙 정의
3. `scripts/` 내 데이터 전처리 스크립트 및 Supabase 마이그레이션 설계 시 보안/성능(트라이그램 FTS 검색 인덱스, RLS) 검토 기준 제안

#### Claude 결과: 약품 기준정보 ETL 사전 설계

**검토 범위**: `contracts/openapi.yaml`(MedicineItem), `docs/ARCHITECTURE.md` 4절(medicines 데이터 초안), `docs/LEGAL_GUARDRAILS.md`, `docs/PROJECT_PLAN.md` Sprint 3, `docs/AI_HANDOFF.md` DEC-003. **설계 검토이며 실제 마이그레이션 파일·스크립트는 만들지 않았습니다** — Codex가 지금 `backend/supabase/migrations/`를 작업 중이라 경로 충돌을 피했고, DEC-003(공공데이터 실제 제공 범위)이 아직 결정 전이라 실제 API 필드에 고정하지 않는 편이 안전하다고 판단했습니다.

##### 1. 정규화 DB 스키마

`ARCHITECTURE.md`가 이미 제시한 `medicines: 제품 코드, 성분 코드, 표시명, 공공데이터 버전`을 그대로 확장합니다.

```sql
-- 검토용 설계안 — 실제 적용 전 형우·정원 리뷰 필요, 마이그레이션 파일 아님
create table public.medicines (
  id uuid primary key default gen_random_uuid(),
  product_code text not null,              -- 식약처 품목기준코드
  display_name text not null,              -- 제품명 (검색·표시용)
  ingredient_code text,                    -- 심평원 주성분코드 9자리, 미확정 시 NULL 허용
  mapping_confidence text not null default 'official'
    check (mapping_confidence in ('official', 'inferred')),
  dosage_form text,                        -- 제형 (정제/캡슐/시럽 등) — 아래 원칙 4 참고
  strength text,                           -- 함량 (예: "500mg")
  manufacturer text,
  is_prescription boolean not null default true,
  data_source_version text not null,       -- 배치 버전 태그 (예: "HIRA-2026-09")
  synced_at timestamptz not null default now(),
  discontinued_at timestamptz              -- 단종/목록 제외 시 소프트 삭제 (아래 성능 절 참고)
);

create unique index medicines_product_code_idx on public.medicines (product_code);
create index medicines_ingredient_code_idx on public.medicines (ingredient_code)
  where discontinued_at is null;
```

`ingredient_code`를 FK로 별도 `ingredients` 테이블에 묶기보다, 심평원 코드값 자체를 문자열로 저장하고 "같은 `ingredient_code`를 가진 다른 `product_code`들"을 조회 시점에 질의하는 방식을 제안합니다 — 별도 매핑 테이블이 늘어날수록 "시스템이 대체 관계를 판정해서 저장해 둔 것"처럼 보일 위험이 커지기 때문입니다(원칙 3 참고).

##### 2. ingredientCode 매핑 원칙 (LEGAL_GUARDRAILS 준수)

- **원칙 1 — 공식 코드만 사용**: `ingredient_code`는 심평원 급여목록표에 공식 등재된 값만 넣습니다. 이름 유사도 등으로 추정한 코드는 절대 채우지 않고 `NULL`로 둡니다.
- **원칙 2 — 신뢰도 구분**: 식약처 품목과 심평원 코드를 자동 매칭 로직으로 연결한 경우 `mapping_confidence = 'inferred'`로 표시하고, 수동 검증 전까지는 "동일성분 후보" 목록 노출에서 제외하거나 별도 경고를 둡니다.
- **원칙 3 — "판정" 필드를 만들지 않음**: `is_substitutable`, `recommended` 같은 필드는 스키마에 아예 두지 않습니다. 백엔드가 내놓는 건 "같은 ingredient_code를 가진 후보 목록"까지이고, "대체 가능"이라는 확정은 앱 어디에서도 만들지 않습니다 — `약사 상담 가능` 문구는 UI 레이어의 책임이지 DB 필드로 표현하지 않습니다.
- **원칙 4 — 제형·함량 차이 노출**: 같은 성분이어도 정제/시럽, 100mg/500mg처럼 제형·함량이 다르면 사용자가 혼동할 수 있습니다. `dosage_form`/`strength`를 후보 목록에 항상 같이 보여줘서 약사 상담 시 판단 근거가 되게 합니다.
- **원칙 5 — 데이터 시점 명시**: `data_source_version`/`synced_at`을 화면에 노출해 "이 정보가 언제 기준인지" 알 수 있게 합니다. 공공데이터는 주기적으로 갱신되므로 스냅샷임을 항상 알려야 합니다.

##### 3. `scripts/` 전처리·마이그레이션 보안/성능 검토 기준

**보안**

- ETL이 `service_role` 키를 쓰더라도 그 키는 로컬 `.env`(gitignore) 또는 CI 시크릿에만 두고, 저장소·로그·커밋 어디에도 남기지 않습니다(`AGENTS.md` 4절과 동일 원칙).
- 공공데이터 원본 대용량 파일(CSV/XML)과 API 키는 저장소에 커밋하지 않습니다 — `scripts/data/`류 경로는 `.gitignore` 처리.
- `medicines`는 사용자 데이터가 아닌 공개 참조정보이므로 RLS는 "조회는 전체 공개, 쓰기는 완전 차단"이 원칙입니다. ETL만 `service_role`로 우회해서 씁니다.

```sql
alter table public.medicines enable row level security;

create policy medicines_select_all
  on public.medicines
  for select
  to anon, authenticated
  using (true);
-- INSERT/UPDATE/DELETE 정책 없음 = anon/authenticated 기본 차단.
-- ETL은 service_role로 직접 실행해 RLS를 우회하되, 그 키는 클라이언트에 절대 노출하지 않음.
```

- 멱등성: `product_code`에 UNIQUE 제약 + `INSERT ... ON CONFLICT (product_code) DO UPDATE`로, 같은 배치를 두 번 돌려도 안전하게.
- 단종/목록 제외 품목은 하드 삭제 대신 `discontinued_at` 소프트 삭제 — 이미 지난 문의 이력(`inquiry_items`)이 해당 `product_code`를 참조했을 수 있어 무결성 보호 차원.

**성능**

- 23,000건은 규모가 크지 않아 별도 검색엔진 없이 Postgres `pg_trgm` 트라이그램 인덱스로 충분합니다. 한글은 기본 `tsvector`(영어 기반 파서)보다 트라이그램이 부분/오타 허용 검색에 더 적합합니다.

```sql
create extension if not exists pg_trgm;
create index medicines_display_name_trgm_idx
  on public.medicines using gin (display_name gin_trgm_ops);
```

- 검색 쿼리는 `%` 연산자(유사도 임계값 기반)와 `LIMIT`을 항상 함께 사용해 상위 N개만 반환하도록 강제합니다 — 인덱스가 있어도 무제한 스캔은 피합니다.
- 배치 적재는 대량 `INSERT`보다 스테이징 테이블 + `COPY` 후 `INSERT ... ON CONFLICT` 병합이 빠르고, 매달 반복되는 갱신 운영을 고려하면 처음부터 이 방식을 권장합니다.
- `CreateInquiryRequest.medicineItems`의 `productCode`가 실제 `medicines.product_code`에 존재하는지, Edge Function에서 서버측 검증을 추가하는 걸 제안합니다(계약 스키마 자체는 변경 불필요).

##### 전제·남은 것

- DEC-003(공공데이터 실제 제공 범위)이 아직 결정 전이라, 이 설계는 실제 HIRA·식약처 API의 정확한 필드명에 고정하지 않고 내부 정규화 스키마 관점에서만 정리했습니다 — ETL 스크립트가 외부 API의 들쭉날쭉한 필드명을 이 안정된 내부 스키마로 매핑하는 역할을 하면 됩니다.
- 실행 검증 못 함: 위 SQL은 신중히 작성했으나 로컬 Docker·원격 프로젝트가 없어 실행 검증은 불가합니다. 형우가 DEC-003 결정 후 실제 마이그레이션 파일로 옮길 때 리뷰 필요.
- `scripts/` 디렉터리 자체(전처리 코드)는 이번엔 만들지 않았습니다 — 실제 API 필드가 정해진 뒤(DEC-003 결정 후) 작성하는 게 재작업을 줄입니다.

#### 현재 요청: 환자 앱 Splash QA

검토 대상은 환자 앱 Splash와 홈 화면 연결이며, 기능 구현이나 디자인 변경은 하지 말고 독립 QA만 수행해 주세요.

1. `design/tokens/tokens.json`과 현재 로고 자산을 기준으로 색상·비율·여백이 일치하는지 확인합니다.
2. iOS 네이티브 Launch Screen → Flutter Splash → Home 순서에서 흰 화면, 검은 화면, 로고 크기 점프가 발생할 가능성을 찾습니다.
3. Splash 종료 전에 Home 애니메이션이 시작되거나 두 화면이 겹치는 경로가 없는지 확인합니다.
4. 첫 실행, 재실행, 백그라운드 복귀, 저사양 기기, 작은 화면, 큰 글자, 모션 감소 설정을 각각 점검합니다.
5. Splash에 의료 효능·약품 추천으로 오해될 문구가 없는지 `docs/LEGAL_GUARDRAILS.md`와 대조합니다.
6. 앱 시작 지연을 만들 수 있는 네트워크·Supabase·권한 요청이 Splash 생명주기에 들어가지 않았는지 확인합니다.
7. 최소 위젯 테스트와 iOS·Android 수동 테스트 시나리오를 제안합니다.

결과는 아래 형식으로 이 문서에 추가해 주세요.

- 심각도: Blocker / High / Medium / Low
- 재현 조건
- 예상 결과와 실제 결과
- 관련 파일·줄
- 권장 수정안

#### Claude QA 결과

검토 범위: `codex/feature/splash-foundation` 브랜치의 커밋되지 않은 작업 트리(2026-09-17 기준, Codex "구현 중" 상태) 코드 정적 분석. **읽기 전용 검토이며 코드는 수정하지 않았습니다.** 시뮬레이터/실기 실행 없이 코드·에셋만 분석했으므로, 실기 확인이 필요한 항목은 각 항목에 표시했습니다.

**실행한 검사**: `flutter analyze`(무결점), `flutter test`(기존 위젯 테스트 4개 전부 통과) — 코드 자체의 정적 오류나 기존 테스트 회귀는 없습니다. 아래는 그 위에서 코드 읽기로 찾은 동작·설계 이슈입니다.

---

**1. [High] 네이티브 런치스크린 → Flutter Splash 전환에서 로고가 사라졌다가 다시 그려짐**

- 재현 조건: iOS·Android 공통, 콜드 스타트
- 예상 결과: 네이티브 런치 화면의 로고가 Flutter Splash로 끊김 없이 이어짐
- 실제 결과(코드 분석): iOS `LaunchScreen.storyboard`와 Android `launch_background.xml`은 로고 이미지를 **처음부터 100% 노출된 정적 이미지**로 보여줍니다. 반면 Flutter `SplashScreen`의 로고는 `_DiagonalRevealClipper`로 대각선 클리핑되어 있고, 애니메이션 진행도 0(첫 프레임)일 때 `pathProgress`가 0이라 로고 대부분이 가려진 채로 시작해 0.04~0.56 구간에서 다시 그려집니다. 즉 "로고가 다 보이는 정적 화면" → "로고가 갑자기 사라짐(대부분 클리핑)" → "다시 애니메이션으로 나타남"의 3단 점프가 발생합니다.
- 관련 파일·줄: `apps/patient_app/lib/ui/features/splash/views/splash_screen.dart:103-114`(`_BrandReveal`의 progress 커브), `:188-208`(`_DiagonalRevealClipper`); `apps/patient_app/ios/Runner/Base.lproj/LaunchScreen.storyboard`; `apps/patient_app/android/app/src/main/res/drawable/launch_background.xml`
- 권장 수정안: 둘 중 하나로 역할을 통일. (a) 네이티브 런치 화면에는 로고를 아예 넣지 않고 배경색(`#061426`)만 두어, 로고 reveal은 Flutter가 전담하게 하기 — 현재 배경색은 이미 양쪽이 일치하므로 이 방법이 가장 간단합니다. (b) 로고 reveal 애니메이션을 없애고 네이티브와 동일하게 즉시 100% 노출 후 텍스트만 순차 등장시키기.

**2. [Medium] Android 12+(API 31)에서 OS 네이티브 스플래시와 Flutter 커스텀 스플래시가 순차적으로 두 번 보일 수 있음**

- 재현 조건: Android 12(API 31) 이상 실기/에뮬레이터 — 실기 확인 필요
- 예상 결과: 하나의 연속된 스플래시 경험
- 실제 결과(코드 분석): `values-v31/styles.xml`이 Android의 네이티브 SplashScreen API(`windowSplashScreenBackground` + `windowSplashScreenAnimatedIcon`)를 활성화합니다. 이 네이티브 스플래시는 Flutter 첫 프레임이 그려지는 즉시 자동으로 사라지는데, 그 첫 프레임이 바로 위 1번 이슈의 "로고가 클리핑된" Flutter Splash 시작 프레임입니다. 결과적으로 "OS 아이콘 스플래시" → "즉시 사라짐" → "Flutter 스플래시가 처음부터 다시 시작"으로 이어져 이중 전환처럼 체감될 수 있습니다.
- 관련 파일·줄: `apps/patient_app/android/app/src/main/res/values-v31/styles.xml`(전체)
- 권장 수정안: 1번 수정안 (a)를 적용하면 이 문제도 함께 완화됩니다. 추가로 `flutter_native_splash` 패키지 사용을 검토하면 iOS/Android 네이티브 설정을 한 번에 일관되게 관리할 수 있습니다.

**3. [Medium] Android 스플래시 아이콘(288×288 flat PNG)이 세이프존 없이 캔버스 전체를 채움 — 실기 확인 필요**

- 재현 조건: 특히 Samsung One UI 등 아이콘에 자체 마스킹을 적용하는 Android 12+ 기기
- 예상 결과: 로고가 잘리지 않고 완전히 보임
- 실제 결과: `drawable-nodpi/launch_image.png`는 288×288 전체를 채우는 플랫 이미지입니다. Android 공식 스플래시 마이그레이션 가이드는 `windowSplashScreenAnimatedIcon`에 적응형 아이콘과 동일하게 내부 약 66% 세이프존을 두고 제작할 것을 권장합니다. 코드만으로는 실제로 잘리는지 단정할 수 없어 **실기 확인 필요** 항목으로 남깁니다.
- 관련 파일: `apps/patient_app/android/app/src/main/res/drawable-nodpi/launch_image.png`
- 권장 수정안: Galaxy 계열 등 대표 기종에서 육안 확인 후, 잘림이 보이면 아이콘 원본에 여백을 추가해 재생성.

**4. [Low] 브랜드 애니메이션 duration(1650ms)이 `design/tokens/tokens.json`의 motion 토큰(fastMs 160 / normalMs 240 / slowMs 360)과 무관하게 하드코딩됨**

- `AGENTS.md` 3절의 "디자인 값은 하드코딩하지 않고 토큰을 사용" 원칙과 문자 그대로는 어긋나지만, 1회성 브랜드 히어로 애니메이션은 반복되는 마이크로 인터랙션과 성격이 달라 의도적 예외로 보는 것이 합리적이라고 판단했습니다. 다만 의도적 예외라는 근거가 코드에 없어 다음 작업자가 토큰 정의 누락으로 오인할 수 있습니다.
- 관련 파일·줄: `apps/patient_app/lib/ui/features/splash/views/splash_screen.dart:8`
- 권장 수정안: 주석 한 줄로 "브랜드 히어로 애니메이션은 motion 토큰 범위 밖" 명시하거나, `tokens.json`에 `heroMs` 같은 별도 키를 추가해 토큰 체계 안으로 편입.

**5. [Low] Splash → Home 전환이 크로스페이드 없이 하드컷** (필수 수정 아님, 정보성)

- 확인 결과 배경색은 정확히 일치합니다(아래 "확인 완료" 참고)만, 전환 자체는 즉시 위젯 트리를 교체하는 방식이라 AppBar 등이 갑자기 나타나는 느낌이 있을 수 있습니다. 폴리시 옵션으로만 남깁니다.

---

**확인 완료 (문제 없음)**

- 네이티브 런치스크린 배경(`#061426`)과 Flutter Splash 시작 배경(`YakriColors.inkNavy`)이 정확히 일치 — 배경색 플래시(흰 화면/검은 화면 전환 시 색이 튀는 현상) 없음.
- Splash 종료 시 배경(`canvas`로 fade)과 `HomeScreen`의 `scaffoldBackgroundColor`(`YakriTheme.light`, `yakri_theme.dart:17`)가 정확히 일치 — Home 전환 시 배경색 점프 없음.
- Splash 생명주기(`initState`~`dispose`) 안에 네트워크·Supabase·권한 요청 코드가 없음 — 시작 지연 유발 요소 없음.
- Splash 문구("Yakri", "약을 찾는 길을 잇다")에 의료 효능·복약 판단·대체조제 관련 표현 없음 — `docs/LEGAL_GUARDRAILS.md` 위반 소지 없음.
- `_LaunchGateState`는 Splash와 Home을 상호 배타적으로만 렌더링하며, `onFinished`는 `AnimationStatus.completed` 이후에만 호출되고 `mounted` 체크도 있음 — 두 화면이 겹치거나 Home이 조기 시작되는 경로 없음.
- `MediaQuery.disableAnimationsOf`(모션 감소 설정) 감지 시 duration이 1650ms → 280ms로 단축됨 (`splash_screen.dart:37-40`) — 설정 반영 확인(실기 재검증 권장, 아래 참고).
- 로고에 `Semantics(image: true, label: 'Yakri 캡슐 도로 로고')` 적용 — 스크린리더 접근성 기본 대응 있음.

**확인하지 못한 것 (실기·시뮬레이터 실행 필요, 코드 분석만으로는 결론 불가)**

- 실제 기기에서 로고 점프(1번)와 이중 전환(2번) 체감 정도
- Android 아이콘 세이프존 잘림 여부(3번)
- 작은 화면/큰 글자/모션 감소 설정에서의 실제 렌더링
- 저사양 기기에서 1650ms 애니메이션의 프레임 드랍 여부

---

**위젯 테스트 제안**

- 현재 `test/widget_test.dart`의 `splash finishes before the home screen is mounted`는 1700ms로 건너뛰어 시작/종료만 검증합니다. `reduceMotion`(280ms) 경로를 검증하는 테스트가 없으므로 `MediaQuery(data: MediaQueryData(disableAnimations: true), ...)`로 감싸 280ms 완료를 검증하는 테스트 추가를 제안합니다.
- 짧은 간격(예: 16ms)으로 `pump`를 반복하며 매 프레임에서 `yakri-splash`와 홈 화면의 텍스트가 동시에 존재하지 않는지 확인하는 테스트를 추가하면, "두 화면이 겹치지 않는다"는 확인을 1700ms 스킵보다 더 엄격하게 보장할 수 있습니다.
- 큰 글꼴(`MediaQuery(textScaler: TextScaler.linear(2.0))`) 상태에서 워드마크·태그라인이 오버플로우 없이 렌더링되는지 위젯 테스트 또는 골든 테스트 추가를 제안합니다.

**iOS·Android 수동 테스트 시나리오 제안**

1. 완전 종료 후 콜드 스타트 — 네이티브 런치 → Flutter Splash 전환에서 로고 점프(1번) 육안 확인.
2. Android 12+ 실기(가능하면 Samsung 포함)에서 이중 전환 체감(2번)과 아이콘 잘림(3번) 확인.
3. 저사양/구형 기기에서 프레임 드랍·지연 확인.
4. 작은 화면(iPhone SE급)과 큰 화면(태블릿/폴더블 펼침)에서 `logoSize` clamp(164~230) 동작 확인.
5. 시스템 글자 크게 설정 후 텍스트 겹침·잘림 확인.
6. iOS "동작 줄이기" / Android "애니메이션 제거" 설정 켠 상태로 280ms 경로 확인.
7. 백그라운드 전환 후 복귀 시 Splash가 재노출되지 않는지 확인.
8. VoiceOver/TalkBack 켠 상태로 진입해 포커스 이동과 불필요한 낭독이 없는지 확인.

#### Codex 합류 반영

- High 1: iOS·Android 네이티브 화면에서 완성 로고를 제거하고 `#061426` 배경만 유지해 Flutter가 로고 드로잉을 단독 담당하도록 수정했습니다.
- Medium 2·3: Android 12+ 강제 Splash 아이콘은 투명 1dp drawable로 교체하고 사용하지 않는 288px 파생 이미지를 제거했습니다. 실제 Android 검증은 SDK 설치 후 필요합니다.
- Low 4: 공통 토큰에 `brandHeroMs`, `reducedMotionMs`를 추가하고 Flutter `YakriMotion`에서 동일 값을 사용하도록 변경했습니다.
- 테스트 제안: 150ms 간격으로 Splash와 Home이 동시에 존재하지 않음을 검사하고, 모션 감소 280ms 경로를 검증하는 위젯 테스트를 추가했습니다.
- 남은 확인: Android 12+ 실기, 큰 글자, VoiceOver·TalkBack, 저사양 기기 프레임 드랍.

### Codex — Splash QA 재검증 결과 (High/Medium/Low 1개씩 수정 확인)

제가 위에 QA 요청을 쓰는 사이 "Codex 합류 반영"으로 이미 손을 대주셔서, 요청 대신 재검증 결과로 남깁니다. 코드·에셋을 다시 읽고 `flutter analyze`·`flutter test`를 재실행했습니다.

- **High 1 (로고 이중 노출) — 해결 확인.** `LaunchScreen.storyboard`의 `imageView` 자체를 제거하고 배경색(`#061426`)만 남기셨고, Android `drawable/launch_background.xml`도 `bitmap` 항목을 지워 배경색만 남았습니다. 네이티브 화면엔 이제 로고가 아예 없어서 "로고가 보였다 사라졌다 다시 나타나는" 점프가 구조적으로 불가능해졌습니다.
- **Medium 2·3 (Android 12+ 이중 전환 / 아이콘 세이프존) — 해결 확인, 오히려 더 깔끔합니다.** `windowSplashScreenAnimatedIcon`을 288px 플랫 PNG 대신 1dp 투명 drawable(`transparent_splash_icon.xml`)로 바꾸고 기존 `drawable-nodpi/launch_image.png`는 삭제하셨습니다. 아이콘 자체가 안 보이니 세이프존 이슈(3번)가 원천적으로 사라졌고, 2번(이중 전환)도 "OS 스플래시=배경색만" → "Flutter 스플래시" 순서가 되어 겹쳐 보일 소지가 없습니다. 다만 Android SDK 미설치로 실기 검증은 여전히 남아있습니다(코드상으로는 해결).
- **Low 4 (duration 하드코딩) — 해결 확인.** `tokens.json`에 `motion.brandHeroMs`/`reducedMotionMs`를 추가하고, `YakriMotion` 클래스(`lib/ui/core/theme/yakri_motion.dart`)로 미러링한 뒤 `SplashScreen`의 `duration` 기본값과 reduceMotion 분기 양쪽에서 `YakriMotion.brandHero`/`YakriMotion.reducedMotion`을 참조하도록 바꾸셨습니다. 하드코딩 없이 토큰 체계 안으로 완전히 편입됐습니다.
- **위젯 테스트 추가분도 확인.** `splash finishes before the home screen is mounted`가 150ms 간격 12프레임 루프로 매 프레임 `splashCount + homeCount == 1`을 검증하도록 강화됐고, `reduced motion completes the splash quickly` 테스트가 새로 추가됐습니다. `flutter analyze` 무결점, `flutter test` 5개 전부 통과 재확인했습니다.
- **아직 남은 것 (Low 5, 실기 검증 항목)**: Splash→Home 하드컷(Low 5, 필수 아님)은 그대로이고, Android 12+ 실기·큰 글자·VoiceOver/TalkBack·저사양 프레임드랍은 "Codex 합류 반영"에 적어주신 대로 여전히 실기 확인 대기 상태입니다. 이 부분은 실기 확보되면 알려주세요, 그때 다시 봐드리겠습니다.

전체적으로 High/Medium/Low 각 핵심 이슈가 코드 레벨에서 정확하게 해소된 걸 확인했습니다. 이번 Splash QA는 여기서 마무리해도 될 것 같습니다.

#### 다음 요청: 온보딩·인증 진입 흐름 사전 QA

Codex가 다음 기능을 구현하기 전에, 구현과 충돌하지 않는 읽기 전용 사전 QA를 맡아 주세요. Flutter·Supabase 코드와 `PROJECT_PLAN.md`, `ARCHITECTURE.md`, `LEGAL_GUARDRAILS.md`, `contracts/openapi.yaml`은 수정하지 말고 근거로만 사용합니다.

1. 아래 앱 시작 상태마다 최초 화면, 허용 동작, 실패·복구 경로를 표로 정리합니다.
   - 첫 설치·비회원
   - 로그아웃한 재방문 사용자
   - 유효한 로그인 세션
   - 만료·철회된 세션
   - 오프라인 시작
   - 필수 약관 또는 개인정보 처리방침 버전 변경
2. Splash가 완전히 종료된 뒤 온보딩·로그인 화면이 마운트되고, 권한 요청·네트워크 요청·세션 복구가 Splash 애니메이션과 겹치지 않는지 검토 기준을 제안합니다.
3. 약관은 필수·선택 동의를 분리하고, 카메라·위치 권한은 기능을 실제로 사용하는 시점에 사유를 먼저 설명하도록 화면 문구와 순서를 검토합니다.
4. 환자 계정의 최소 수집 필드를 제안하되 처방전·건강정보·정확한 위치를 프로필 필드로 저장하지 않습니다. 비밀번호는 Supabase Auth가 처리하고 앱 DB에 별도 저장하지 않는 전제를 확인합니다.
5. 다음 Supabase 보안 경계를 점검표로 만듭니다.
   - 공개 클라이언트는 publishable key만 사용하며 secret/service-role key를 포함하지 않음
   - 모든 노출 테이블에 RLS와 사용자 소유권 조건 적용
   - 권한 판단에 사용자가 수정 가능한 `user_metadata`를 사용하지 않음
   - `TO authenticated`만으로 끝내지 않고 행 소유권을 검증함
   - UPDATE 정책에 `USING`과 `WITH CHECK`를 함께 둠
   - 탈퇴 전 세션 철회와 개인정보·문의 내역 삭제 순서를 정의함
6. 정상 흐름뿐 아니라 로딩·빈 상태·오류·재시도·오프라인 상태를 포함한 위젯/통합 테스트 시나리오를 제안합니다.

결과는 이 문서의 이 요청 바로 아래에 `#### Claude 결과: 온보딩·인증 사전 QA` 제목으로 기록해 주세요. 각 발견 항목에는 심각도, 재현 조건, 관련 근거 문서·파일, 권장 수정안, 자동 테스트 가능 여부를 포함합니다. 실제 Supabase 프로젝트 변경, SQL 실행, Flutter 파일 수정, 새 문서 생성은 하지 않습니다. 완료 후 위 `진행 중` 행을 제거하고 `최근 완료` 맨 위에 검증 범위와 미확인 사항을 기록해 주세요.

#### Claude 결과: 온보딩·인증 사전 QA

**검토 범위**: `PROJECT_PLAN.md`, `ARCHITECTURE.md`, `LEGAL_GUARDRAILS.md`, `AGENTS.md`, `contracts/openapi.yaml`, `backend/supabase/README.md`, 현재 Flutter 코드(`apps/patient_app/lib/` 전체) 읽기 전용 검토. **코드 미수정, Supabase 프로젝트 변경·SQL 실행 없음.**

**전제 확인**: 현재 코드에는 인증 관련 파일이 전혀 없습니다(`AuthProvider`, Supabase 클라이언트 초기화, `profiles` 관련 코드 없음). `backend/supabase/`에도 마이그레이션이 아직 없고 원격 프로젝트와 연결되지 않았습니다. 즉 이 QA는 순수하게 **구현 전 설계 검토**이며, 코드 결함이 아니라 문서·계약 사이의 공백과 리스크를 짚는 것이 목적입니다. `PROJECT_PLAN.md` MVP 범위에 "회원가입·로그인"이 포함되어 있지만, 로그인을 **앱 진입 시점에 강제할지, 문의 전송 시점에만 요구할지**는 어느 문서에도 명시돼 있지 않습니다 — 아래 표는 후자(게스트 탐색 허용, 문의 전송 시 로그인 요구)를 전제로 작성했고, 이 전제 자체를 `결정 대기`에 추가할 것을 제안합니다(아래 심각도 Medium 항목 참고).

---

**1. 앱 시작 상태별 표**

| 상태 | 최초 화면 | 허용 동작 | 실패·복구 경로 |
|---|---|---|---|
| 첫 설치·비회원 | Splash → Home(게스트) | 검색·처방전 인식·OCR 확인까지 게스트로 가능. "문의 보내기" 시점에 로그인/회원가입 유도 | 로그인 취소 시 직전 화면(OCR 확인·검색 결과)으로 복귀, 입력값 유지 |
| 로그아웃한 재방문 사용자 | Splash → Home(게스트) | 상동. 문의 내역 탭 접근 시 로그인 유도 | 로그인 후 본인 계정 문의 내역만 표시 |
| 유효한 로그인 세션 | Splash → Home(로그인 상태, 저장된 세션으로 자동 인증) | 문의 내역·재확인 등 개인화 기능 전체 사용 | 세션 갱신 실패 시 조용히 실패시키지 않고 토스트로 알린 뒤 게스트로 폴백 |
| 만료·철회된 세션 | Splash → 세션 검증 실패 감지 → Home(게스트) + "다시 로그인해 주세요" 안내 | 게스트 동작만 가능, 개인화 기능 접근 시 재로그인 요구 | 재로그인 성공 시 하려던 동작(예: 문의 전송) 입력값 보존한 채 이어서 진행 |
| 오프라인 시작 | Splash → Home(오프라인 배지) | 로컬 캐시(이전 검색 결과 등)만 열람. 문의 전송·로그인·신규 검색은 네트워크 필요 안내 후 차단 | 네트워크 복구 시 자동 재시도 또는 수동 새로고침 |
| 필수 약관·개인정보처리방침 버전 변경 | Splash → 동의 갱신 화면(차단형) → Home | 재동의 전까지 문의 전송 등 핵심 기능 차단, 열람은 허용 | 동의 거부 시 사용 제한 안내 + 로그아웃 옵션 제공(강제 종료 안 함) |

**2. Splash → 온보딩/로그인 전환, 권한·네트워크·세션 복구가 Splash와 겹치지 않는 검토 기준**

Splash QA에서 이미 확인한 원칙("Splash 생명주기 안에 네트워크 요청 없음", 화면 겹침 없음)을 온보딩에도 그대로 연장 제안합니다.

- Splash의 `AnimationController.duration`은 인증/네트워크 상태와 무관하게 고정값 유지 — 세션 확인을 기다리느라 Splash가 길어지면 안 됨.
- Supabase 세션의 로컬 복원(디스크에 저장된 토큰 읽기)은 보통 네트워크가 필요 없는 로컬 I/O이므로 Splash 동안 시작해도 되지만, 실제 토큰 유효성 검증(리프레시 네트워크 호출)은 Splash 종료 **후** 비동기로 진행하고 Home은 "확인 중" 빈 화면이 아니라 마지막으로 알려진 상태(게스트 또는 캐시된 로그인 상태)로 즉시 렌더링.
- 카메라(OCR)·위치 권한은 Splash나 Home 마운트 시점이 아니라 **각 기능 진입 시점**(예: "처방전 촬영하기" 탭 직후)에만 요청 — `AGENTS.md` 5절, `LEGAL_GUARDRAILS.md` 2절과 일치.
- Splash → 온보딩/로그인 화면 전환도 기존 Splash QA의 원칙(배경색 급변 없음, 로고 재노출 없음, 두 화면 동시 마운트 없음)을 동일 적용.
- 세션 복구 실패는 침묵 실패 금지 — 사용자가 "왜 내 문의 내역이 안 보이지"라고 오해하지 않도록 반드시 눈에 보이는 상태(배너 등)로 전달.

**3. 약관 동의·권한 요청 문구/순서**

- 약관은 **필수**(서비스 이용약관, 개인정보 처리방침 — `LEGAL_GUARDRAILS.md`가 요구하는 보관기간·삭제정책 문구 포함)와 **선택**(마케팅/알림 수신)을 분리된 체크박스로 제공 — 묶음 동의 금지.
- 위치기반서비스 관련 별도 고지 의무가 있는지는 법률 검토 영역이라 이 QA 범위 밖입니다 — `LEGAL_GUARDRAILS.md` 1절에 이미 "정확한 조문은 법령정보센터로 재확인"이라고 명시돼 있어 별도 확인 필요 항목으로만 남깁니다.
- 카메라 권한: "처방전 촬영하기" 클릭 직후 OS 권한 다이얼로그 전에 앱 자체 설명("촬영한 이미지는 기기에서만 분석되고 서버로 전송되지 않습니다")을 먼저 보여준 뒤 요청.
- 위치 권한: "주변 약국 찾기" 진입 시점에 "문의 반경 계산에만 사용되고 정확한 좌표는 약국에 전달되지 않습니다" 설명 후 요청 — `ARCHITECTURE.md` 5절과 일치.

**4. 최소 수집 필드 제안 (`profiles`)**

- 포함 제안: `id`(=`auth.users.id` 참조), `display_name`(실명 강제 안 함), `marketing_opt_in`(boolean, 선택 동의), `created_at`, `deleted_at`(소프트 삭제).
- **[Medium] 결정 필요**: "전화 재확인"(`PROJECT_PLAN.md` 4단계 사용자 흐름 7번)에 필요한 `phone_number`를 프로필에 저장할지, 문의 시점에만 일회성으로 받고 저장하지 않을지가 문서에 없습니다. 저장하면 최소수집 원칙과 긴장되고, 저장 안 하면 매 문의마다 재입력해야 합니다 — `결정 대기` 표에 DEC-004로 추가하는 것을 제안합니다.
- 절대 저장 금지: 비밀번호(해시 포함, `auth.users`가 전담), 처방전 이미지·OCR 원문 전체, 정확한 GPS 좌표, 생년월일 등 건강 식별로 이어질 수 있는 정보.
- 비밀번호는 Supabase Auth가 `auth.users` 내부에서만 관리하고 애플리케이션 코드가 접근할 수 없는 게 표준 구조라 기본적으로 안전합니다. 다만 실제 회원가입 폼 구현 시 `profiles` insert 요청에 비밀번호 값이 실려 가지 않는지는 코드 작성 시점에 재확인이 필요합니다(자동 테스트 가능 — 아래 6번 참고).

**5. Supabase 보안 경계 점검표**

- [ ] 공개 클라이언트(Flutter 앱, React PWA)는 publishable key만 사용, `service-role`은 Edge Function 서버 코드에만 존재.
- [ ] 노출 테이블(`profiles`, `inquiries`, `inquiry_items`, `pharmacy_responses`, `pharmacy_members` 등) 전부 RLS 활성화 + 소유권 조건.
- [ ] 권한 판단에 사용자가 직접 수정 가능한 `user_metadata` 대신 `app_metadata` 또는 서버 관리 테이블(`pharmacy_members`) 기반 role 확인.
- [ ] `TO authenticated`만으로 끝내지 않고 `auth.uid() = user_id` 같은 행 소유권 조건 명시 (예: `inquiries` SELECT는 본인 또는 소속 약국만).
- [ ] UPDATE 정책엔 `USING`과 `WITH CHECK` 둘 다 지정 (예: 약국 측 문의 상태 변경은 "자신에게 온 문의"만이라는 조건이 두 곳 모두에 있어야 함).
- [ ] 탈퇴 처리 순서 제안: (1) 진행 중인 미완료 문의 취소 처리 → (2) 세션·토큰 철회 → (3) 개인 식별 데이터 삭제/익명화. 순서가 바뀌면(데이터부터 삭제 후 세션이 살아있는 등) 삭제 중 오류 시 세션은 유효한데 데이터는 일부만 지워진 불일치 상태 위험.
- [ ] `pharmacy_responses` 등 약국이 읽는 API 응답에 사용자 이름·전화번호·정확한 위치·처방전 원본이 필드 단위로도 포함되지 않는지 — `ARCHITECTURE.md` 5절 원칙이 실제 스키마·API 응답 설계 단계에서 지켜지는지는 스키마 작성 시점에 재확인 필요.

**6. 위젯/통합 테스트 시나리오 제안 (정상 + 로딩·빈 상태·오류·재시도·오프라인)**

- 로그인 폼: 빈 입력 제출 시 검증 메시지, 잘못된 자격증명 오류 메시지, 네트워크 오류 시 재시도 버튼 노출.
- 세션 복구: 유효 세션(즉시 개인화 Home) / 만료 세션(게스트 폴백 + 안내) / 오프라인(캐시 기반 렌더링) 세 경로 각각 위젯 테스트.
- 약관 동의: 필수 미동의 시 진행 버튼 비활성화, 선택 동의는 필수와 독립적으로 토글 가능함을 검증.
- 권한 거부: 카메라·위치 권한을 거부해도 크래시 없이 대체 경로(직접 검색·반경 수동 입력)로 진행되는지.
- 탈퇴: 확인 다이얼로그 → 미완료 문의 있을 시 경고 → 완료 후 게스트 상태로 복귀.
- 자동 테스트 가능 여부: 위 6개 항목 전부 Flutter 위젯 테스트로 자동화 가능(네트워크·Supabase는 mock/fake repository로 대체). 실제 Supabase RLS 점검표(5번)는 위젯 테스트 범위 밖이라 `supabase test`(pgTAP) 또는 수동 SQL 점검이 필요합니다.

---

**요약**: Blocker/High 없음. Medium 1건(로그인 시점 전제, DEC-004 전화번호 저장 여부)만 팀 결정이 필요하고, 나머지는 구현 시 참고할 설계 제안·점검표입니다. 코드가 아직 없어 재현 조건이 있는 "버그"는 없고, 전부 구현 전 반영하면 좋은 권장사항입니다.

### Gemini — UX·조사

- 환자와 약사 각각의 3분 내 수행 가능성을 기준으로 화면 문구와 단계 수를 검토해 주세요.
- 공공데이터는 실제 필드와 이용조건을 원문 링크와 함께 조사해 주세요.

#### 다음 요청 (2026-09-18): DEC-003 공식 공공데이터 원천 확정 조사

코드는 수정하지 말고 **공식 기관 원문만 사용해** 실제 첫 적재에 필요한 근거를 조사해 주세요. 블로그·카페·홍보 기사만으로 결론 내리지 않습니다.

조사 후보:

- 식품의약품안전처·의약품안전나라의 품목허가/제품 기준정보
- 건강보험심사평가원의 약제급여목록·주성분코드 자료
- 공공데이터포털의 전국 약국 기본·운영 정보

각 원천마다 아래를 표로 정리합니다.

1. 공식 데이터셋·API의 정확한 명칭과 원문 URL, 확인 날짜
2. 제공 기관, 파일/API 형식, 인증키 필요 여부, 신청·승인 여부, 호출 제한
3. 갱신 주기와 최신 기준월, 전체 예상 건수
4. 상업적·비상업적 이용, 출처 표시, 재배포·가공, 캐시·DB 적재 관련 이용조건
5. 실제 제공 필드명과 샘플 값. 특히 품목기준코드·표준코드·보험코드·주성분코드를 서로 구분
6. Yakri 내부 필드 `product_code`, `display_name`, `ingredient_code`, `ingredient_name`, `dosage_form`, `strength`, `manufacturer`, `category`, `data_source_version`, `discontinued_at` 매핑표
7. 식약처와 심평원 자료를 연결할 수 있는 공식 공통 키가 있는지와, 없을 때 추정 매칭을 피하는 안전한 대안

마지막에 DEC-003 선택안을 `MVP 필수 / 2차 도입 / 제외`로 나누고, 실제 첫 배치에 사용할 **추천 원천 1~2개와 선택 이유**를 제시해 주세요. 확인하지 못한 값은 추정하지 말고 `미확인`으로 표시합니다. 대용량 파일을 다운로드하거나 저장소에 커밋하지 마세요.

결과는 이 요청 바로 아래에 `#### Gemini 결과 (2026-09-18): DEC-003 공식 공공데이터 조사` 제목으로 기록하세요. 모든 핵심 주장 옆에 원문 링크를 붙이고, 완료 후 `결정 대기`의 DEC-003 행에는 조사 결과 링크만 덧붙이되 결정을 임의로 확정하지 마세요.

**작업 제한**: 앱·웹·Supabase·마이그레이션·ETL 코드를 수정하지 말고 새 문서를 만들지 마세요. 이 파일의 지정 결과 절만 작성하며, 시작 직전 최신 파일을 다시 읽어 다른 작업자의 변경을 보존하세요.

#### Gemini 결과 (2026-09-18): DEC-003 공식 공공데이터 조사

_Gemini 작성 대기_

#### 현재 요청: 환자 앱 1차 흐름 UX·카피 리뷰

이번 작업은 빠른 비교·요약 능력을 활용한 읽기 전용 UX 리뷰입니다. 코드나 디자인 파일을 수정하지 말고 아래 Flutter 화면과 책임 문서를 근거로 사용해 주세요.

- 화면: `home_screen.dart`, `medicine_search_screen.dart`, `prescription_review_screen.dart`, `inquiry_screen.dart`
- 기준: `docs/PROJECT_PLAN.md`, `docs/LEGAL_GUARDRAILS.md`, `design/tokens/tokens.json`

검토할 사용자 흐름은 두 가지입니다.

1. 홈 → 처방전 촬영 선택 → OCR 결과 확인·수정 → 주변 약국 문의 → 응답 확인
2. 홈 → 약품명 직접 검색 → 검색 결과 선택 → 주변 약국 문의 → 응답 확인

다음 결과물을 작성해 주세요.

1. 각 흐름을 화면·사용자 행동·예상 소요 시간·막힐 가능성으로 나누고, 처음 사용하는 사람이 3분 안에 문의 전송까지 가능한지 판단합니다.
2. 불필요한 단계, 중복 입력, 의미가 모호한 버튼, 너무 긴 설명을 찾아 `현재 문구 → 추천 문구 → 변경 이유` 표로 정리합니다.
3. `대체 가능`, `재고 있음`, `추천 약국`처럼 법적·의료적 오해를 만들 수 있는 표현이 있는지 확인하고, `약사 상담 가능`, `조제 가능 여부 확인 필요`, `약국 직접 응답` 원칙에 맞는 대안을 제안합니다.
4. 로딩·검색 결과 없음·OCR 인식 실패·위치 권한 거부·네트워크 오류·문의 응답 없음·응답 만료 상태마다 제목, 한 줄 설명, 기본 버튼, 보조 버튼 문구를 제안합니다.
5. 큰 글자, 색각 다양성, 스크린리더, 한 손 조작 관점에서 우선순위가 높은 접근성 문제를 최대 5개로 제한해 정리합니다.
6. 수정 제안은 `즉시 반영`, `사용자 테스트 후`, `MVP 이후`로 분류하고, 가장 효과가 큰 상위 5개를 별도로 요약합니다.

결과는 이 문서의 이 요청 바로 아래에 `#### Gemini 결과: 환자 앱 1차 흐름 UX·카피 리뷰` 제목으로 기록해 주세요. 각 지적에는 대상 화면, 심각도, 관찰 근거, 권장안, 검증 방법을 포함합니다. Flutter·웹·Supabase 코드 수정, 새 문서 생성, 제품 범위 추가는 하지 않습니다. 완료 후 위 `진행 중` 행을 제거하고 `최근 완료` 맨 위에 검토 범위와 미확인 사항을 기록해 주세요.

#### Gemini 결과: 환자 앱 1차 흐름 UX·카피 리뷰

**검토 범위**: `apps/patient_app/lib/ui/features/` 내 4개 화면 (`home_screen.dart`, `medicine_search_screen.dart`, `prescription_review_screen.dart`, `inquiry_screen.dart`), `domain/models/pharmacy_response.dart`, `ui/core/theme/` 및 `docs/PROJECT_PLAN.md`, `docs/LEGAL_GUARDRAILS.md`, `design/tokens/tokens.json`.
**검토 방식**: 읽기 전용 정적 UX 구조 분석, 사용자 인지 부하 및 화면 전환 경로 분석, 의료·법적 가드레일 대조, WCAG 2.1 접근성 가이드라인 점검 (코드 미수정, Supabase 미변경).

---

### 1. 사용자 흐름 분석 및 3분 내 완료 가능성 판단

#### 흐름 1: 처방전 촬영 경로
`홈(HomeScreen)` → `처방전 촬영 선택` → `인식 결과 확인·수정(PrescriptionReviewScreen)` → `[현재 불필요한 경유] 약품명 확인(MedicineSearchScreen)` → `약국 문의 대기 및 결과(InquiryScreen)`

| 단계 | 화면/컴포넌트 | 사용자 행동 | 예상 소요 시간 | 막힐 가능성 (UX 병목) |
|---|---|---|---|---|
| 1 | `HomeScreen` | '처방전 촬영하기' 버튼 탭 | 3~5초 | 낮음. FilledButton 강조로 시각적 위계 명확함. |
| 2 | 카메라/OCR (향후 연동) | 카메라 권한 허용, 처방전 구도 맞춤, 촬영 | 15~25초 | 중간~높음. 흔들림, 조명 반사, 카메라 권한 거부 시 이탈 위험. |
| 3 | `PrescriptionReviewScreen` | 인식된 약품 목록 확인 및 오인식 수정 확인 | 10~25초 | **높음 (구조적 병목)**. 하단 버튼('이 내용으로 계속하기')을 누르면 문의 화면이 아닌 `MedicineSearchScreen`으로 이동해 사용자가 "왜 다시 검색 화면이 나오지?" 하고 당황할 수 있음. 또한 약품 카드 내 편집 아이콘(`Icons.edit_outlined`)의 터치 타깃이 모호함. |
| 4 | `MedicineSearchScreen` (현재 경유) | 텍스트필드 재확인 후 '주변 약국에 문의하기' 탭 | 5~10초 | 중간. 앞 단계에서 이미 확인한 약품명이 입력창에 그대로 들어있어 중복 절차로 체감됨. |
| 5 | `InquiryScreen` | 로딩 인디케이터 확인 후 주변 약국 거리순 응답 검토 | 5~10초 (대기 2~5초) | 낮음. 10분 유효시간 및 거리순 목록이 명확히 제공됨. |

* **3분 내 완료 가능 여부**: **충분히 가능 (예상 소요 시간: 40초 ~ 1분 15초)**
* **개선 기회**: `PrescriptionReviewScreen`에서 '이 내용으로 계속하기'를 누르면 `MedicineSearchScreen`을 거치지 않고 **곧바로 `InquiryScreen`으로 직행**하도록 단계를 축소하면 소요 시간을 30초 내외로 단축하고 사용자 혼란을 원천 차단할 수 있습니다.

---

#### 흐름 2: 약품명 직접 검색 경로
`홈(HomeScreen)` → `약품명 직접 검색 선택` → `약품명 입력(MedicineSearchScreen)` → `약국 문의 대기 및 결과(InquiryScreen)`

| 단계 | 화면/컴포넌트 | 사용자 행동 | 예상 소요 시간 | 막힐 가능성 (UX 병목) |
|---|---|---|---|---|
| 1 | `HomeScreen` | '약품명 직접 검색' OutlinedButton 탭 | 3~5초 | 낮음. |
| 2 | `MedicineSearchScreen` | 키보드로 약품명 직접 타이핑 (예: "타이레놀정 500mg") | 10~20초 | 중간. 자동완성이나 연관 검색어 추천이 없어 오타 발생 시 부정확한 약품명으로 약국에 전송될 위험 존재. |
| 3 | `InquiryScreen` | 문의 진행 확인 및 응답 수신 대기 | 3~5초 | 낮음. |

* **3분 내 완료 가능 여부**: **매우 여유 있게 가능 (예상 소요 시간: 20초 ~ 30초)**
* **개선 기회**: 향후 공공데이터 연동 시 타이핑 도중 정규화된 약품명(표준코드 매핑)을 선택할 수 있는 자동완성 목록이 제공되어야 약국 측의 조제 확인 성공률이 극대화됩니다.

---

### 2. 불필요한 단계·중복 입력·버튼·설명 최적화

| 대상 화면 | 현재 문구 | 추천 문구 | 변경 이유 및 UX 근거 |
|---|---|---|---|
| `PrescriptionReviewScreen` (하단 버튼) | `이 내용으로 계속하기` | `이 약으로 주변 약국에 문의하기` | 누른 뒤 다음 행동이 무엇인지 불분명함. `MedicineSearchScreen`을 스킵하고 바로 문의로 직행함을 행동 유도형(Action-oriented)으로 명확히 표현. |
| `PrescriptionReviewScreen` (약품 카드 보조 문구) | `1회 1정 · 인식 결과 예시` | `1회 1정 · 처방 내용 확인` | '예시'라는 단어가 실제 서비스 경험을 저해함. 실제 처방전에서 추출된 용법 정보임을 인지하도록 개선. |
| `MedicineSearchScreen` (AppBar 타이틀) | `약품명 확인` | (직접 진입 시) `약품명 검색`<br>(수정 진입 시) `약품명 수정` | 홈에서 '약품명 직접 검색'을 눌러 들어왔을 때 '확인'이라는 타이틀은 부자연스러움. 진입 경로 파라미터에 따라 적절한 동사형 제목 제공 필요. |
| `MedicineSearchScreen` (상단 헤드라인) | `찾을 약의 이름을\n확인해 주세요` | `어떤 처방약을\n찾으시나요?` | 검색 진입 사용자에게 친근하고 능동적인 질문형 카피로 전환하여 검색 동기 부여. |
| `HomeScreen` (안전 안내 카드) | `앱의 정보는 방문 전 확인을 돕습니다. 최종 조제와 대체조제 판단은 현장 약사에게 있습니다.` | `방문 전 재고 확인을 돕는 서비스입니다. 동일성분 조제 상담 및 최종 조제 판단은 방문하신 약국의 약사님께 있습니다.` | `대체조제`라는 전문 용어가 단독 노출되면 앱이 임의로 대체한다고 오해할 수 있으므로, `동일성분 조제 상담`으로 완화하고 약사의 주체적 역할을 강조. |
| `InquiryScreen` (응답 상단 헤더) | `${responses.length}곳이 응답했어요` | `주변 약국 응답 현황 (${responses.length}곳)` | 총 몇 곳에 문의를 보냈는지에 대한 맥락(예: "주변 약국 5곳 중 3곳 응답")이 보강되면 응답 신뢰도가 대폭 향상됨. |

---

### 3. 의료·법적 표현 준수 검토 및 대안

`docs/LEGAL_GUARDRAILS.md` 및 `AGENTS.md`의 법적·의료 안전 원칙(`약사 상담 가능`, `조제 가능 여부 확인 필요`, `약국 직접 응답`)을 철저히 대조했습니다.

1. **상태 라벨 검토 (`PharmacyResponseStatus`)**:
   - `originalAvailable`: 현재 `'원처방약 있음'` → **`'원처방약 보유 확인'`** 또는 **`'원처방약 보유 (약국 응답)'`** 추천. (시스템의 자동 재고 판정이 아니라 약국이 직접 확인해 응답한 결과임을 강조)
   - `consultationAvailable`: 현재 `'동일성분 후보 상담 가능'` → **매우 우수 (현행 유지 권장)**. `대체 가능`이라는 단정적 표현을 피하고 약사 상담 여부로 정확히 한정함.
   - `checkNeeded`: 현재 `'방문 전 추가 확인 필요'` → **우수 (현행 유지 권장)**.
2. **금지된 표현 점검**:
   - `대체 가능`, `추천 약국`, `최저가`, `빠른 조제 보장` 등의 불법·과장 소지가 있는 표현은 코드 및 UI 전반에 전혀 존재하지 않음을 확인했습니다.
3. **응답 유효시간 및 거리순 원칙**:
   - `inquiry_screen.dart` 하단에 `"응답은 10분간 유효하며 최종 조제 가능 여부는 현장 약사가 판단합니다."`가 명시되어 있어 가드레일에 완전히 부합합니다.
   - 각 카드에 `respondedMinutesAgo`('2분 전 응답')가 노출되어 실시간성이 투명하게 전달됩니다.

---

### 4. 7대 시스템 상태별 카피 가이드 (Empty / Error / Loading UX)

| 시스템 상태 | 제목 (Title) | 한 줄 설명 (Description) | 기본 버튼 (Primary Action) | 보조 버튼 (Secondary Action) |
|---|---|---|---|---|
| **1. 문의 전송/대기 (Loading)** | 주변 약국에 문의를 보내고 있어요 | 약국에서 실시간으로 조제 가능 여부를 확인하고 있습니다. | 문의 취소 | (없음) |
| **2. 약품 검색 결과 없음 (No Results)** | 일치하는 약품을 찾지 못했어요 | 처방전에 적힌 제품명이나 성분명을 정확히 다시 입력해 주세요. | 다시 검색하기 | 처방전 촬영으로 찾기 |
| **3. OCR 인식 실패 (OCR Failure)** | 처방전 글자를 판독하지 못했어요 | 밝은 곳에서 처방전 전체가 평평하고 선명하게 나오도록 다시 찍어주세요. | 다시 촬영하기 | 약품명 직접 입력하기 |
| **4. 위치 권한 거부 (Location Denied)** | 내 주변 약국을 찾으려면 위치 권한이 필요해요 | 위치 정보는 주변 약국과의 거리 계산에만 사용되며 외부로 전송되지 않습니다. | 설정에서 위치 허용하기 | 동·읍·면 이름으로 찾기 |
| **5. 네트워크 통신 오류 (Network Error)** | 인터넷 연결이 불안정해요 | 네트워크 상태를 확인하신 후 다시 시도해 주세요. | 다시 시도 | 홈으로 돌아가기 |
| **6. 문의 응답 없음 (No Responses)** | 아직 응답한 약국이 없어요 | 약국이 조제 중이거나 혼잡할 수 있습니다. 문의 반경을 넓혀보시겠어요? | 문의 반경 넓혀 재문의 | 전화로 직접 문의하기 |
| **7. 응답 시간 만료 (Response Expired)** | 약국 응답이 만료되었어요 (10분 경과) | 약국 재고 및 조제 상황이 변동될 수 있으니 최신 상태를 다시 확인해 주세요. | 최신 상태로 다시 문의하기 | 약국에 바로 전화하기 |

---

### 5. 우선순위 높은 접근성(A11y) 문제 TOP 5

1. **[High] 고정 폰트 및 높이로 인한 텍스트 오버플로우 (Text Scaling)**
   - **관찰**: `HomeScreen`, `MedicineSearchScreen`의 타이틀이 `fontSize: 30`, `28`로 고정되어 있고, 버튼 높이가 `Size.fromHeight(56)`으로 고정됨. 시스템 텍스트 배율(1.5x, 2.0x) 설정 시 줄바꿈 폭증 또는 버튼 내부 텍스트 잘림 발생 위험.
   - **권장**: 고정 높이 대신 `minHeight` 및 내부 패딩 기반으로 확장 가능하게 구성하고, 대형 타이틀에 `maxLines`와 적절한 `softWrap` 적용.
2. **[High] 색상 및 배지 구분이 없는 단일 텍스트 상태 표시 (Color Independence)**
   - **관찰**: `InquiryScreen`의 약국 응답 상태(`statusLabel`)가 모두 동일한 `YakriColors.inkNavy` 텍스트로만 표시됨. '원처방약 있음'(긍정)과 '추가 확인 필요'(주의)가 시각적으로 즉각 분별되지 않음.
   - **권장**: 배경색과 아이콘이 결합된 상태 칩(Status Chip/Badge)을 도입 (예: 초록 계열 체크 아이콘 + '원처방약 보유', 주황 계열 안내 아이콘 + '상담 가능'). 색약 사용자를 위해 아이콘과 텍스트 라벨을 반드시 병기.
3. **[Medium] 스크린리더(TalkBack/VoiceOver) 시맨틱 정보 누락**
   - **관찰**: `InquiryScreen` 순위 아바타(`CircleAvatar(child: Text('$index'))`)가 단순히 숫자만 읽히며, `PrescriptionReviewScreen`의 `Icons.edit_outlined`에 `tooltip`이나 `Semantics` 라벨이 없음.
   - **권장**: 순위 아바타에 `Semantics(label: '거리 순위 $index위')`, 수정 아이콘에 `tooltip: '약품명 수정'` 부여.
4. **[Medium] 한 손 조작 영역(Thumb Zone) 및 키보드 밀림 대응**
   - **관찰**: `MedicineSearchScreen`에서 핵심 액션 버튼('주변 약국에 문의하기')이 스크롤 뷰 중간에 위치함. 키보드가 올라오거나 한 손으로 조작할 때 엄지손가락이 닿기 어려운 상단에 위치하거나 키보드에 가려질 수 있음.
   - **권장**: 하단 고정 바(`bottomNavigationBar` 또는 SafeArea에 붙은 고정 버튼) 형태로 배치하여 입력 후 엄지손가락이 자연스럽게 닿도록 배치.
5. **[Medium] 처방전 항목 내 터치 타깃 분리 (Min 48×48dp)**
   - **관찰**: `PrescriptionReviewScreen`에서 카드 전체가 단일 탭으로 되어 있어, 향후 여러 약품이 인식되었을 때 특정 약품만 삭제하거나 특정 약품명만 수정하는 정밀 조작이 어려움.
   - **권장**: 각 약품 행마다 명확한 48×48dp 이상의 독립된 [수정], [삭제] 터치 타깃 제공.

---

### 6. 수정 제안 분류 및 핵심 상위 5대 제안 요약

#### 분류 체계
* **즉시 반영 (Sprint 1~2 프로토타입 단계)**:
  1. `PrescriptionReviewScreen` → `MedicineSearchScreen` 중복 경로 제거 (확인 후 곧바로 `InquiryScreen` 호출)
  2. 의료·법적 가드레일 표현 순화 (홈 화면 안전 카드, 응답 상태 '약국 직접 응답' 명시)
  3. 스크린리더 접근성 시맨틱 라벨 추가 (순위, 편집 아이콘)
* **사용자 테스트 후 (Sprint 3 검색·정규화 단계)**:
  4. 약품명 직접 검색 시 공공데이터 기반 자동완성 목록 제공 및 정규화 확인 단계 보완
  5. 키보드 대응 하단 고정 액션 버튼(Bottom Sticky) 레이아웃 적용
* **MVP 이후 (Sprint 4 이후)**:
  6. 다중 처방 의약품(복합 처방전) 일괄 문의 및 약국별 부분 조제 상담 비교 기능

#### 가장 효과가 큰 상위 5대 핵심 제안 요약
1. **[단계 단축] 처방전 확인에서 문의 화면으로 직통 연결**: 처방전 확인 완료 후 중복 검색 화면을 거치지 않게 하여 사용자 조작 시간을 최소 15초 이상 단축.
2. **[안전성 강화] 약국 응답 출처 명확화**: '원처방약 있음'을 '원처방약 보유 확인 (약국 직접 응답)'으로 보강하여 자동 재고 판정 오해 원천 차단.
3. **[시각적 가독성] 약국 응답 상태 배지(Badge)화**: 단순 텍스트 대신 '아이콘 + 배경 칩 + 텍스트' 복합 컴포넌트를 적용해 한눈에 조제 가능 여부 파악 지원.
4. **[접근성] 스크린리더 및 텍스트 스케일링 방어**: 고정 56dp 버튼 오버플로우 방지 및 순위/버튼 시맨틱 라벨 완비.
5. **[예외 처리] 7대 시스템 상태 카피 표준화**: 네트워크 오류, 위치 거부, 응답 만료 등 실패 시나리오에서 즉시 대안 행동(재시도, 전화 문의)을 제공하도록 안내 일원화.

#### Claude 검증: Gemini UX·카피 리뷰 팩트체크

Codex가 온보딩·인증 구현에 집중 중이라 제가 대신 Gemini 결과를 코드와 대조 검증했습니다(읽기 전용, 코드 미수정).

- 인용된 코드·문구 전부 실제 파일과 정확히 일치함을 확인(`prescription_review_screen.dart`, `medicine_search_screen.dart`, `inquiry_screen.dart`, `pharmacy_response.dart` 대조). 과장·허위 없음.
- 가장 효과 큰 제안(1번, PrescriptionReview→MedicineSearch 경유 제거)은 코드로도 확인됨: `prescription_review_screen.dart:50-57`에서 확인 버튼이 `InquiryScreen`이 아니라 `MedicineSearchScreen`으로 이동합니다. UX상으로도, 코드 구조상으로도 가장 간단하고 효과 큰 수정입니다.
- Codex의 현재 작업 범위(`ui/features/auth`, `ui/features/onboarding`)는 `ui/features/search`를 건드리지 않아 이 제안과 경로 충돌 없음 — 온보딩 구현과 별개로 반영 가능합니다.

#### Claude 결과: 1차 흐름 로직 감사 (자동 재고판정·가격비교·자동추천 우회 여부)

Codex·Gemini가 auth·검색 화면을 각각 작업 중이라, 제 표준 역할("자동 재고 판정, 가격 비교, 자동 약국 추천이 우회적으로 들어오지 않는지 확인")을 겹치지 않는 영역에서 수행했습니다. 대상: `data/repositories/mock_pharmacy_repository.dart`, `pharmacy_repository.dart`, `ui/features/search/view_models/medicine_search_view_model.dart`, `domain/models/pharmacy_response.dart`. 읽기 전용, 코드 미수정.

**가격 비교·자동 재고판정·자동 추천 — 위반 없음.** `PharmacyResponse` 모델에 가격 필드 자체가 없고, `status`는 렌더링 순서에 관여하지 않으며, `MockPharmacyRepository`는 "약국이 이미 응답한 결과"를 흉내낼 뿐 자동 판정 로직이 없습니다.

**[Medium] 거리순 정렬이 코드로 강제되지 않고 mock 데이터 순서에 우연히 의존**

- 재현 조건: `mock_pharmacy_repository.dart`의 반환 배열 순서를 바꾸거나, 이 Repository를 실제 Supabase 구현으로 교체할 때
- 예상 결과: 응답이 항상 거리 오름차순으로 표시됨
- 실제 결과(코드 분석): `MedicineSearchViewModel.search()`(`medicine_search_view_model.dart:21`)는 `repository.requestAvailability()`가 반환한 리스트를 정렬 없이 그대로 `responses`에 담고, `InquiryScreen`의 `_Results`도 그 순서 그대로 렌더링합니다. 현재 mock 데이터가 420m→760m→1100m로 이미 정렬된 채 하드코딩(`mock_pharmacy_repository.dart:12-31`)돼 있어 우연히 거리순처럼 보일 뿐, 정렬을 강제하는 코드는 어디에도 없습니다. `LEGAL_GUARDRAILS.md` 3절은 "객관적인 거리순 표시"를 자동배정·유료우선노출을 피하는 핵심 안전장치로 명시합니다 — 이 mock이 실제 데이터 소스로 교체되는 순간 이 보장이 조용히 깨질 수 있습니다.
- 관련 파일·줄: `ui/features/search/view_models/medicine_search_view_model.dart:21`, `data/repositories/mock_pharmacy_repository.dart:12-31`
- 권장 수정안: `PharmacyResponse`에 정렬 기준(거리 오름차순)을 ViewModel 또는 Repository 계층에서 명시적으로 `sort`하도록 추가 — Repository 구현이 어떤 순서로 응답을 주든 화면단에서 항상 거리순이 보장되도록.
- 테스트 갭: `test/widget_test.dart`의 `direct medicine search reaches distance-ordered responses` 테스트는 이름과 달리 실제 순서를 검증하지 않고(각 약국명이 화면에 존재하는지만 확인) 순서 회귀를 잡지 못합니다. 정렬 로직 추가 시 실제 렌더링 순서(예: `tester.getTopLeft` 비교 또는 리스트 인덱스 검증)를 확인하는 테스트로 보강 제안.
- 자동 테스트 가능 여부: 가능 (위젯 테스트로 순서 검증 추가 가능, Repository 유닛 테스트로 정렬 로직 자체도 검증 가능).

이 발견은 현재 작업 중인 두 분(Codex: auth/onboarding, Gemini: search 경로 단축)의 파일과 겹치지 않으므로 각자 작업 완료 후 별도로 반영하면 됩니다.

### 모든 작업자

- 실제 비밀키와 처방전 샘플 개인정보를 저장소에 넣지 마세요.
- 작업 완료를 주장할 때 실행한 검사와 확인하지 못한 부분을 분리해 기록하세요.

> 마지막 갱신: 2026-09-17 | 작성자: Codex·Claude·Gemini
