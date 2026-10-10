# 전체 구현 점검·자체 검증 (2026-10-05~06)

## 결론

현재 checkout의 기존 자동 테스트 **400개 통과**, Flutter 정적 분석·웹 타입 검사·웹 production 빌드·iOS Simulator debug 빌드·Android debug APK 빌드는 통과했다. 그러나 기존 테스트 밖의 **웹 재동의와 문의 화면 종료 후 비동기 처리 문제 2건을 추가 재현**했다. 테스트 통과를 오류 없음이나 공개 출시 승인으로 해석하지 않는다.

사용자 요청에 따라 확인 중심으로 진행했다. 앱·웹·서버 코드, 마이그레이션, 환경 키는 수정하지 않았다. 수정은 이 보고서와 `AI_HANDOFF.md`뿐이며 커밋·배포·설치·실제 약국 문의·계정 삭제는 수행하지 않았다.

## 1. 범위와 방법

- 저장소: `/Users/daoule/Desktop/YakRi`, `codex/feature/medicine-catalog`, HEAD `80d0019`. 기존 미커밋·신규 파일을 포함한 현재 작업 트리 기준이다.
- 앱·웹·서버·운영 스크립트·테스트·계약을 포함한 소스/설정 인벤토리 **355파일, 37,540줄**을 수집하고 구조·정적 검사 대상과 실행 경로를 분류했다. iOS/Android 네이티브 OCR, 권한·언어 리소스, Podfile·Gradle·CI 설정도 대조했다.
- 외부 제조사 수집 HTML/JS, 디자인 rollback 사본, 이미지·데이터는 실제 서비스 소스와 분리했다. 외부 페이지 원문을 앱 코드로 집계하지 않았다. 의존성·빌드 산출물·비밀 파일을 정밀 감사 대상으로 읽거나 공개하지 않았다.
- 주요 업무 경로는 직접 소스를 읽어 생성자 주입→Repository→RPC/플랫폼 채널까지 추적했다. 전체 인벤토리·문법/정적 검사와 주요 경로 집중 검토이며 모든 파일의 모든 줄에 대한 독립적인 보안 감사는 아니다.
- 코드 변경 여부는 작업 전후 비 Markdown 파일 SHA-256 비교로 확인했다. 생성된 무시 대상 빌드 산출물은 비교 대상에서 제외한다.

## 2. 현재 구현 구조

| 영역 | 구현 | 확인한 경계·제한 |
| --- | --- | --- |
| 앱 시작 | `main.dart`에서 Supabase/위치/저장/OCR Repository 조립, Splash→온보딩→인증→홈 | Supabase 초기화 전에 Splash가 그려지지 않는다. 초기화 지연/실패의 실제 기기 UX는 추가 확인 필요 |
| 계정·닉네임 | Supabase Auth, 소유자 `profiles.display_name` 조회·갱신 | 로그아웃 시 루트로 복귀. 앱 인증/화면 테스트와 실제 계정 운영 검증은 별개 |
| 약품명 검색 | 검색 ViewModel의 debounce·요청 순번 → `search_medicines` RPC | 이름 검색 실패/빈 결과 구분, 오래된 검색 결과 무시, 직접 이름 확인 흐름 유지 |
| 처방전 | 카메라 임시파일 → 플랫폼 채널 → iOS Apple Vision / Android ML Kit 한국어 → 개인정보 패턴 제외 → 사용자 수정·삭제·확인 | 원본 업로드 코드 없음. 필터는 정규식 기반으로 개인정보 완전 제거를 보장하지 않음. 성공/실패 모두 임시파일 삭제 시도 |
| 주변 약국 | 기기 위치 또는 서버 Kakao 장소 후보를 사용자가 선택 → 공개 directory → 지도 | browse 전용 흐름은 약품명·문의 대상 수·문의 생성 없이 조회. 공개 위치와 실제 문의 참여는 다른 조건 |
| 지도 | Kakao Native 초기화 성공 시 SDK 지도, 키 없음/오류 시 OSM | 캐시·반경 변경 세대 번호·핀 그룹화 구현. 두 빌드 통과가 실제 Kakao 지도 로드 증거는 아님 |
| 문의·응답 | 필수 동의 검사 → 서버 문의 생성/RLS → Realtime·재조회 → 응답 만료 표시 | 최신 동의 버전의 서버 확인과 비동기 dispose 처리는 아래 발견 사항 참조 |
| 복용약 | 계정별 SecureStorage, 별도 opt-in 동의가 있을 때 서버 동기화 | 서버 목록 교체 RPC 원자성, 동의 삭제 시 서버 목록 cascade 삭제, 이전 평문 목록은 명시적 이관 |
| 약품 사진 | 품목/보험코드 중복·모호성 검사, 공식 낱알 색인, 승인 포장 manifest | 낱알 색인 27,411품목, 포장 manifest 0품목. 모든 제품 사진 확보 완료가 아님 |
| 약관 | 서버 `legal/documents.ts` → 웹 JSON 내부 문서, 앱 생성 문서 | Flutter 동의 버전 상수와 SQL 철회 버전은 향후 문서 개정 시 함께 검증 필요 |
| 웹 | React 환자 검색·계정·문서, 약국 포털 lazy load, Repository에서 SDK 사용 | 로그인/필수 동의 후 환자 검색 표시, 계정 변경 시 검색 상태 초기화. 웹 lint/format 명령은 미설정 |
| 약국 포털 | 소속 조회·claim 신청·전달 문의·수동 응답 RPC | 실제 약국 계정 승인·면허/소속 확인·계정 간 E2E는 이번에 수행하지 않음 |
| 증상 검색 | 앱 Repository 미주입, 서버 `paused.ts` 진입점 | 사용 중단 상태 유지. 남아 있는 과거 엔진 테스트 통과는 재개 승인 아님 |

