# 미커밋 변경 영역별 커밋과 검증 기록 (2026-10-10)

- 대상: 브랜치 `codex/feature/medicine-catalog`, 시작 HEAD `80d0019`(9/27). 추적 파일 수정 125개 + 신규 497개(제외 규칙 적용 후)
- 진행: Claude. Codex 검토 의견(공용 파일 동반 포함, 커밋별 독립 검증, worker 선별)을 반영했다.
- 원격: `git ls-remote` 기준 이 브랜치는 원격에 없다(`main`, 팀원 브랜치 2개만 존재). push는 사용자 승인 후 진행한다.
- 원격 DB는 연결·`db push`·이력 변경을 하지 않았다. DB 검증은 로컬 Supabase에서만 했다.

## 1. 계획 변경: 기능별 7묶음 → 영역별 9커밋

앱의 최상위 파일(`yakri_app.dart`)과 웹의 `App.tsx`가 거의 모든 기능 화면을 직접 가져온다. 그래서 커밋마다 따로 빌드되게 하려고 의존 파일을 앞으로 당기면 앱 코드 224개가 한 묶음으로 모여 기능별 분할이 성립하지 않았다. 사용자 결정에 따라, 서로 컴파일 의존이 없는 **영역 단위**로 나눴다. 앱·웹 커밋의 본문에 기능별 변경을 적었다.

| # | 커밋 | 파일 수 | 범위 |
| --- | --- | --- | --- |
| K1 | `58058fc` 빌드 의존성·다국어 리소스·공용 자산·제외 규칙 | 17 | `.gitignore`, pubspec/lock, Swift Package·Gradle, l10n, 앱·웹 공용 자산 |
| K2 | `ec8070d` DB: 계정 동기화·동의 철회 | 4 | 마이그레이션 2 + pgTAP 2 |
| K3 | `e6f46a5` DB: 시연 문의·담당자 응답 연결 | 5 | 마이그레이션 3 + 관리자 검증 SQL 2 |
| K4 | `1f4ec12` DB: 담당자 가입·사업자 확인·약사 심사·운영자 | 26 | 마이그레이션 18 + 관리자 검증 SQL 8 |
| K5 | `6fa7700` 서버 함수 | 19 | legal·place-search·symptom-search·verify-staff-business·delete-account, `config.toml`, `openapi.yaml` |
| K6 | `831eee3` 웹 포털 | 76 | `apps/pharmacy_portal/**`(`main.tsx`와 `workflow.css` 함께) |
| K7 | `8522055` 환자 앱 | 232 | `apps/patient_app/**`(네이티브 설정·테스트·도구 포함) |
| K8 | `f543162` 스크립트·디자인 | 169 | `scripts/medicine_photos/**`(선별), `design/**`, 스플래시 브리프 |
| K9 | 이 문서가 포함된 커밋 | 74 | `docs/**`, README, `AGENTS.md`, `source/**` |

## 2. 커밋별 독립 검증 결과

각 커밋을 `git worktree`로 **미커밋 파일이 없는 깨끗한 사본**에 체크아웃해 검증했다.

| 커밋 | 검증 | 결과 |
| --- | --- | --- |
| K1 | `flutter pub get`·`analyze`·`test` | PASS — analyze 0건, 테스트 85개 |
| K2 | 로컬 Supabase 전체 마이그레이션 적용(18개) + pgTAP | PASS — 5파일 105개 |
| K3 | 마이그레이션 적용(21개) + pgTAP | PASS — 5파일 105개 |
| K4 | 마이그레이션 적용(39개) + pgTAP | 적용 PASS / **pgTAP FAIL** (아래 3장) |
| K5 | `deno check`(함수 5개) + `deno test` | PASS — 28개 |
| K6 | `npm ci`·`typecheck`·`test`·`build` | PASS — 29파일 155개, 빌드 성공 |
| K7 | `flutter pub get`·`analyze`·`test` | PASS — analyze 0건, 테스트 261개 |
| K8 | Python unittest + 모션 프레임 플레이어 테스트 | PASS — 14개 + 모션 테스트 |
| K9 | 문서만 포함 | 해당 없음 |

미실행: `tests/*.sql` 관리자 검증 SQL 10개(로컬 프로필·좌표 픽스처가 필요), worker 폴더 조사 테스트(제외한 원본 자료가 필요), iOS·Android 기기 빌드, 원격 DB.

## 3. 발견한 기존 결함

- `backend/supabase/tests/database/inquiry_delivery_test.sql` 292행에서 `unverified_medicine` 오류가 나며 14/35개가 실패한다.
- 원인: `20261007115710_require_verified_inquiry_medicines`가 검증된 약품만 문의할 수 있게 바꿨는데, 기존 테스트는 검증되지 않은 약품으로 문의를 만든다.
- 분할 때문에 생긴 문제가 아니다. K4에는 작업 폴더의 마이그레이션·테스트가 모두 들어 있어 작업 폴더에서도 같은 결과가 나온다. **2026-10-10 후속 작업에서 검증 카탈로그 fixture를 추가했다. 로컬 pgTAP 5파일105개(문의35개) 통과. 이 후속 수정은 기존 K4 커밋 밖 작업 트리 변경이다.**

## 4. 제외·선별

| 대상 | 처리 |
| --- | --- |
| `package_audit/worker_*/` | 하위 폴더(이미지·다운로드 페이지·캐시·크롭·업체 문의 초안)와 json·csv·html·robots 사본은 제외했다. 상위의 `.py`·`.cjs`·`.mjs`·`.js`·`.swift`·`.md`만 포함했다 |
| `package_audit/` 상위 중간 산출물 | 대용량·재생성 가능한 json·csv 13개와 `reports/*.csv`를 제외했다. 스크립트 입력인 소량 자료(sources·manufacturers·visual_reviews 등)는 포함했다 |
| 스플래시 시안 | mp4·mov·frames·saved-v2·qa·concepts, 외부 참고 이미지(`references/`)를 제외했다 |
| 외부 기관 문서 | `source/*.docx`를 제외했다 |

## 5. 비밀정보·개인정보 검사

커밋 대상 622개 파일의 경로와 판정만 기록한다(값은 기록하지 않음).

| 검사 | 판정 |
| --- | --- |
| JWT·개인키·AWS·Google API·Supabase secret·service_role·Bearer·키 대입 패턴 | 검출 없음 |
| `sb_publishable_` 문자열(`emailVerificationRepository.ts`, `patientAccountRepository.ts`) | 키 접두어 검사 코드이며 실제 키가 아님 |
| 테스트 이메일(`*.test.tsx`, `staff_business_verification.sql`) | `example.invalid`·`yakri.invalid` 가상 주소 |
| 공공기관 주소(`search_test.ts`, `test_build_index.py`) | 식약처 공개 도메인 |
| **실제 개인 이메일**(`docs/archive/AI_HANDOFF_COMPLETED_2026-09-17_2026-10-02.md`, `docs/reports/PHARMACIST_MANUAL_REVIEW_2026-10-09.md`) | 커밋 전에 `<관리자 이메일(비공개)>`로 바꿨다 |
| 주민번호 형식(`prescription_text_sanitizer_test.dart`) | 마스킹 검증용 가짜 번호 |
| 전화번호 형식(`medicine_photos.json`, `visual_reviews.json`, `batch3_preflight.py`, `project.pbxproj`, `pubspec.lock`) | 품목 코드·URL·해시의 숫자열(오탐) |