## 3. 실행한 검사

| 검사 | 결과 | 범위 |
| --- | --- | --- |
| `dart format --output=none --set-exit-if-changed lib test integration_test tool` | 163파일, 변경 필요 0 | 포맷 확인만, 소스 미변경 |
| `flutter analyze --no-pub` | No issues found | Dart 타입·린트 |
| `flutter test --no-pub --reporter expanded` | **174개 통과** | 기존 단위/위젯 검사, integration_test는 별도 |
| `npm run typecheck` | 통과 | TypeScript strict 검사 |
| `npm test` | **72개 통과 / 11파일** | jsdom 기반 UI/Repository·테마 검사 |
| `npm run build` | 통과 | production 번들 생성 |
| `deno test backend/supabase/functions/` | **18개 통과** | 함수 핸들러·파서, 외부 요청은 테스트 대체 구현 |
| `deno check` 네 함수 진입점 | 통과 | legal/place-search/symptom-search/delete-account |
| `python3 -m unittest discover -s scripts/medicine_catalog/tests -v` | **27개 통과** | 정규화·수입 로직, 실제 DB 쓰기 없음 |
| 사진 스크립트 폴더별 `unittest discover` | **106개 통과** | 기본6 + audit8 + Worker A44 + Worker B48 |
| `node --test design/motion/yakri-splash/frame-player.test.cjs` | **3개 통과** | 모션 리뷰 플레이어 |
| Python AST / JavaScript `node --check` | 문법 오류 없음 | 인벤토리 내 Python 전체, JS 실행 소스 5파일 |
| `flutter build ios --simulator --debug --no-pub` | 통과 | `apps/patient_app/build/ios/iphonesimulator/Runner.app`, 설치/실행 안 함 |
| `flutter build apk --debug --no-pub` | 통과 | `apps/patient_app/build/app/outputs/flutter-apk/app-debug.apk`, 배포 서명 검증 아님 |
| `git diff --check` | 통과 | 공백 오류 검사 |

Flutter 테스트·양쪽 빌드의 첫 실행은 sandbox의 로컬 소켓/CoreSimulator 접근 제한으로 실패했다. 승인된 제한 밖 실행에서 통과했다. Python catalog 최초 실행도 테스트 폴더를 cwd로 사용해 import에 실패했으며 저장소 루트에서 실행해 27개 통과했다. 이 초기 실패들을 제품 결함으로 집계하지 않았다.

빌드 경고는 남아 있다: iOS의 CocoaPods/Swift Package Manager 혼용 안내, Android SDK XML 도구 버전 안내. 이번 빌드의 실패 원인은 아니며 의존성/도구 갱신 시 확인한다.

## 4. 발견 사항 — 수정하지 않음

### F-01 · 우선 수정 · 웹에서 필수 동의 철회 후 재동의가 복구되지 않음 (재현)

- 위치: [patientAccountRepository.ts](../../apps/pharmacy_portal/src/features/patient/patientAccountRepository.ts)의 `acceptRequiredAgreements()`.
- 기존 동일 버전 행이 `withdrawn_at != null`이면 `upsert(... ignoreDuplicates: true)`가 해당 행을 그대로 둔다. 이어지는 `hasRequiredAgreements()`는 철회되지 않은 행만 검사하므로 계속 false다.
- 조건: 앱에서 필수 동의를 철회한 계정 → 웹 로그인 → 동일 버전에 다시 동의 → 검색 권한이 열리지 않음.
- 원본 Repository를 임시 파일에서 실행하고 Auth/법적 문서/DB fluent client만 대체해 검증했다. 결과: `accepted:false`, `remainingWithdrawn:2`. 실제 Supabase 계정을 변경한 검사는 아니다.
- Flutter Repository에는 재동의 후 `withdrawn_at:null` UPDATE가 있으나 웹에는 없다. 후속 작업은 서버 동의 이력 정책에 맞춰 재동의 복구와 read-back 검증을 함께 다룬다.

### F-02 · 우선 수정 · 문의 화면 종료 후 늦은 응답이 종료된 ViewModel을 갱신 (재현)

- 위치: [live_inquiry_view_model.dart](../../apps/patient_app/lib/ui/features/search/view_models/live_inquiry_view_model.dart)의 `_create()`, `refresh()`, `cancel()`, `dispose()`.
- Timer/Stream은 dispose에서 해제하지만 진행 중인 Future의 종료 여부를 확인하지 않는다. 문의 생성이 끝난 뒤 `refresh()` finally에서 `notifyListeners()`를 호출한다.
- 임시 Flutter 검사: createInquiry Future 대기 → model.dispose() → 정상 문의 결과 완료. **AssertionError 발생**을 확인했다. 오류가 발생하는 것을 기대한 임시 검사 1개가 통과한 것이며 정상 동작 검사 통과가 아니다.
- debug에서는 화면 종료 후 오류로 이어질 수 있다. release의 동일 UI 결과는 검증하지 않았다. Realtime Repository이면 dispose 뒤 새 구독이 생성되는 경로도 차단해야 한다.
- 이 문제는 과거 `_dependents.isEmpty` 스크린샷과 동일 원인이라고 단정하지 않는다.

### F-03 · 서버 계약 확인 필요 · 문의 RPC가 최신 필수 동의 버전을 검사하지 않음 (소스 확인)

- 위치: [20260923023112_deliver_only_to_staffed_pharmacies.sql](../../backend/supabase/migrations/20260923023112_deliver_only_to_staffed_pharmacies.sql)의 `create_pharmacy_inquiry()`.
- `document_type` 2종과 `withdrawn_at is null`은 검사하지만 `document_version`은 검사하지 않는다. 과거 버전의 활성 동의가 있으면 이 SQL 정의상 최신 버전 동의 없이 RPC 조건을 통과할 수 있다.
- 앱/웹의 최신 버전 화면 검사는 서버 계약의 대체가 아니다. 특히 최신 버전만 철회하고 과거 버전이 활성인 계정은 별도 케이스가 필요하다.
- 실제 원격 함수 정의·데이터 또는 SQL 테스트는 실행하지 않았으므로 운영 DB의 현재 취약점으로 확정하지 않는다. 후속 작업 시 원격 정의 대조 후 최신 버전 허용/차단 SQL 검사부터 한다.

### F-04 · 전환 경계 확인 필요 · 웹 메뉴를 빠르게 되돌리면 leaving 상태가 남는 경로 (소스 확인)

- 위치: [App.tsx](../../apps/pharmacy_portal/src/App.tsx)의 route effect.
- A 표시 중 B로 전환 → 170ms 전에 A로 되돌림 → cleanup이 타이머 취소 → `route === displayedRouteRef.current`에서 바로 return. 앞서 설정한 `leaving`이 `idle`로 복구되지 않는 경로다.
- CSS 퇴장 상태가 남을 수 있다. 이번에 실제 Chrome/Safari 클릭 재현은 하지 않았으므로 소스에서 확인한 경계 케이스로 기록한다.

### F-05 · 보호 조건 정리 필요 · 실제 화면 생성 코드에 Mock 약국 fallback이 남아 있음 (소스 확인)

- 위치: [home_screen.dart](../../apps/patient_app/lib/ui/features/home/views/home_screen.dart), [inquiry_setup_screen.dart](../../apps/patient_app/lib/ui/features/search/views/inquiry_setup_screen.dart).
- 홈에서 MockPharmacyRepository를 넘기며 문의 설정 기본 개수는 5/9/14다. 실제 InquiryRepository와 좌표가 모두 있으면 LiveInquiryScreen으로 가므로 정상 설정의 실제 문의가 자동으로 가짜 응답으로 바뀐다는 뜻은 아니다.
- 의존성 미주입 또는 다른 진입 구성에서 legacy InquiryScreen fallback을 사용할 수 있다. 일반 main의 서버 키 미설정 상태는 로그인/약품 검색도 차단하므로 바로 공개 노출된다고 단정하지 않는다.
- 후속 정리는 production 경로의 fail-closed 상태와 테스트용 의존성 분리를 검토한다.

### F-06 · 자동 검사 범위 부족 (확인)

- [quality.yml](../../.github/workflows/quality.yml)은 웹 typecheck/build만 실행하며 `npm test`, Deno/Python/SQL 테스트, 네이티브 빌드를 실행하지 않는다.
- 웹 package.json에는 lint/format 명령 자체가 없다. 이번 TypeScript 검사 통과를 lint/format 통과로 쓰지 않는다.
- 기존 Flutter 174개 및 웹 72개가 F-01/F-02를 잡지 못했다. 후속 수정 때 해당 사용자 상황을 회귀 검사에 추가한다.

### F-07 · 사진 색인 다운로드 비용 (측정)

- 웹 빌드의 `medicine_photos` JSON은 **6,652.29kB / gzip 869.43kB**다. `?url`과 선택 후 fetch·캐시로 초기 JS에 직접 포함하지 않으나 첫 사진 선택 시 전체 색인을 받는다.
- 화면 선택의 느린 네트워크 체감은 측정하지 않았다. 실제 성능 문제가 확인되면 코드별 조회 또는 분할 색인을 검토한다. 사진 미확보 품목을 숨기거나 임의 사진으로 대체하지 않는다.

## 5. 보안·데이터 경계 대조

- 마이그레이션의 public 테이블 16종에 RLS 활성 선언이 존재한다. legacy consent 이동과 노출 최소화, 프로필 컬럼 제한, 사용자 소유자 조건, 활성 약국 멤버 검사와 대상 수 제한을 대조했다. 이는 원격 적용/실행 결과가 아니다.
- 초기 마이그레이션의 `private.can_read_inquiry` EXECUTE 회수는 후속 `20260918070021`의 authenticated 재허용으로 보완된다. 과거 파일 하나만 보고 권한 오류라고 결론 내리지 않았다.
- 권한 판단은 소유자/멤버 테이블을 사용하며 client user_metadata를 역할 근거로 사용하는 경로는 발견하지 못했다. 클라이언트 실행 소스에서 secret/Kiln 키 리터럴 패턴도 발견하지 못했다. 패턴 검사는 모든 형태의 비밀 노출을 보장하지 않는다.
- OCR 필터는 민감 줄을 제외하고 사용자에게 약품 후보만 검토하게 한다. 사진 픽셀을 직접 마스킹하는 기능과는 다르다. 실제 처방전 개인정보 제외 정확도·최종 전달 필드·임시파일 삭제는 양쪽 기기 카메라 QA가 필요하다.
- 계정 삭제 함수는 사용자 확인→비밀번호 재확인→열린 문의 취소→세션 회수→사용자 삭제 순서다. 테스트는 dependency 대체이며 실제 계정 삭제를 실행하지 않았다.
- 공개 place-search에는 소스 수준 rate limiter가 없다. 공급자 키는 서버에 있지만 공개 쿼터·남용 방지와 개인정보 고지는 출시 전 검증 대상이다.
- RLS/EXECUTE 판단은 [PostgreSQL 공식 문서](https://www.postgresql.org/docs/current/ddl-rowsecurity.html) 및 [Supabase RLS 문서](https://supabase.com/docs/guides/database/postgres/row-level-security)와 대조했다. SQL 적용·권한 변경은 없었다.

## 6. 수행하지 않은 검증과 다음 순서

1. F-01 웹 재동의, F-02 문의 비동기 종료를 작은 변경과 회귀 검사로 수정.
2. 원격 함수 정의를 읽어 F-03의 동의 버전 계약을 대조하고 소유권/RLS SQL 검사 실행. 로컬 PostgreSQL/Docker 명령이 없어 이번 database SQL 테스트는 실행하지 않았다.
3. F-04 빠른 웹 왕복 전환을 Chrome/Safari에서 재현하고 수정 필요 여부 확인.
4. GreenVision/팀 기기·Android에서 Kakao 지도·핀/권한, 실제 카메라 OCR·삭제, 큰 글자·스크롤·제스처·다크모드 확인.
5. 승인된 실제 테스트 약국 계정으로 환자 문의→약국 응답→만료→철회→로그아웃/삭제 E2E. Mock 기반 integration_test를 실제 서버 검증으로 집계하지 않음.

브라우저 시각 QA, 실기기 설치/실행, 라이브 API 가용성/법적 승인, 스토어 서명은 이번 완료 범위에 포함하지 않는다. 현재 운영 및 출시 결정은 [RELEASE_CHECKLIST.md](../RELEASE_CHECKLIST.md)를 따른다.

## 7. 검증 산출물

로컬 로그는 `/private/tmp/yakri-{format,analyze,flutter-tests,web-typecheck,web-tests,web-build,deno-tests,deno-check,catalog-tests,python-tests,motion-tests,ios-build,android-build,lifecycle-probe,consent-probe}.log`에 있다. 임시 파일은 장기 보존을 보장하지 않으므로 결과·재현 조건은 이 문서에 기록했다.

인벤토리: `/private/tmp/yakri-reviewed-inventory.json`. 추가 재현: `/private/tmp/yakri_lifecycle_probe_test.dart`, `/private/tmp/yakri-consent-probe.ts`. 실제 계정·연락처·키를 넣지 않았다. 재동의 검사에서는 기존 Repository 메서드를 사용하고 외부 의존성만 대체했다.
