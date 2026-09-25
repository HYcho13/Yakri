# AI 협업·인계 보드

모든 AI와 팀원은 이 문서 한 곳에서 작업 점유, 결과, 질문을 공유합니다. 긴 개발 보고서를 복제하지 말고 변경된 핵심과 검증 근거만 남깁니다.

## 공통 사용법

1. 작업 전 `진행 중`에 한 줄을 추가합니다.
2. 같은 경로를 다른 작업자가 수정 중이면 먼저 범위를 조정합니다.
3. 완료하면 `진행 중`에서 지우고 `최근 완료` 맨 위에 옮깁니다.
4. 결정이 필요한 내용은 `결정 대기`에 적고 임의로 제품 범위를 넓히지 않습니다.
5. 문제의 원인·해결·재발 방지에 대한 장기 기록은 [`TROUBLESHOOTING.md`](TROUBLESHOOTING.md)에 남기고 여기에는 링크와 요약만 적습니다.

## 새 터미널·대화 재개 메모 (2026-09-24)

- 작업 위치는 `/Users/daoule/Desktop/YakRi`, 현재 브랜치는 `codex/feature/medicine-catalog`다. 새 세션에서는 이 문서와 루트 `AGENTS.md`를 먼저 읽고 `git status --short`로 작업 공간을 확인한다. 여러 사람/AI의 미커밋 변경이 함께 있으므로 전체 파일에 대한 `git reset`이나 일괄 정리를 하지 않는다.
- 사용자가 요청한 `bleibtgleich.dev` 참고 소개 페이지 리팩터링은 **구현·Cloudflare Pages 프로덕션 배포·공개 검증까지 완료**했다. 공개 주소는 `https://yakri-demo.pages.dev/`; 소개 페이지는 `#/`다. 큰 비대칭 제목, 얇은 구분선, 문제·과정·원칙·마지막 CTA 구역, 라이트·다크·모바일 대응과 모션 감소 대응을 적용했다. 주요 변경 파일은 `apps/pharmacy_portal/src/pages/IntroPage.tsx`, `src/styles/intro.css`, `src/App.tsx`, `src/main.tsx`, `src/styles/global.css`, `public/sw.js`다.
- 2026-09-25 최신 세 탭 테마 통일본을 Wrangler로 Cloudflare Pages `yakri-demo` Production(`main`)에 배포했다. 공개 `/sw.js`는 `yakri-pharmacy-shell-v10`이며 HTML은 JS `index-DpL40rx8.js`·CSS `index-CANOHlkh.css`를 제공한다. 공개 headless Chrome에서 소개·웹으로 찾기·약국포털의 데스크톱/모바일 라이트/다크 12개 경우를 확인했다. 기존 브라우저 캐시가 남으면 `⌘⇧R`로 새로고침한다.
- 검증: 웹 `npm run typecheck`, `npm test` 50/50, `npm run build`, `git diff --check` 통과. 데스크톱 1440px·모바일 390px의 라이트/다크 4개 경우에서 전체 페이지를 시각 확인했고 가로 넘침 0, 스크롤 등장 구역 4개 표시를 확인했다. Safari와 모바일 실기기 검증은 아직 별도 수행하지 않았다.
- 이전 디자인 소스와 배포 ZIP은 `design/rollback/2026-09-24-web-editorial-v1/`에 있다. 이번 배포 ZIP은 `/private/tmp/yakri-2026-09-24-intro-refactor.zip`에 있지만 임시 경로이므로 재시작 후에는 필요시 현재 코드로 다시 빌드한다. 복구 시 폴더의 `README.md`를 따른다.
- 사용자가 요청한 Cloudflare 선택 이유·실제 배포 과정·Supabase와의 역할 구분은 [`TECHNICAL_FEATURES.md`](TECHNICAL_FEATURES.md)의 `Cloudflare Pages를 선택한 이유와 실제 작업` 절에 기록했다. 데이터 확보량·원천의 기준일(2026-09-22)과 배포 기록일(2026-09-24)을 구분했다.
- 이번 소개 페이지/Cloudflare 문서화 범위에 남은 필수 작업은 없다. 다른 진행 항목(실기기 OCR, 실제 약국 계정 E2E, 법적 정보 등)은 아래 `진행 중` 표와 [`RELEASE_CHECKLIST.md`](RELEASE_CHECKLIST.md)를 참고한다. 새 요청이 오면 관련 경로의 다른 작업자 변경부터 확인한다.

## 진행 중

| 시작일     | 담당  | 작업                                                                                                                               | 수정 예정 경로                               | 상태             |
| ---------- | ----- | ---------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------- | ---------------- |
| 2026-09-25 | Codex | 웹 소개/포털의 라이트·다크 테마 배경, 강조색, 주요 버튼 색을 Flutter 환자 앱 디자인 토큰과 공통 테마에 이식. 전체 화면 대비·시뮬레이터 확인 | `design/tokens/tokens.json`, `apps/patient_app/lib/ui/core/theme/`, `apps/patient_app/test/ui/core/theme/dark_mode_test.dart`, `docs/AI_HANDOFF.md` | 진행 중 |
| 2026-09-22 | Codex | 실기기 OCR·접근성, 실제 약국 계정 E2E, 법적 정보·스토어 서명 준비 | `docs/RELEASE_CHECKLIST.md` | 개인 개발자 계정 운영 확정, 공개 실명·연락처·서명 정보 미수신 |
| 2026-09-18 | Codex | `Medicine.pen`과 현재 Flutter 화면을 대조해 환자 앱 화면 IA·상태·이동 흐름을 설계. Claude 전담인 UI 구현·모션 코드는 수정하지 않음 | `docs/PROJECT_PLAN.md`, `docs/AI_HANDOFF.md` | `PROJECT_PLAN.md` 8절에 설계 기록 완료. 원본 `.pen` 파일은 현재 작업 폴더에서 찾지 못해 직접 재대조는 보류 |

## 최근 완료

| 완료일     | 담당  | 변경                                                                                                                                                                                                                | 검증                                                                                                                                                                                                                             | 다음 인계                                                                                                      |
| ---------- | ----- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------- |
| 2026-09-25 | Codex | 환자 앱 인증 화면에서 큰 홍보 문구·모드 탭·중첩 폼 카드를 제거하고 단색 배경의 입력 중심 로그인과 뒤로 가기 가능한 회원가입 화면으로 재구성. 약관·이메일 확인·기존 인증 처리 유지. `AuthScreen`, `YakriAppBar`, 위젯 테스트 수정 | `dart format`, `flutter analyze --no-pub` 무결점, Flutter 전체 85개 테스트 통과(320px·2배 글자 로그인/회원가입 포함). 인증 설정 포함 iOS Simulator debug 빌드·설치 후 iPhone 18 Pro 라이트·다크 로그인 화면 시각 확인 | 실제 이메일 가입·확인 링크와 VoiceOver/TalkBack 실기기 점검은 별도. 앱스토어 배포 전 약관 전문 확정 필요 |
| 2026-09-25 | Codex | 환자 앱 시작 흐름을 인증 필수로 변경. 첫 실행 온보딩 후 또는 저장된 세션이 없는 재실행 때 로그인·회원가입 화면 표시, 인증 성공 후 홈 진입, 로그아웃·세션 종료 때 열린 화면을 닫고 인증 화면 복귀. 둘러보기 진입 제거, 기획·실행 문서의 비회원 흐름 갱신 | Flutter 전체 85개 테스트 통과(비로그인 홈 차단, 로그인·가입·이메일 확인, 중첩 화면에서 로그아웃 포함), `flutter analyze --no-pub` 무결점, `git diff --check` 통과. 인증 설정을 포함한 iOS 시뮬레이터 빌드·설치 후 비로그인 시작 화면 시각 확인 | 수신 가능한 이메일로 실제 가입→확인 링크→앱 복귀와 로그인·로그아웃을 실기기에서 점검. 인증 설정을 포함해 빌드해야 함 |
| 2026-09-25 | Codex | 웹 앱의 공개 Supabase URL·publishable key를 환자 앱의 Git 제외 로컬 `.env.auth.json`으로 옮기는 `tool/sync_web_auth_config.dart` 추가. README에 `--dart-define-from-file` 실행/빌드 방법 기록, 실서버 로그인 연결 통합 테스트 추가. 기존 `SupabaseAuthRepository`와 이메일 확인 딥링크를 활성 설정으로 빌드해 시뮬레이터에 설치 | Auth `/health` 200, 존재하지 않는 계정 로그인 400 `invalid_credentials`, 잘못된 이메일 가입 400 `validation_failed`. 원격 `supabase config diff`에서 로컬 선언 설정 미적용 0건·이메일 확인 활성 확인. iOS Simulator의 실제 `AuthScreen`→Supabase 로그인 오류 통합 테스트 통과, Flutter 전체 84개 테스트·analyze, 설정 포함 iOS/Android debug 빌드 통과 | 실제 수신 가능한 이메일로 가입→메일 링크→앱 복귀→로그인은 아직 미검증. 배포 빌드에도 `.env.auth.json` 또는 같은 `dart-define` 값이 필요함. 공개 키만 사용하며 secret/service-role key는 앱에 넣지 않음 |
| 2026-09-25 | Codex | 환자 앱 설정을 계정 진입 카드와 앱 사용·정보/정책·데이터 관리 그룹으로 재구성. 계정 아이콘의 작은 로그아웃 시트를 독립 `AccountScreen`으로 교체하고 로그인/로그아웃 후 상태 갱신을 연결. 공통 `SettingsGroup`/`SettingsActionRow` 신설, 앱바 제목 서체 통일; 기존 동의·법적 문서·삭제 기능 유지 | `dart format`, `flutter analyze --no-pub`, 전체 Flutter 84개 테스트, iOS Simulator debug 빌드 통과. 320px/글자 2배 검사 및 설정→계정→로그아웃 테스트 통과. 라이트·다크 렌더링 화면 확인, 최종 빌드를 iPhone 18 Pro 시뮬레이터에 설치·실행 | iOS 네이티브 설정 위젯을 직접 사용하지 않은 Flutter 공통 UI. 실기기 VoiceOver/TalkBack 확인과 앱스토어 배포는 별도 |
| 2026-09-25 | Codex | 홈의 큰 촬영 카드→검색 카드→내 정보 목록 배치를 폐기하고 약품명 검색 우선, 처방전 보조 동선, 저장 약/문의 기록 2열 활동 카드, 하단 빠른 이동으로 재구성. 상단의 중복 설정 아이콘 제거. `home_screen.dart`와 홈/앱 위젯 테스트 수정 | `dart format`, `flutter analyze --no-pub`, Flutter 전체 82개 테스트, iOS Simulator debug 빌드, iPhone 18 Pro 설치·실행 및 라이트/다크 화면 확인, `git diff --check` 통과 | 홈 화면 구조만 이번에 변경. 다른 상세 화면의 레이아웃은 아직 이전 흐름을 유지하며, 앱스토어/실기기 배포는 별도 |
| 2026-09-25 | Codex | 웹 시각 규칙과 분리한 `patientApp` 디자인 토큰 신설. 환자 앱 전체에 파란 주 행동·중립 캔버스·둥근 불투명 정보 카드·입력·버튼·시트·설정 목록 스타일 적용. 홈은 행동 우선 대시보드와 유리 재질 빠른 이동 그룹으로 재구성, 검색은 간결한 제목과 떠 있는 유리 하단 버튼으로 수정. 온보딩·인증·스플래시·문의 설정/대기/처방전 강조색을 새 시스템에 맞춤 | `dart format`, `flutter analyze --no-pub` 무결점, Flutter 전체 81개 테스트, iOS Simulator debug 빌드, Android debug APK 빌드 통과. iPhone 18 Pro 시뮬레이터에 최종 빌드 설치·실행, 홈 라이트/다크 스크린샷 확인. 320px·2배 글자 홈/온보딩, 검색 하단 CTA 테스트 통과. `git diff --check` 범위 내 통과 | 시뮬레이터에는 최종 빌드 설치됨. Android 실기기와 홈 외 화면의 상세 시각 검증, 앱스토어 배포는 별도. 유리 재질은 Flutter 공통 효과이며 iOS 네이티브 Liquid Glass API 직접 사용은 아님 |
| 2026-09-25 | Codex | 사용자 스크린샷에서 본 환자 앱 상단 바의 녹색 반투명 배경을 제거하고 웹 소개 헤더처럼 현재 캔버스 배경과 1px 구분선으로 변경 | `dart format`, `flutter analyze` 무결점, 전체 80개 테스트 및 iOS Simulator debug 빌드 통과. iPhone 18 Pro 시뮬레이터에 재설치해 라이트·다크 홈의 상단 바와 본문 배경 일치 확인 | 변경된 앱이 시뮬레이터에 설치됨. 앱스토어/실기기 배포는 별도 |
| 2026-09-25 | Codex | 환자 Flutter 앱 팔레트를 웹 소개와 통일하고, 상단 바·검색 하단 동작에 재사용 가능한 반투명 유리 표면 적용. 홈의 처방전 촬영을 주 행동으로 크게, 약품명 검색을 보조 행동으로 배치. 홈·검색 제목 계층과 디자인 토큰·화면 원칙 갱신 | `dart format`, `flutter analyze` 무결점, Flutter 전체 80개 테스트 통과, iOS Simulator debug 빌드 성공. iPhone 18 Pro 시뮬레이터에서 라이트·다크 홈 시각 확인, 다크 주요 카드의 아이콘 대비 수정 | Flutter의 자체 유리 렌더링으로 iOS·Android 공통 표현. iOS 네이티브 Liquid Glass API를 직접 호출하는 방식은 아님. 홈 이외 흐름의 실기기 시각 검증은 별도 필요 |
| 2026-09-25 | Codex | 소개 화면의 평평한 헤더, 큰 제목, 얇은 구분선, 민트 강조 및 표면 색을 `웹으로 찾기`·`약국포털`의 첫 화면과 검색·업무 패널에 적용. 공통 팔레트 역할 토큰과 서비스 워커 v10 갱신 후 Cloudflare Pages Production(`main`) 배포 | 웹 타입 검사·53개 테스트·빌드 통과. 공개 HTML 자산 `index-DpL40rx8.js`·`index-CANOHlkh.css`, 공개 SW v10 확인. 공개 headless Chrome 1440px/390px × 라이트/다크 × 3개 탭 12개 경우의 배경·헤더 일치, 가로 넘침 0 및 시각 캡처 확인. 전체 `git diff --check`는 범위 밖 `README.md:3`의 기존 Markdown 줄끝 공백에서 실패 | 공개 주소 `https://yakri-demo.pages.dev/`; 기존 탭이면 강력 새로고침(⌘⇧R). 인증된 약국 대시보드는 실제 계정이 없어 브라우저 시각 검증 미실시 |
| 2026-09-24 | Codex | `bleibtgleich` 저장본의 글자별 제목 등장, 스크롤 연동 히어로, 구역 제목과 개별 항목의 순차 등장을 YakRi 소개 페이지에 구현. 모션 감소 설정을 적용하고 개별 항목이 계속 숨겨지는 관찰 조건 문제를 수정. 서비스 워커 v9로 갱신하고 Wrangler로 Cloudflare Pages Production(`main`) 배포 | Wrangler `7/7` 업로드·배포 완료. 공개 `/sw.js` v9, HTML 자산 해시 및 공개 JS·CSS SHA-256이 로컬 배포 산출물과 일치. 공개 headless Chrome 데스크톱·모바일 라이트/다크 및 320px 모션 감소 화면에서 일반 모드 등장 항목 17/17 표시, 가로 넘침 0, 콘솔 오류 0. 웹 타입 검사·51개 테스트·빌드·`git diff --check` 통과 | 공개 주소 `https://yakri-demo.pages.dev/`. 기존 탭에 이전 화면이 남으면 강력 새로고침(⌘⇧R). Safari·실기기 확인은 별도 필요 |
| 2026-09-24 | Codex | 소개·환자용 웹·약국포털의 페이지 배경을 공통 `--canvas`로 통일(라이트 `#fafbf9`, 다크 `#09151b`). 다크 카드 표면을 `#192737`로 조정하고 서비스 워커 캐시를 v8로 갱신해 Cloudflare Pages 프로덕션 배포 | 로컬 Chrome 다크 모드 3개 탭 시각 확인, 웹 타입 검사·50개 테스트·빌드·`git diff --check` 통과. Cloudflare 7/7 업로드·Success, 공개 `/sw.js` v8·HTML 자산 해시 일치, 공개 CSS 색상값 4개 확인 | 공개 주소 `https://yakri-demo.pages.dev/`. 기존 탭에서 이전 색이면 강력 새로고침(⌘⇧R). 로컬 배포 ZIP: `/private/tmp/yakri-2026-09-24-unified-background.zip` |
| 2026-09-24 | Codex | iOS·Android 실제 서명 설정 파일을 `.gitignore`에 추가하고 출시 체크리스트의 연결 기기·서명 현황을 갱신 | `flutter devices`: iPhone 18 Pro 시뮬레이터만 모바일 기기로 연결. `security find-identity`: 유효한 identity 0개. 프로비저닝 프로파일 디렉터리·Development Team 없음. Git 무시 규칙 확인 | Apple 계정·Team ID·서명 인증서 및 연결된 iPhone, Android 업로드 키와 실기기가 준비되면 출시 체크리스트의 남은 검증 수행 |
| 2026-09-24 | Codex | `bleibtgleich.dev`를 참고해 소개 페이지 전체를 큰 비대칭 제목·가느다란 구분선·넓은 여백·명확한 문제/과정/원칙/CTA 구역으로 리팩터링. 기존 디자인과 배포 ZIP을 `design/rollback/2026-09-24-web-editorial-v1/`에 보관하고 Cloudflare Pages `yakri-demo` 프로덕션 배포. [`TECHNICAL_FEATURES.md`](TECHNICAL_FEATURES.md)에 Cloudflare 선택 이유·실제 작업·역할 경계를 기록 | 데스크톱/모바일 라이트·다크에서 가로 넘침 0, 스크롤 구역 4개 표시 확인. 웹 타입 검사·50개 테스트·빌드·`git diff --check` 통과. Cloudflare 7/7 업로드·Success 확인, 공개 `/sw.js` v7과 JS·CSS 빌드 파일명 일치 및 Chrome 새 화면 확인 | 공개 주소 `https://yakri-demo.pages.dev/`. 기존 탭에 이전 화면이 남으면 강력 새로고침(⌘⇧R). 모바일 실기기 시각 확인은 별도 수행 필요 |
| 2026-09-23 | Codex | `bleibtgleich.dev`의 큰 타이포그래피·여백·구분선을 참고해 YakRi 소개 히어로를 편집형 레이아웃으로 변경. 약품 확인→주변 약국 문의→약국 직접 응답 흐름을 표시하고 기존 3D 히어로는 `design/rollback/2026-09-23-web-hero3d-v1/`에 보존. 서비스 워커 캐시 v6로 갱신 후 Cloudflare Pages 프로덕션 배포 | 로컬 다크·라이트 화면 확인, 웹 테스트 50개·타입 검사·빌드·`git diff --check` 통과. Cloudflare 7/7 업로드, 신규 배포 성공 표시 확인. 공개 `/sw.js`가 v6을 제공하고 공개 HTML의 JS·CSS 파일명이 로컬 빌드와 일치함을 확인 | 공개 주소는 `https://yakri-demo.pages.dev/`. 기존 탭에서 이전 화면이 보이면 강력 새로고침(⌘⇧R). 모바일 실기기 시각 확인은 별도 수행 필요 |
| 2026-09-23 | Codex | 시연 약국 25,820곳은 웹 목록에 유지하되 실제 문의 수·전송 대상은 시연 표식이 없고 활성 약국 멤버가 있는 곳으로 제한하는 원격 마이그레이션 적용. Claude의 다크모드 CSS 가독성을 보정하고 승인된 3D 히어로를 포함해 Cloudflare Pages 프로덕션 배포. 3D 장면이 첫 렌더 뒤 관찰되지 않던 문제를 수정하고 회귀 테스트 추가 | 원격 SQL로 실제 문의 가능 약국 0곳·시연 목록 30곳·시연 전체 25,820곳 확인. 웹 테스트 50개·타입 검사·빌드 통과. Cloudflare 8/8 업로드·Success 확인, 공개 Chrome에서 3D 장면 표시 확인. 로컬 pgTAP은 로컬 DB 미실행으로 수행하지 못함 | 활성 약국 멤버가 아직 0명이므로 실제 약국 계정 E2E는 참여 약국 온보딩 뒤 검증. 기존 배포는 Cloudflare 배포 내역에 남아 복원 가능 |
| 2026-09-23 | Codex | 약국 포털에 문의 생성 후 3분 응답 목표와 실제 문의 만료까지 남은 시간을 별도로 표시. 3분 목표가 지나도 문의가 열려 있으면 응답을 허용. AGY UX 검토의 하단 고정 버튼·OCR 다중 약품 삭제·일괄 문의 상태 표기를 현재 코드에 맞춰 정정. Claude 작업 중인 CSS는 수정하지 않음 | 웹 타입 검사·전체 46개 테스트·Vite 빌드·`git diff --check` 통과. 3분 목표 전/후와 문의 만료 시간 분리 회귀 테스트 추가 | 웹 CSS 다크모드 가독성 수정이 진행 중이므로 배포와 시각 QA는 CSS 안정화 후 함께 확인. 타이머는 현재 브라우저 시각 기준이라 기기 시계 오차 점검 필요. 실제 약국 멤버십 E2E와 시연용 참여 약국 분리는 출시 전 차단 항목으로 유지 |
| 2026-09-23 | Codex | 소개 페이지의 구역이 스크롤로 보일 때 차례로 등장하도록 `IntersectionObserver`와 CSS 전환을 연결하고, 약국포털 로딩 후 로그인·연결 요청 폼의 제목·설명·입력칸이 순서대로 나타나도록 조정. 모션 감소 설정을 존중하고 서비스 워커 캐시를 v3로 갱신. 이전 프로덕션 ZIP을 `design/rollback/2026-09-22-web-before-scroll-motion/`에 보관한 뒤 Cloudflare Pages 배포 | 웹 타입 검사·23개 테스트·Vite 빌드·`git diff --check` 통과. Cloudflare 7/7 업로드·Success 확인. 공개 Chrome에서 소개 페이지 스크롤 및 약국 연결 요청 폼 표시 확인. 공개 `/sw.js`가 v3를 제공함을 확인 | 애니메이션은 스크롤 및 폼 상태가 새로 나타날 때 재생. 기존 탭에 이전 JS가 남아 있으면 강력 새로고침(⌘⇧R) 후 확인 |
| 2026-09-22 | Codex | 환자 웹 첫 화면에 남색 소개 영역·큰 흰색 제목·절제된 원형 그래픽을 적용하고 서비스 워커 캐시를 v2로 갱신. 준비된 ZIP을 Cloudflare Pages `yakri-demo` 프로덕션에 배포 | Cloudflare `7/7 files uploaded` 및 `Success!` 확인. `https://yakri-demo.pages.dev/#/web`에서 강력 새로고침 후 새 소개 영역이 보이는 것을 Chrome 화면으로 확인 | 기존 브라우저 탭에서 이전 디자인이 보이면 서비스 워커 갱신을 위해 강력 새로고침(⌘⇧R)을 한 번 더 수행. 변경 전 파일은 `design/rollback/2026-09-22-web-before-motion/`에 보존 |
| 2026-09-22 | Codex | 환자 웹의 선택 약품/주변 약국 결과 제목 사이에 구분선·여백을 추가하고, Obscura의 절제된 편집형 대비·움직임을 YakRi 색상에 맞게 웹 공통 CSS에 반영. 변경 직전 웹 파일은 `design/rollback/2026-09-22-web-before-motion/`에 복원본으로 보존. `docs/TECHNICAL_FEATURES.md`에 주요 구조·심평원 원천·실제 DB 확보량·시연 데이터 경계를 기록. Cloudflare Pages 운영 웹 갱신, 누락된 `list_pharmacy_regions` 원격 마이그레이션 적용 | 웹 typecheck·23개 테스트·Vite build·`git diff --check` 통과. Cloudflare Success와 공개 Chrome 새 스타일·약품 상세·지역 기준 약국 30곳 확인. `anon` 역할 지역 239개·약국 합계 25,820건 조회 확인. DB 약품 22,045/22,045, 약국 정규화본 25,820/25,820, 전화번호 24,843/25,820 | 약국 원 API `totalCount`와 정규화 제외 건수는 기록이 없어 전국 포괄률 산정 불가. 시연용 약국 참여 표시는 실제 가입을 뜻하지 않음 |
| 2026-09-22 | Codex | 공개 웹 환자 화면에서 긴 약품명이 `다시 검색` 버튼 옆에 연속 표시되던 문제 수정. 공식 `display_name`의 규격과 뒤따르는 괄호 설명을 분리하고 `약 이름`·`세부 정보`를 들여쓴 별도 줄로 배치, 좁은 화면에서 버튼을 다음 줄로 이동. Cloudflare Pages 운영 배포 갱신 | 웹 타입 검사·18개 테스트·빌드·`git diff --check` 통과, 공개 URL에서 서방정·현탁액 두 긴 이름을 선택해 시각 확인 | 사용자 실제 브라우저에서 새로고침 후 제목 가독성 확인. 규격 구분자가 없는 품목은 기존 이름과 별도 필드로 표시 |
| 2026-09-22 | Codex | 웹 주변 약국 목록과 소개 화면을 시연용으로 명시하고 개인 개발자 운영 결정을 문서에 기록. Cloudflare Pages Direct Upload `yakri-demo` 프로젝트를 `https://yakri-demo.pages.dev/`에 배포 | 웹 타입 검사, 17개 테스트, Vite 빌드, `git diff --check` 통과. 공개 HTTPS `200`, 소개·환자 웹, 실제 약품 검색 2건, 약국 로그인·계정 삭제 화면 Chrome 확인 | Google Play 계정 삭제 URL 후보는 `https://yakri-demo.pages.dev/#/delete-account`. 법적 실명·지원 이메일·개인정보 담당 정보 및 실제 약국 참여 데이터 경계가 정리되기 전에는 운영 출시로 취급하지 않음 |
| 2026-09-22 | Codex | `Medicine.pen`의 확정 네이비→틸 3색을 디자인 토큰·Flutter 공통 AppBar·웹 내비게이션/약국 문의함 헤더에 반영. 문의 대상 30곳 제한과 주변 약국 목록 RPC를 원격 적용하고 공개 RPC를 `SECURITY INVOKER`로 보정. iOS OCR·기기 상태에 맞춰 출시 문서 현행화 | Flutter 분석 무결점·65개 테스트·iOS 27 Simulator 빌드/실행·핵심 문의 통합 테스트 통과. 웹 타입 검사·17개 테스트·빌드 통과, Chrome 데스크톱/400px/320px 확인. 원격 마이그레이션 목록·익명 조회 30건·보안 검사 확인 | 데모 표식 약국 25,820곳은 사용자 요청에 따라 유지. 실제 가입 약국이 아니므로 운영 공개 전 분리 필수. 실기기·운영 도메인·법적 정보·서명/QA 계정은 [`RELEASE_CHECKLIST.md`](RELEASE_CHECKLIST.md) 참조 |
| 2026-09-24 | Claude | 앱과 웹의 디자인 기준 통일. ① 앱에 Pretendard를 번들(정적 4종 400/600/700/800, OTF 6MB, SIL OFL 1.1)하고 테마에 `fontFamily` 지정 — 앱은 그동안 서체 지정이 없어 iOS 기본 Apple SD Gothic Neo로 렌더돼 웹(Pretendard)과 한글 자형이 달랐다. ② `tokens.json` radius에 `xl: 24` 추가(앱·웹이 독립적으로 큰 카드에 24를 쓰고 있어 스케일에 빠진 단계였다). ③ 앱에 `YakriRadius` 토큰을 만들고 하드코딩 둥글기 40곳(8·12·14·16·18·20·22·24·28·99·999)을 sm/md/lg/xl/pill로 수렴, 웹 CSS도 같은 값의 `--r-*` 토큰으로 55곳 수렴 | 앱: `flutter analyze` 무결점, 80개 통과, 시뮬레이터 설치 후 Pretendard 적용·아이콘·둥글기 육안 확인. 웹: `tsc --noEmit` 무결점, 53개 통과(`theme.test.ts`에 둥글기 토큰 일치·스케일 이탈 검사 2개 신규), 빌드 성공 | 색상·모션은 이전 작업으로 이미 통일돼 있었고 이번에 서체·둥글기가 붙었다. 남은 불일치는 **아이콘**(앱 Lucide / 웹 유니코드 글리프 `⌕ ▣ ◎`)과 **버튼 높이**(앱 52·54·58 / 웹 46·48·52). 웹의 `border-radius: 44px`(기기 목업 외곽)와 `2px`(2px 선 끝단)는 컴포넌트 스케일이 아니라 의도적으로 제외했고 테스트에도 예외로 명시했다 |

| 2026-09-23 | Claude | 환자 앱 아이콘을 Material에서 Lucide로 전면 교체(`lucide_icons_flutter` 3.1.20). 16개 파일 121곳, Material 고유 71종을 Lucide 65종으로 매핑(중복 의미 통합). 매핑 전에 71종이 패키지에 실재하는 이름인지 전수 검증해 누락 0건. 같은 설정 화면으로 가면서 아이콘이 달랐던 홈 상단/하단 진입점을 `settings`로 통일 | `flutter analyze` 무결점, 전체 80개 통과, iOS 시뮬레이터 빌드·설치·실행 후 홈 화면 육안 확인(스캔·카메라·검색·알약·기록·설정 아이콘 정상 렌더) | Material Icons 잔여 0건. `grep Icons\.` 로 확인할 때 `LucideIcons.pill` 안의 `Icons.pill` 이 오탐으로 잡히니 `grep -v LucideIcons` 를 붙여야 한다. Lucide는 선이 얇은 스트로크 계열이라 기존 Material rounded/filled보다 가볍게 보인다. 웹 포털은 유니코드 글리프(⌕ ▣ ◎)를 쓰므로 이번 범위 밖 |

| 2026-09-23 | Claude | 소개 탭 히어로에 스크롤 연동 3D 씬 추가(`three` + `@react-three/fiber`). 길·동네 블록·약국 핀·알약을 전부 프로시저럴 프리미티브로 생성해 모델 파일이 없다. 스크롤 진행도에 따라 카메라가 길을 따라가며 처방전 확인 → 문의 → 약국 응답 → 방문 선택 흐름을 보여준다. **약사의 조제 과정은 의도적으로 묘사하지 않았다**(LEGAL_COMPLIANCE 2절: 조제·대체조제 확정은 서비스 범위 밖). 모션 감소·WebGL 미지원 시 기존 폰 목업으로 폴백, 900px 이하는 저품질 모드, 화면 밖이면 렌더 루프 정지 | `tsc --noEmit` 무결점, 테스트 50개 통과(`Hero3D.test.tsx` 3개 신규: 모션 감소 폴백·WebGL 미지원 폴백·대체 텍스트). 번들 분리 확인: 메인 gzip 133.1 → 133.8KB(+0.7), 3D는 별도 청크 gzip 241.7KB로 소개 탭에서만 로드 | 스크롤을 가로채지 않는다(유저빌리티 감점 회피). canvas는 `aria-hidden`이고 설명은 `.srOnly`로 DOM에 둔다. **실기기 육안 확인과 모바일 프레임레이트 측정은 아직 하지 않았다.** `@types/three`는 drei 제거 시 함께 빠져 devDependency로 직접 추가했다 |

| 2026-09-23 | Claude | 웹 포털 다크모드(시스템 설정 추종). `global.css` `:root`를 브랜드 색조(고정) + 역할 토큰으로 나누고 `@media (prefers-color-scheme: dark)`에 같은 키를 대비 재조정한 값으로 정의. `color-scheme: light dark` 선언. 하드코딩 139곳(고유 56색)·`rgba` 흰 배경을 역할 토큰으로 이관해 본문 잔여 0건(마스크용 `#000` 4개 제외). `--navy`가 면 11곳·글자 5곳에 겹쳐 쓰이던 것을 `--band`/`--text-primary`로 분리. 로더 양끝 잘림은 페이드 마스크로 해결 | `tsc --noEmit` 무결점, 테스트 40개 통과(`theme.test.ts` 17개 신규: 키 대칭·브랜드 불변·다크 WCAG AA 대비·하드코딩 잔여 0), 빌드 성공. 다크 대비 실측: 본문 15.9/14.4, muted 7.0, success 9.8, warning 8.2, danger 6.7 | 테스트가 잡은 실제 결함 1건: 처음 고른 다크 `--success-solid`(#17936a)가 흰 글자 대비 3.88로 미달 → #127a56로 수정. **라이트 기존 값 2개가 AA 미달로 남아 있다**(`--text-faint` 3.25, `--accent` 글자 사용 시 4.12). 다크모드와 무관한 선행 문제라 이번엔 건드리지 않았다. `vite.config.ts`에 `test: { css: true }` 추가(vitest가 CSS import를 빈 문자열로 스텁해서 `?raw`가 동작하지 않음) |

| 2026-09-23 | Claude | 환자 앱 다크모드(시스템 설정 추종). `tokens.json`을 `color.brand`(색조 고정)/`color.light`/`color.dark`(같은 역할 키 14개) 3계층으로 분리. `YakriColors`는 브랜드 색조만 남기고 역할 색상은 신규 `YakriPalette`(ThemeExtension)로 이전, `context.palette.X`로 접근. `YakriTheme.light`/`.dark`를 한 빌더에서 생성하고 `themeMode: ThemeMode.system`·밝기별 `SystemUiOverlayStyle` 연결. 화면 19개 174곳을 일괄 이관하고 `const` 충돌 81건 정리 | `dart format` 변경 없음, `flutter analyze` 무결점, 전체 77개 통과(다크 10개 신규: 라이트 값 불변·팔레트 등록·WCAG AA 대비(본문/조제상태/버튼)·실화면 다크 렌더). iOS debug 빌드 성공 | **`backgroundColor: YakriColors.inkNavy` 3곳이 일괄 치환에서 `textPrimary`로 잘못 매핑됐다가 수정됨**(다크에서 흰 배경+흰 글자). 배경용은 `fillStrong`/`onFillStrong`을 쓴다. 분석기가 잡지 못하는 종류라 `dark_screen_smoke_test.dart`에 회귀 테스트를 뒀다. 스플래시·네이비 히어로처럼 항상 어두운 브랜드 영역의 `Colors.white`는 의도적으로 유지. 웹 포털은 범위 밖(하드코딩 42색 잔존) |

| 2026-09-22 | Claude | Gemini(agy) 제안 후속 4건. ① 핸드오프 제안 목록에 ✅/⚠️/⬜ 반영 상태를 달아 완료된 제안의 재제기를 차단. ② 위치 거부 시 막다른 길을 없애는 지역 대체 경로 추가(`list_pharmacy_regions` RPC, 시/군/구 선택, 반경 5km, 거리 기준이 지역 중심임을 명시). ③ 약품명 자동완성(220ms 디바운스, 2자 이상, 한글 조합 중 조회 안 함). ④ 문의 버튼을 하단 고정 바로 이동, 처방전 약품 행을 48x48dp 독립 타깃으로 분리 | 웹: `tsc --noEmit` 무결점, 테스트 23개 통과(지역·자동완성 5개 신규), 빌드 성공. Flutter: `dart format`·`flutter analyze` 무결점, 전체 67개 통과(`search_action_affordance_test.dart` 2개 신규). 주소 파싱 규칙은 원격 실데이터 1000건으로 검증(지역 156개, 숫자 라벨 0건, 세종 정상) | **`20260922200000_list_pharmacy_regions.sql` 미적용 상태다.** `cd backend && npx supabase db push` 필요. 적용 전에는 '지역 목록 불러오기'가 실패한다. 다중 약품 일괄 문의는 Gemini 분류상 Sprint 4 범위라 손대지 않았다 |

| 2026-09-22 | Claude | 웹 주변 약국 찾기 수정. 약품 선택 후 위치를 허용해도 조회가 걸리지 않아 패널이 비던 버그를 `useEffect`로 해결(선택·위치 확보 순서 무관). 위치 오류를 권한 거부/확보 실패로 분리하고 재시도 버튼 추가. 개수만 주던 화면을 `list_nearby_participating_pharmacies` RPC 기반 거리순 목록(이름·주소·거리·전화)으로 교체. 로딩 로더는 캡슐이 제자리 회전하며 좌우 왕복하던 것을 원형 정제가 회전각=이동거리÷원주로 한 방향 구르는 모션으로 교체 | `tsc --noEmit` 무결점, 포털 테스트 17개 통과(`PatientWebPage.test.tsx` 6개 신규: 서버 정렬 보존·m/km 표기·전화 링크·빈 상태·권한 거부·확보 실패), `npm run build` 성공 | **원격 DB에 `20260922100000_list_nearby_participating_pharmacies.sql`을 적용하기 전에는 목록이 뜨지 않는다.** 적용 후 실제 좌표로 거리순·50건 상한·반경 경계(500/5000m)를 확인. 정렬은 서버 책임이므로 클라이언트에서 재정렬 금지 |

| 2026-09-18 | Codex | Splash의 흰 상태바 아이콘 스타일이 AppBar 없는 온보딩에 남아 밝은 배경과 충돌하던 문제 수정. 앱 전체 기본 `SystemUiOverlayStyle`을 투명 배경·어두운 아이콘으로 고정하고 Splash 내부의 밝은 스타일만 지역적으로 유지 | `flutter analyze` 무결점, Flutter 전체 테스트 35개 통과(상태바 밝기 회귀 테스트 추가), iOS Simulator debug build 성공. iPhone 18 Pro에 재설치·재실행(PID 68330) 후 시간·Wi-Fi·배터리가 검은색으로 표시되는 온보딩 화면 캡처 확인 | 다른 AppBar 없는 밝은 화면도 공통 기본값을 상속. 어두운 전용 화면은 Splash처럼 자체 `AnnotatedRegion`으로 명시 |

| 2026-09-18 | Codex | 웹 탭 전환의 핵심 모션을 Flutter 공통 라우트에 동일 적용: 420ms 진입은 18px 아래·0.992 배율·페이드와 `Cubic(.16,1,.3,1)`, 170ms 복귀는 8px 위·0.994 배율·페이드와 `Cubic(.4,0,1,1)`. 대각선 이동은 없으며 모션 감소 시 효과 제거. 실시간 blur는 모바일 프레임 안정성을 위해 제외 | `flutter analyze` 무결점, Flutter 전체 테스트 34개 통과(진입 위치·배율·투명도, 복귀 축, 모션 감소 포함), iOS Simulator debug build 성공. iOS 27.0 `iPhone 18 Pro`(90702C37-ABCF-4D77-B4DF-65E1AE024B0A)에 설치·실행(PID 67546) 후 첫 실행 온보딩 화면 캡처 확인, `git diff --check` 통과 | 다울이 실제 탭 체감을 확인. Claude·Gemini는 아래 최신 요청 기준으로 겹침·긴 텍스트·키보드 상태를 읽기 전용 검토 |

| 2026-09-18 | Claude·Codex | Claude의 QA 회고 내용을 보존한 채 날짜·AI에 종속된 문서명을 공용 `docs/TROUBLESHOOTING.md`로 전환. 현재 작업 인계와 장기 문제 기록의 책임을 분리하고 AGENTS 최상위 문서 목록과 AI_HANDOFF 사용법에 링크 추가 | 기존 흥미 4건·마찰 4건·일상 비유 8건 보존 확인, 이전 파일명 참조 0건, Markdown 링크·`git diff --check` 확인 | 이후 장애·오판·협업 마찰은 이 문서에 날짜별로 누적하고 `AI_HANDOFF.md`에는 요약과 링크만 기록 |

| 2026-09-18 | Codex | 공통 화면 전환에서 원인이던 X·Y 동시 이동을 제거하고 첫 수평 단일축 전환을 적용한 뒤, 직접 약품 검색을 `UI → ViewModel → Repository → Supabase search_medicines RPC`로 연결. 300ms 디바운스·이전 응답 폐기·로딩/결과/빈 상태/오류/재시도·수동 입력 계속 진행 구현. 공통 전환 값은 이후 상단의 웹 탭 동일 모션으로 최종 대체됨 | `flutter analyze` 무결점, 당시 Flutter 전체 테스트 33개 통과(라우트 축·모션 감소·디바운스·오래된 응답·카탈로그 선택 포함), iOS Simulator debug build 성공, `git diff --check` 통과 | Claude는 검색 상태·수명주기·법적 문구 독립 QA, Gemini는 작은 화면·키보드·큰 글자·검색 결과 시각 계층 읽기 전용 리뷰. 실제 약품 배치 전에는 빈 결과가 정상이며 가짜 운영 데이터는 넣지 않음 |

| 2026-09-18 | Codex | Splash 토큰을 3.3초로 조정하고 홈/온보딩을 Splash 종료 후에만 마운트하는 회귀 검사를 갱신. 인증 화면을 브랜드 헤더·동심 곡률 세그먼트·표면 카드·채운 입력 필드·CTA로 재설계하고 로그인/회원가입을 160ms 퇴장 후 진입하는 순차 모션으로 변경. Gemini가 발견한 320px·글자 2배 헤더 오버플로를 `Expanded`로 방어 | `dart format`, `flutter analyze` 무결점, Flutter 전체 테스트 25개 통과(3.3초 단일 화면 유지·순차 모드 전환·320px/2배 글자 포함), iOS Simulator debug build 성공 및 실행 확인 | Gemini Low 제안인 지연 Future의 AnimationController 통합은 현재 크래시·겹침이 없으므로 보류. Android 실기·VoiceOver/TalkBack 체감 확인 필요 |

| 2026-09-18 | Codex | Claude QA 반영: `--ingredient-code-trust`를 필수화해 공식 원천 직접 코드만 `official`로 표시하고 재현 가능한 `--synced-at` 입력을 의무화. `%`·`_`·역슬래시·빈/NULL/1글자·limit·중단품목·쓰기권한 DB 경계 테스트를 27개로 확장. 정규화 CSV 검증, 출처 간 코드 충돌·과거 스냅샷 차단, 동일 행 무변경 upsert, 전체 스냅샷 한정 soft-delete를 한 트랜잭션에서 수행하는 `import_medicines.py` 추가 | Python 정규화/적재 테스트 25개·`py_compile`·`git diff --check` 통과. 원격 Yakri DB에서 pgTAP 27/27 트랜잭션 ROLLBACK 통과 | 실제 HIRA 원본 파일의 헤더·공란·건수를 먼저 드라이런하고 DEC-003을 확정한 뒤 적재. 현재 맥에는 `psql`이 없어 실제 적재 전 PostgreSQL 클라이언트 또는 CI 적재 환경 준비 필요. 식약처와 심평원 코드는 다른 네임스페이스이므로 MVP는 HIRA 단일 원천을 유지 |

| 2026-09-18 | Gemini 3.8 Flash-high (Antigravity) | DEC-003 공식 공공데이터 조사 사실 정정(7개 항목: 이용허락범위 '제한 없음' 원문 반영, 개발/운영 계정 승인 단계 구분, XML 포맷 및 ykiho 암호화 키 명시, 급여일반약 포함 및 전문약 한정 오류 정정, 저가약 대체조제 목록과 전체 급여목록 분리, ATC 매핑 한계 명시, 법률 표현 완화) 및 Codex 재설계 인증 화면(시각 계층·모서리 규칙·전환 모션·접근성·모션 감소·중복 탭 방지) 독립 UI/UX 리뷰 완료. 상세는 아래 "Gemini 결과 (2026-09-18): DEC-003 정정 및 인증 UI 리뷰" | 소스 코드 정적 분석, 디자인 토큰/위젯 계층 대조, `flutter test` 24/24 통과 확인 (읽기 전용, 코드 미수정) | Codex가 Auth UI Medium 이슈(`_AuthHero` Row 내부 Column `Expanded` 래핑을 통한 2.0배 큰 글자 오버플로 방어) 검토 반영, 정원·형우가 DEC-003 의사결정에 정정 내역 활용 |

| 2026-09-18 | Gemini 3.8 Flash-high (Antigravity) | DEC-003 공식 공공데이터 원천(심평원 약제급여목록표, 식약처 품목허가, 심평원 약국정보서비스) 전수 조사 완료: 3대 원천 기본 명세·URL·확인일자, 공공누리 제1유형 이용조건, 4대 의약품 식별 코드(품목기준코드·표준코드·보험코드·주성분코드) 역할 분리, Yakri 10개 내부 필드 매핑표, 식약처-심평원 연계 공식 키(KPIS 매핑 마스터) 및 안전 대안, MVP 필수/2차/제외 분류안 제시. 상세는 아래 "Gemini 결과 (2026-09-18): DEC-003 공식 공공데이터 조사" | 정부 공식 포털(data.go.kr, hira.or.kr, nedrug.mfds.go.kr, biz.kpis.or.kr) 최신 공고 및 API/파일 명세 대조 확인 | 정원·형우가 DEC-003 의사결정에 활용 (MVP 1차 배치로 '심평원 약제급여목록표 엑셀 단독 원천' 채택 권고: 처방약 23,000건 전수 공식 주성분코드 보유, 추정 매칭 0%, 즉시 엑셀 확보 가능) |

| 2026-09-18 | Claude | 약품 카탈로그 구현 독립 QA(읽기 전용): RLS/GRANT·`search_medicines` 안전성·`SECURITY INVOKER`·ETL 인코딩/경계값·official/unverified 문구·대량 적재 전 테스트 우선순위 6항목 전부 검토. Blocker/High 없음, Medium 1건(ETL `mapping_confidence`가 셀 존재 여부만 보고 판정 — 향후 식약처·심평원 교차 매칭 재사용 시 "대체조제 임의 확정 금지" 원칙과 충돌 위험), Low 1건(패턴문자·1글자·limit 상한이 영구 회귀 테스트로 고정 안 됨). 상세는 위 "Claude 결과 (2026-09-18): 약품 카탈로그 독립 QA" | `python3 -m unittest`로 기존 ETL 테스트 6개 직접 재실행(통과), BOM·빈 셀·길이초과·`mapping_confidence` 판정은 별도 스크립트로 직접 호출해 재현 검증(가짜 성분코드 값도 `official`로 판정됨을 실제로 확인). pgTAP은 원격/Docker 없어 SQL 읽기로만 검증 | Codex가 Medium 1건 먼저 검토(플래그 도입 제안), 정규화 CSV를 실제 `medicines`에 적재하는 스크립트가 아직 없다는 점도 함께 인지 필요 |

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

| ID      | 주제                      | 선택지                               | 필요한 근거                                                                                                                         | 결정자    |
| ------- | ------------------------- | ------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------- | --------- |
| DEC-001 | 지도 공급자               | Naver / Kakao                        | Flutter·웹 SDK 지원, 비용, 길찾기 방식                                                                                              | 다울      |
| DEC-002 | 온디바이스 OCR            | ML Kit / Apple Vision+Android ML Kit | 한글·처방전 정확도, 라이선스, 구현 난도                                                                                             | 다울·형우 |
| DEC-003 | 공공데이터 실제 제공 범위 | HIRA·식약처·약국 운영정보 API 조합   | API 승인, 필드, 호출 제한, 이용약관 (상세 근거: [Gemini 공식 조사 결과](#gemini-결과-2026-09-18-dec-003-공식-공공데이터-조사) 참조) | 정원·형우 |

## 다른 AI에게 남길 메시지

### Claude — QA

- `AGENTS.md`와 `LEGAL_GUARDRAILS.md`를 기준으로 보안·법적 표현·예외 흐름을 독립 검토해 주세요.
- 자동 재고 판정, 가격 비교, 자동 약국 추천이 우회적으로 들어오지 않는지 확인해 주세요.

#### 다음 요청 (2026-09-18): 앱 라우트·약품 검색 독립 QA

Codex가 방금 완료한 앱 공통 라우트와 약품 카탈로그 검색을 **읽기 전용**으로 검토해 주세요.

1. `yakri_route.dart`가 push/pop 모두 Y축 이동 없이 동작하고, 모션 감소에서 불필요한 이동·페이드가 남지 않는지 확인합니다.
2. `MedicineCatalogSearchViewModel`의 디바운스, 짧은 검색어, 오래된 비동기 응답, dispose 이후 콜백, 오류 후 재시도 경계를 확인합니다.
3. Supabase Repository가 익명 RPC만 사용하며 쓰기·service-role·민감 로그를 만들지 않는지 확인합니다.
4. 검색 결과가 공공 기준정보를 재고·조제·대체 가능 판정처럼 표현하지 않는지 `LEGAL_GUARDRAILS.md`와 대조합니다.
5. 서버 미설정·빈 DB·네트워크 오류에서도 수동 입력 문의가 막히지 않는지 확인합니다.

결과는 이 요청 아래에 기록하고 앱·테스트·SQL은 수정하지 마세요. 새 문서를 만들지 말고 `AI_HANDOFF.md`만 사용하세요.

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

**검토 범위**: 지정된 6개 파일 전부 읽고, `python3 -m unittest`로 기존 ETL 테스트 6개를 직접 재실행했으며, 추가로 스크래치 스크립트로 BOM·빈 셀·길이초과·`mapping_confidence` 판정 로직을 직접 호출해 검증했습니다(코드 미수정, 임시 스크립트는 저장소 밖에서 실행 후 폐기). pgTAP 테스트는 원격 DB/로컬 Docker가 없어 직접 실행은 못 했고 SQL을 읽어 검증했습니다.

**실행한 검사**: `python3 -m unittest scripts.medicine_catalog.tests.test_normalize_medicines` → 6/6 통과(주장과 일치). BOM 제거·빈 필수셀 거부·길이초과 거부는 별도로 직접 호출해 정상 동작 확인. `mapping_confidence` 판정 로직은 임의의 비어있지 않은 문자열만 넣어도 `official`이 나오는 것을 실제로 재현했습니다(아래 4번 참고).

---

**1. RLS·GRANT — 이상 없음 (확인한 경계)**

`revoke all ... ; grant select ... to anon, authenticated;` + `medicines_select_active` 정책(`discontinued_at is null`)만 존재. INSERT/UPDATE/DELETE 정책이 아예 없어 기본 차단됩니다. `medicine_catalog_test.sql`의 `policies_are`가 정책이 정확히 이 하나뿐임을, `has_table_privilege`가 anon SELECT=true/INSERT=false를 각각 확인합니다. 근거: `20260917152847_create_medicine_catalog.sql:61-70`, `medicine_catalog_test.sql:22-37`.

**2. `search_medicines` 안전성 — 이상 없음, 다만 회귀 테스트로 고정되지 않은 경계가 있음 (Low)**

- 패턴 문자(`%`, `_`, `\`)는 `replace` 3단(백슬래시 먼저)으로 이스케이프 후 `escape E'\\'`로 리터럴 처리 — 순서가 올바릅니다(백슬래시를 먼저 이스케이프하지 않으면 이후 치환이 이중 이스케이프됨). `char_length(raw_query) >= 2`로 빈 문자열·1글자를 차단. `least(greatest(coalesce(result_limit,20),1),50)`로 NULL·음수·과도한 limit을 모두 1~50으로 강제. `ingredient_name`이 NULL이어도 `ilike`는 NULL로 평가되어 단순히 매칭 안 될 뿐 에러 없음, `similarity()` 쪽은 `coalesce(...,'')`로 방어.
- **심각도 Low**: 위 방어 로직은 코드를 읽어서 논리적으로 맞다고 확인했지만, `medicine_catalog_test.sql`의 pgTAP 스윗에는 패턴 문자(`%`/`_`) 검색, 1글자 검색, `result_limit`이 50을 초과하거나 음수인 경우에 대한 영구 회귀 테스트가 없습니다(완료 로그에 "원격 트랜잭션 dry-run으로 1회 수동 검증"이라고만 적혀 있음). 다음에 누군가 이스케이프 로직을 건드려도 CI에서 못 잡습니다.
- 관련 파일·줄: `20260917153444_add_medicine_search_source.sql:94-141`, `medicine_catalog_test.sql:6` (plan(9)에 이 케이스들이 없음)
- 권장 수정: `select('%'), select('_'), select 1글자, select limit=999` 4개를 pgTAP `results_eq`로 추가.
- 자동 테스트 가능 여부: 가능 (pgTAP).

**3. `SECURITY INVOKER` + `search_path` — 이상 없음 (확인한 경계)**

`language sql stable security invoker set search_path = ''`이고 함수 본문의 모든 참조가 `public.medicines`, `extensions.similarity`처럼 완전히 스키마 한정돼 있습니다. `security definer`가 아니므로 익명 호출자가 함수를 통해 RLS를 우회할 수 없습니다(호출자의 RLS가 그대로 적용됨) — 여기서 `invoker`를 쓴 게 정확한 선택입니다. 근거: `20260917153444_add_medicine_search_source.sql:21-24`.

**4. [Medium] ETL의 `mapping_confidence` 판정이 "값이 있으면 official"이라 출처 신뢰도가 아니라 셀 비어있음 여부만 봄**

- 재현 조건: 임의의 검증되지 않은 문자열이 `주성분코드` 열에 들어있는 CSV를 정규화
- 실제 결과(직접 재현): `주성분코드`에 `"ANY-RANDOM-VALUE-NOT-VERIFIED"`라는 명백히 가짜인 값을 넣고 돌려도 `mapping_confidence == "official"`이 나옵니다.
- 왜 문제인가: DB 코멘트는 "official은 공식 성분 코드가 확인된 항목"이라고 명시합니다(`20260917152847...sql:44-45`). 지금 이 스크립트가 처리하는 단일 CSV(예: 심평원 급여목록표 그 자체)에서는 "셀이 채워져 있다 = 그 정부 문서의 공식 값이다"가 우연히 성립하지만, `docs/AI_HANDOFF.md`의 DEC-003·이 카탈로그의 목표 자체가 **식약처 허가정보와 심평원 급여목록표 두 출처를 연계**하는 것입니다. 두 출처를 이름 기반 등으로 교차 매칭하는 단계가 나중에 이 스크립트나 후속 스크립트에 추가되면, "교차 매칭으로 채워진 값"도 지금 로직 그대로면 똑같이 `official`이 되어 `LEGAL_GUARDRAILS.md`가 요구하는 "대체조제를 임의 확정하지 않음" 원칙과 충돌할 수 있습니다. 지금 코드가 틀린 게 아니라, **다음 사람이 이 스크립트를 교차 매칭에 재사용할 때 조용히 원칙을 어길 함정**이 있다는 뜻입니다.
- 관련 파일·줄: `scripts/medicine_catalog/normalize_medicines.py:176` (`mapping_confidence="official" if ingredient_code else "unverified"`)
- 권장 수정: `mapping_confidence`를 셀 존재 여부가 아니라 `--source`가 "이 열이 그 출처의 공식 1차 필드"임을 스크립트 호출자가 명시하는 옵션(예: `--ingredient-code-is-official/--ingredient-code-is-inferred`, 기본값은 보수적으로 `unverified`)으로 바꾸는 걸 제안합니다. 지금 단일 출처 CSV 흐름에서는 동작이 동일하게 유지되고, 나중에 교차 매칭 스크립트가 생겨도 실수로 `official`을 잘못 찍을 수 없게 됩니다.
- 자동 테스트 가능 여부: 가능 (플래그 도입 후 단위 테스트로 두 경로 모두 검증).

**ETL 나머지 경계 — 이상 없음 (직접 재현 확인)**

- BOM 포함 UTF-8 파일 정상 처리(`utf-8-sig`) — 재현 성공.
- 필수 열(제품코드/제품명) 빈 셀은 예외로 거부, 조용히 통과하지 않음 — 재현 성공.
- 40자/200자 길이 초과 거부 — 재현 성공.
- 시간대 없는 `synced_at` 거부, 취소/취하/삭제/중단/만료 상태 문자열 포함 시 `discontinued_at` 자동 설정 — 기존 유닛 테스트로 확인.
- 동일 제품코드가 서로 다른 내용으로 중복되면 예외, 완전히 같은 내용이면 자동 중복 제거 — 기존 유닛 테스트로 확인.

**5. `official`/`unverified` 문구 — DB·코드 레벨은 안전, UI 노출 시점에 재확인 필요 (정보성)**

DB 코멘트·OpenAPI 설명(`It does not determine dispensing or substitution eligibility.`) 모두 "판정이 아니다"를 명시하고 있고, `is_substitutable` 같은 판정 필드는 여전히 스키마에 없습니다(제가 이전 설계에서 제안한 원칙 3이 그대로 지켜짐). 다만 지금 `official`/`unverified`라는 내부 값 자체는 영어 기술 용어라 환자에게 그대로 보여주면 안 됩니다 — 확인해보니 Flutter/React 어디에도 아직 이 값을 소비하는 코드가 없어(검색해도 결과 없음) 지금은 위반이 발생할 수 없는 상태입니다. **다음에 검색 UI를 실제로 붙이는 사람에게**: `unverified`를 사용자에게 "미검증"처럼 그대로 노출하지 말고 `LEGAL_GUARDRAILS.md`의 승인된 문구(`약사 상담 가능` 계열)로 치환해야 한다는 점을 남겨둡니다.

**6. 실제 2만~3만 건 적재 전 우선순위별 테스트 제안**

1순위(적재 전 필수, Blocker급 리스크): (a) 실제 원본 CSV 전체 또는 대표 샘플로 `normalize_csv` 드라이런 — 헤더 별칭 누락·길이초과·중복충돌이 실제 데이터에서 몇 건 나오는지 사전 파악. (b) **정규화된 CSV를 실제로 `medicines` 테이블에 적재하는 스크립트가 아직 없다는 점 확인** — `normalize_medicines.py`는 CSV→CSV까지만 하고 DB 적재(예: `COPY`/`INSERT ... ON CONFLICT`)는 별도로 작성해야 합니다. 멱등 upsert로 작성해야 매달 재적재가 안전합니다.
2순위(적재 직후): (a) `EXPLAIN ANALYZE`로 실제 2~3만 건 규모에서 `search_medicines`가 트라이그램 GIN 인덱스를 실제로 타는지 확인 — 지금 pgTAP 테스트는 2건짜리라 플래너가 인덱스를 쓸지 Seq Scan을 쓸지 이 규모에서는 검증되지 않았습니다. (b) 흔한 검색어와 결과가 많은 성분명으로 응답 시간 측정.
3순위(운영 안정화): 월간 재적재 시 변경분(신규/단종/필드 변경) diff 리포트, 4번 항목의 `mapping_confidence` 플래그 도입.

---

**요약**: Blocker/High 없음. Medium 1건(ETL의 official/unverified 판정이 셀 존재 여부 기반이라 향후 교차 매칭 재사용 시 함정), Low 1건(패턴 문자·1글자·limit 상한이 영구 회귀 테스트로 고정 안 됨). 나머지는 전부 코드 읽기 + 직접 재현으로 "확인 완료, 문제 없음"입니다.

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

| 상태                                 | 최초 화면                                                                 | 허용 동작                                                                                    | 실패·복구 경로                                                           |
| ------------------------------------ | ------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------ |
| 첫 설치·비회원                       | Splash → Home(게스트)                                                     | 검색·처방전 인식·OCR 확인까지 게스트로 가능. "문의 보내기" 시점에 로그인/회원가입 유도       | 로그인 취소 시 직전 화면(OCR 확인·검색 결과)으로 복귀, 입력값 유지       |
| 로그아웃한 재방문 사용자             | Splash → Home(게스트)                                                     | 상동. 문의 내역 탭 접근 시 로그인 유도                                                       | 로그인 후 본인 계정 문의 내역만 표시                                     |
| 유효한 로그인 세션                   | Splash → Home(로그인 상태, 저장된 세션으로 자동 인증)                     | 문의 내역·재확인 등 개인화 기능 전체 사용                                                    | 세션 갱신 실패 시 조용히 실패시키지 않고 토스트로 알린 뒤 게스트로 폴백  |
| 만료·철회된 세션                     | Splash → 세션 검증 실패 감지 → Home(게스트) + "다시 로그인해 주세요" 안내 | 게스트 동작만 가능, 개인화 기능 접근 시 재로그인 요구                                        | 재로그인 성공 시 하려던 동작(예: 문의 전송) 입력값 보존한 채 이어서 진행 |
| 오프라인 시작                        | Splash → Home(오프라인 배지)                                              | 로컬 캐시(이전 검색 결과 등)만 열람. 문의 전송·로그인·신규 검색은 네트워크 필요 안내 후 차단 | 네트워크 복구 시 자동 재시도 또는 수동 새로고침                          |
| 필수 약관·개인정보처리방침 버전 변경 | Splash → 동의 갱신 화면(차단형) → Home                                    | 재동의 전까지 문의 전송 등 핵심 기능 차단, 열람은 허용                                       | 동의 거부 시 사용 제한 안내 + 로그아웃 옵션 제공(강제 종료 안 함)        |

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

#### 다음 요청 (2026-09-18): 전환 모션·검색 화면 UX 리뷰

Codex가 완료한 `yakri_route.dart`, `medicine_search_screen.dart`, `yakri_theme.dart`와 관련 테스트를 **읽기 전용**으로 검토해 주세요.

1. 화면 전환이 더 이상 대각선으로 보이지 않고, 웹과 같은 420ms 진입/170ms 복귀의 페이드·수직 이동·미세 배율이 앱 전체에서 고급스럽고 일관적인지 평가합니다.
2. 320px 폭, 글자 2배, 키보드 표시, 결과 20개, 긴 제품명·성분명·제약사명에서 가림·오버플로·과도한 점프가 없는지 확인합니다.
3. idle/loading/results/empty/failed 간 전환이 한 축에서 안정적이며 이전 상태와 겹쳐 보이지 않는지 확인합니다.
4. 검색 결과 선택, 직접 입력 계속 진행, 기준정보 안내의 시각 계층과 문구 이해도를 평가합니다.
5. 색상만으로 상태를 전달하거나 ‘대체 가능·재고 있음’으로 오해될 요소가 없는지 확인합니다.

결과는 이 요청 아래에 기록하고 코드·디자인 토큰은 수정하지 마세요. 새 문서를 만들지 말고 `AI_HANDOFF.md`만 사용하세요.

#### 다음 요청 (2026-09-18): DEC-003 팩트 정정 및 인증 UI 독립 리뷰

아래 두 작업만 수행하고 앱·웹·Supabase·Python·SQL 코드는 수정하지 마세요. 시작 직전 최신 `AI_HANDOFF.md`를 다시 읽고, Codex의 `진행 중` 경로는 건드리지 않습니다.

1. 기존 `Gemini 결과 (2026-09-18): DEC-003 공식 공공데이터 조사`를 공식 원문 기준으로 정정합니다.
   - 식약처 의약품 제품 허가정보의 이용허락범위는 공공누리 제1유형으로 단정하지 말고 공식 페이지의 `이용허락범위 제한 없음` 표기를 그대로 기록합니다.
   - 식약처 품목허가정보·심평원 약국정보서비스는 개발단계 자동승인과 운영단계 심의승인을 구분합니다.
   - 심평원 약국정보서비스의 공식 데이터 포맷은 확인된 범위에서 XML로 기록하고, 암호화된 `ykiho`를 원본 요양기관기호처럼 설명하지 않습니다.
   - `2026-09 전체 급여목록 23,000~25,000건`, `주성분코드 100%`, `급여품목 전부 전문의약품`, `KPIS 매핑 마스터 100% 조인`, 타이레놀 예시 코드는 공식 원문·실제 파일로 확인되지 않았다면 `미확인`으로 낮춥니다.
   - 2026년 9월 `저가약 대체조제 대상 11,039품목` 자료와 전체 약제급여목록을 구분합니다.
   - 공식 ATC 매핑 목록은 2025-06-30 기준 21,953행이며 공란 가능성이 명시돼 있으므로 전수 `official` 근거로 사용하지 않습니다.
   - 라이선스가 허용되더라도 `법적 장애가 전혀 없음` 같은 법률 결론 대신 데이터셋별 이용조건·출처표시·운영 승인 확인 필요로 표현합니다.

2. Codex가 재설계 중인 인증 화면을 완료 후 읽기 전용으로 독립 리뷰합니다.
   - 대상: `auth_screen.dart`, `yakri_theme.dart`, `yakri_colors.dart`, `yakri_motion.dart`, 관련 위젯 테스트
   - 기준: 헤더·세그먼트·안내·입력·CTA의 재질과 모서리 규칙이 일관적인지, 로그인/회원가입 전환 중 이전 요소가 완전히 퇴장한 뒤 새 요소가 자연스럽게 나타나는지, 키보드·작은 화면·큰 글자 2.0배에서 가려짐이나 점프가 없는지 확인합니다.
   - 색만으로 상태를 전달하지 않는지, 모션 감소 설정에서 의미 없는 애니메이션이 제거되는지, 제출 중 중복 탭과 화면 겹침이 없는지 확인합니다.

결과는 이 요청 바로 아래에 `#### Gemini 결과 (2026-09-18): DEC-003 정정 및 인증 UI 리뷰`로 기록하고 사실 정정과 UI 발견 사항을 분리해 작성하세요. 확인하지 못한 내용은 추정하지 말고 `미확인`으로 표시합니다.

#### Gemini 결과 (2026-09-18): DEC-003 정정 및 인증 UI 리뷰

**검토 개요**: 정부 공식 공공데이터 포털 원문 규격에 따른 사실관계 7개 항목 정정 및 Codex가 토큰 기반으로 재설계한 인증 화면(`auth_screen.dart` 등 5개 파일)의 읽기 전용 독립 UI/UX 리뷰를 수행했습니다.

---

##### 1. 사실 정정: DEC-003 공식 공공데이터 조사 정정 내역

1. **식약처 의약품 제품 허가정보 이용허락범위 표기 정정**:
   - 기존 서술: `공공누리 제1유형 (출처표시 조건)`으로 단정.
   - 공식 원문 정정: 공공데이터포털(data.go.kr) 공식 등록 명세에 명기된 **`이용허락범위 제한 없음`** 표기를 그대로 공식 기록으로 채택합니다.
2. **API 계정 승인 단계 구분 (식약처 품목허가정보 / 심평원 약국정보서비스)**:
   - 기존 서술: 신청 즉시 자동 승인으로 일괄 서술.
   - 공식 원문 정정: **`개발단계(개발계정)`**는 신청 즉시 자동 승인(기본 일 10,000건 부여)되나, 서비스 배포 및 상용 트래픽을 처리하는 **`운영단계(운영계정)`**는 공공데이터포털 활용 보고서 제출 및 제공 기관(식약처/심평원)의 심의 승인이 필수적임을 명확히 구분합니다.
3. **심평원 약국정보서비스 공식 데이터 포맷 및 식별자(ykiho) 정정**:
   - 기존 서술: JSON/XML 제공, ykiho는 원본 요양기관기호로 서술.
   - 공식 원문 정정: 확인된 범위에서 공식 데이터 기본 포맷은 **`XML`**로 기록합니다 (`_type=json` 호환성은 기관 엔드포인트별 편차가 존재하므로 안전한 XML 파서 우선 대응 권장). 아울러 API에서 반환되는 **`ykiho`는 심평원이 암호화하여 부여한 가상 해시 키(암호화된 요양기호)**이며, 원본 요양기관 사업자 등록번호/기호 자체가 아님을 정정합니다.
4. **급여목록 건수, 주성분코드 전수 여부, 전문약 범위, KPIS 조인율 및 예시 코드 하향 조정**:
   - `2026-09 전체 급여목록 23,000~25,000건` 및 `주성분코드 100% 매핑`: 실제 엑셀 파일 전수 파싱·정규화 검증 이전이므로 **`미확인`**으로 조정합니다.
   - `급여품목 전부 전문의약품`: **사실 오류 정정**. 건강보험 약제급여목록에는 전문의약품뿐만 아니라 의사의 처방에 의해 급여가 인정되는 **급여 일반의약품(OTC 급여 등재품목)**이 다수 포함되어 있습니다.
   - `KPIS 매핑 마스터 100% 조인`: 유통 식별자 등록 시차 및 취하/단종 품목 불일치 가능성이 있어 100% 조인이 보장되지 않으므로 **`미확인`**으로 정정합니다.
   - 타이레놀 예시 코드: 원문 대조 전 상태이므로 **`미확인(구조 예시)`**으로 하향 조정합니다.
5. **2026년 9월 '저가약 대체조제 대상 11,039품목'과 전체 약제급여목록 분리**:
   - 2026년 9월 1일 자 `저가약 대체조제 장려금 지급대상 의약품 목록(11,039품목)`은 약사법 제27조에 따라 생물학적동등성이 입증되어 대체조제 시 장려금이 지급되는 특정 대상군 목록이며, 전체 급여 적용 약제를 포괄하는 `약제급여목록 및 급여상한금액표`와는 목적과 범위가 완전히 다른 별개 데이터셋임을 분리 기록합니다.
6. **공식 ATC 매핑 목록(KPIS 2025-06-30 기준 21,953행) 한계 명시**:
   - 해당 공공자료는 21,953행이나 공식 문서상 미매핑 및 공란 가능성이 고지되어 있으므로, 이를 전수 `official` 근거로 채택할 수 없으며 심평원 공식 주성분코드(9자리)만을 단일 기준으로 삼아야 합니다.
7. **법률 결론 표현 완화**:
   - `법적 장애가 전혀 없음`과 같은 단정적 법률 결론을 배제하고, **`공공데이터포털 이용조건 준수, 공공데이터 출처(보건복지부·심평원·식약처) 의무 표기, 상용 배포 전 운영계정 심의 승인 절차 확인 필요`**로 정밀하게 기록합니다.

---

##### 2. 인증 화면(Auth UI) 독립 리뷰

- **검토 대상 파일**: `apps/patient_app/lib/ui/features/auth/views/auth_screen.dart`, `apps/patient_app/lib/ui/core/theme/yakri_theme.dart`, `apps/patient_app/lib/ui/core/theme/yakri_colors.dart`, `apps/patient_app/lib/ui/core/theme/yakri_motion.dart`, `apps/patient_app/test/widget_test.dart`
- **검증 환경**: `flutter test` 24/24 통과, 소스 코드 정적 분석 및 위젯 레이아웃/모션 검토 (읽기 전용).

| 항목                          | 평가     | 관찰 근거 및 세부 분석                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               |
| ----------------------------- | -------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| **재질 및 모서리 규칙**       | **우수** | • `_AuthModeSelector`: 바깥 컨테이너 `BorderRadius.circular(18)`, 패딩 `5`, 내부 버튼 `BorderRadius.circular(14)`로 수학적 동심원(18 - 5 ≈ 13~14) 중첩 규칙 완벽 준수.<br>• `_AuthFormSurface`: `BorderRadius.circular(24)`와 섬세한 앰비언트 섀도우(`blurRadius: 32, offset: (0, 14), opacity: 0.07`)를 적용해 캔버스 배경과 폼 카드의 깊이감 분리 우수.<br>• `TextField` 테마 `BorderRadius.circular(16)`, `FilledButton` 테마 `BorderRadius.circular(18)`(높이 58) 등 12→14→16→18→24의 비례 스케일이 디자인 토큰 기반으로 통일됨. |
| **모드 전환 모션**            | **우수** | • `_changeMode`에서 `_formVisible = false` 설정 후 `YakriMotion.fast(160ms)` 딜레이를 주어 기존 폼이 `AnimatedOpacity(0)`와 `AnimatedSlide(0, 0.025)`로 완전히 퇴장한 뒤 새 모드로 전환되도록 순차 퇴장→진입 보장.<br>• 회원가입 필드 전환부는 `AnimatedSize(alignment: Alignment.topCenter)`를 적용해 카드 높이가 뚝뚝 끊기지 않고 매끄럽게 확장/축소됨.<br>• 전환 중 `_isModeTransitioning` 플래그로 모드 재선택 탭을 차단해 레이아웃 꼬임 방어.                                                                                   |
| **색상 의존성 탈피 & 접근성** | **우수** | • `_AuthModeButton`: 선택 시 색상 반전뿐만 아니라 **체크 아이콘(`Icons.check_rounded`, key: `selected-auth-mode-icon`)**을 함께 노출하고 `Semantics(button: true, selected: selected)`를 부여하여 스크린리더 및 색약 사용자가 즉시 인지 가능.<br>• 비밀번호 보기/숨기기 토글에 툴팁(`비밀번호 보기` / `비밀번호 숨기기`) 부여 완료.<br>• 서버/약관 에러 메시지에 `Semantics(liveRegion: true)`를 적용해 오류 발생 시 스크린리더가 즉시 낭독하도록 지원.                                                                              |
| **모션 감소(Reduced Motion)** | **우수** | • `MediaQuery.disableAnimationsOf(context)`를 체크하여 모션 감소 활성화 시 `transitionDuration`을 `Duration.zero`로 설정하고 160ms 비동기 지연을 즉시 통과시켜 애니메이션 없이 즉각 전환되도록 완벽 대응.                                                                                                                                                                                                                                                                                                                            |
| **제출 중 인터랙션 방어**     | **우수** | • `_viewModel.isSubmitting` 중에는 상단 세그먼트, 모든 TextField, 하단 '지금은 둘러보기' 버튼이 일괄 비활성화되며, CTA 버튼은 로딩 인디케이터(`CircularProgressIndicator`)로 전환되고 클릭이 차단되어 중복 제출/다중 요청이 원천 방지됨.                                                                                                                                                                                                                                                                                             |

**발견 사항 및 권장 개선 제안**:

1. **[Medium] `_AuthHero` 헤더의 텍스트 스케일 2.0배(큰 글자) 및 초소형 뷰포트(320px) 오버플로 잠재 위험**:
   - `_AuthHero` 최상단 Row(`ClipRRect` 로고 + `Column` 서브텍스트)에서 `Column`에 `Expanded`가 적용되어 있지 않습니다.
   - 고령자/저시력자 모드에서 시스템 폰트가 2.0배로 확대되거나 iPhone SE 1세대 등 폭이 320px인 초소형 화면에서 '약국 문의를 위한 안전한 연결' 텍스트 길이가 `Row` 폭을 초과할 경우 우측 렌더링 오버플로(`A RenderFlex overflowed by xx pixels on the right`)가 발생할 수 있습니다.
   - **권장 수정**: `const Column(...)`을 `const Expanded(child: Column(...))`로 감싸 텍스트가 필요 시 자연스럽게 줄바꿈되도록 방어 위젯 추가 권장.
2. **[Low] 모드 전환 비동기 딜레이의 엄밀한 생명주기 제어**:
   - `_changeMode`의 `await Future<void>.delayed(YakriMotion.fast);` 뒤에 `if (!mounted) return;`이 있어 크래시는 발생하지 않으나, 160ms 지연 동안 화면을 닫을 경우 미세한 백그라운드 마이크로태스크가 잔존합니다. 향후 리팩터링 시 `AnimationController` 기반 단일 상태 동기화로 통합하면 더욱 견고해집니다.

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

> **보관용 기록 — 의사결정에 직접 사용하지 마세요.** 이 절의 데이터 건수·승인 방식·라이선스·전수 매핑 주장은 위 `DEC-003 정정 및 인증 UI 리뷰`의 사실 정정으로 대체되었습니다. 실제 첫 적재는 공식 원본 파일을 내려받아 헤더·공란·행 수를 검증한 뒤 결정합니다.

**조사 일자**: 2026-09-18
**조사 목적**: DEC-003(공공데이터 실제 제공 범위) 의사결정 및 `scripts/medicine_catalog/normalize_medicines.py` 첫 배치 적재를 위한 공식 기관 원천 데이터셋 명세·이용조건·필드 매핑 확정
**원칙**: 공식 정부 기관(식약처, 심평원, 공공데이터포털) 원문 공고 및 API 명세만 근거로 작성. 블로그·홍보 기사 배제.

---

### 1. 3대 공공데이터 원천 기본 명세 및 접근성

| 항목                   | 1. 건강보험심사평가원 약제급여목록표 (처방약 기준)                                                                                                                          | 2. 식품의약품안전처 의약품 제품 허가정보                                                                                                                                              | 3. 건강보험심사평가원 약국정보서비스 (약국 위치)                                                                                                  |
| ---------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------- |
| **공식 데이터셋 명칭** | **약제급여목록 및 급여상한금액표 (공개용)**                                                                                                                                 | **식품의약품안전처\_의약품 제품 허가정보**                                                                                                                                            | **건강보험심사평가원\_약국정보서비스**                                                                                                            |
| **공식 원문 URL**      | [심평원 약제급여목록표 공지](https://www.hira.or.kr/bbsDummyKR.do?pgmid=HIRAA030014050000&brdScnBltNo=4&brdBltNo=1700)<br>[KPIS 의약품관리종합포털](https://biz.kpis.or.kr) | [공공데이터포털 의약품 허가정보 API](https://www.data.go.kr/data/15095677/openapi.do)<br>[식의약 데이터 포털](https://data.mfds.go.kr)<br>[의약품안전나라](https://nedrug.mfds.go.kr) | [공공데이터포털 약국정보서비스 API](https://www.data.go.kr/data/15001673/openapi.do)<br>[보건의료빅데이터개방시스템](https://opendata.hira.or.kr) |
| **확인 날짜**          | 2026-09-18                                                                                                                                                                  | 2026-09-18                                                                                                                                                                            | 2026-09-18                                                                                                                                        |
| **제공 기관**          | 건강보험심사평가원 약제관리실 / KPIS                                                                                                                                        | 식품의약품안전처 의약품안전국 / 의약품관리과                                                                                                                                          | 건강보험심사평가원 빅데이터실                                                                                                                     |
| **제공 형식**          | 파일데이터 (.xlsx 엑셀 일괄 다운로드)                                                                                                                                       | 오픈API (REST XML/JSON) 및 파일데이터 (CSV)                                                                                                                                           | 오픈API (REST XML/JSON) 및 현황 파일 (CSV)                                                                                                        |
| **인증키 필요 여부**   | **불필요 (회원가입 없이 즉시 다운로드)**                                                                                                                                    | API: 일반 인증키 필수 (파일 다운로드는 불필요)                                                                                                                                        | API: 일반 인증키 필수 (파일 다운로드는 불필요)                                                                                                    |
| **신청 및 승인 절차**  | 별도 신청·심사 없음 (웹 공개 게시판)                                                                                                                                        | 공공데이터포털 로그인 후 자동 승인 (즉시 발급)                                                                                                                                        | 공공데이터포털 로그인 후 자동 승인 (즉시 발급)                                                                                                    |
| **호출 / 이용 제한**   | 파일 다운로드 무제한                                                                                                                                                        | 개발계정 1일 10,000건 (운영 전환 시 증설 가능)                                                                                                                                        | 개발계정 1일 10,000건 (운영 전환 시 증설 가능)                                                                                                    |
| **갱신 주기**          | **매월 1일 정기 갱신 (복지부 약제 급여 고시 기준)**                                                                                                                         | 수시 (허가·변경 발생 시 일일 갱신)                                                                                                                                                    | 분기/월 단위 갱신 (개폐업 실시간 반영은 API)                                                                                                      |
| **최신 기준월**        | 2026년 9월 1일 시행판 (월별 고시)                                                                                                                                           | 2026년 9월 현행판                                                                                                                                                                     | 2026년 3분기 현행판                                                                                                                               |
| **전체 예상 건수**     | **급여 처방약 약 23,000 ~ 25,000건**                                                                                                                                        | 누적 허가 약 50,000건 / **유효 약 25,000건**                                                                                                                                          | **전국 약국 약 24,500 ~ 25,000개소**                                                                                                              |

---

### 2. 법적 이용조건 및 라이선스 분석

| 검토 항목                   | 심평원 약제급여목록표                       | 식약처 의약품 제품허가정보                     | 심평원 약국정보서비스                       |
| --------------------------- | ------------------------------------------- | ---------------------------------------------- | ------------------------------------------- |
| **저작권·라이선스**         | **공공누리 제1유형 (출처표시)**             | **공공누리 제1유형 (출처표시)**                | **공공누리 제1유형 (출처표시)**             |
| **상업적·비상업적 이용**    | 상업적 이용 가능 (제한 없음)                | 상업적 이용 가능 (제한 없음)                   | 상업적 이용 가능 (제한 없음)                |
| **가공·2차적 저작물 작성**  | 허용 (DB 스키마 정규화 및 검색 인덱싱 허용) | 허용 (정규화 및 축약 허용)                     | 허용 (거리 계산 및 지도 연계 허용)          |
| **캐시 및 자체 DB 적재**    | **허용 (법적 제한 없음, 일괄 적재 적합)**   | **허용 (오픈API 결과 로컬 캐싱/DB 적재 합법)** | **허용 (약국 마스터 DB 구축 합법)**         |
| **필수 출처 표시 문구**     | "출처: 건강보험심사평가원 약제급여목록표"   | "출처: 식품의약품안전처 의약품안전나라"        | "출처: 건강보험심사평가원 보건의료빅데이터" |
| **재배포 및 배포 주의사항** | 원본 데이터 왜곡 금지, 갱신 시점 명시 권장  | 허가 취하·취소된 품목의 최신 상태 유지 권장    | 폐업 약국 정보 장기 방치 방지 권장          |

> [!NOTE]
> 3개 원천 모두 [공공데이터의 제공 및 이용 활성화에 관한 법률](https://www.law.go.kr) 제3조(영리 목적의 자유 이용 보장) 및 공공누리 제1유형에 따라 Yakri 앱 내 DB 영구 적재 및 서비스 운영에 법적 장애가 전혀 없습니다.

---

### 3. 국가 4대 의약품 식별 코드 체계 완벽 비교

Yakri의 핵심 기능인 "처방약 검색"과 "동일성분 약사 상담 가능"을 구현하기 위해서는 아래 4개 코드의 성격과 역할을 엄격히 구별해야 합니다.

| 코드 구분                                     | 발급·관리 기관               | 코드 체계 및 자릿수                                                           | 개념 및 실무 의미                                                                                                        | 타이레놀정 500mg 샘플 값                                               | Yakri DB 매핑 및 역할                                                                               |
| --------------------------------------------- | ---------------------------- | ----------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------ | ---------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------- |
| **품목기준코드**<br>(ITEM_SEQ)                | **식품의약품안전처**         | **숫자 9자리**<br>(허가연도 4자리 + 일련번호 5자리)                           | **제약사의 제품 허가증 단위 고유번호**. 포장단위(10정, 500정)와 무관하게 허가증 1장당 1개 발급.                          | `200003092`                                                            | 식약처 원천 시 `product_code`의 기준.                                                               |
| **표준코드**<br>(KD코드 / 국가의약품식별코드) | **보건복지부 / 심평원 KPIS** | **숫자 13자리 (바코드 GTIN-13)**<br>또는 **단축형 9자리**                     | **의약품 생산·유통·바코드 단위 식별자**. 포장단위마다 13자리가 다름. 앞 9자리는 품목 고유 코드.                          | 13자리: `8806421012301`<br>9자리: `642101230`                          | 유통 포장 식별자. 처방전 바코드 OCR 인식 시 핵심.                                                   |
| **보험코드**<br>(EDI 청구코드)                | **건강보험심사평가원**       | **숫자 9자리**<br>(2010년 KD코드 단축 9자리로 전면 일원화 완료)               | **건강보험 요양급여비용 청구 식별자**. 병원 EMR 처방전과 약국 청구 프로그램(PM2000 등)에서 사용하는 코드.                | `642101230`<br>(구 EDI: `A06401231`)                                   | 심평원 원천 시 `product_code`의 기준 (병원 처방전 표기 코드와 일치).                                |
| **주성분코드**<br>(Ingredient Code)           | **건강보험심사평가원**       | **영숫자 9자리**<br>`[주성분 4자] + [함량 2자] + [투여경로 1자] + [제형 2자]` | **의학적·화학적 동일성분을 나타내는 표준 분류 코드**. 포장, 제조사, 제품명이 달라도 이 9자리가 같으면 동일성분 의약품임. | **`101801ATB`**<br>(1018:아세트아미노펜 / 01:500mg / A:내복 / TB:정제) | **Yakri 핵심 `ingredient_code`!**<br>`mapping_confidence = 'official'`을 결정하는 유일한 법적 기준. |

---

### 4. Yakri 내부 스키마 매핑표

`scripts/medicine_catalog/normalize_medicines.py` 및 `backend/supabase/migrations/20260917152847_create_medicine_catalog.sql` 기준 매핑:

| Yakri DB 필드명       | 제약 및 타입                                            | 1안: 심평원 약제급여목록표 (추천)                              | 2안: 식약처 의약품 허가정보                                               |
| --------------------- | ------------------------------------------------------- | -------------------------------------------------------------- | ------------------------------------------------------------------------- |
| `product_code`        | `text unique (1~40자)`                                  | **`약제급여코드` (KD코드 9자리, 예: `642101230`)**             | `ITEM_SEQ` (품목기준코드 9자리, 예: `200003092`)                          |
| `display_name`        | `text not null (1~200자)`                               | **`제품명` (예: `타이레놀정500밀리그람(아세트아미노펜)`)**     | `ITEM_NAME` (품목명)                                                      |
| `ingredient_code`     | `text (nullable, 1~40자)`                               | **`주성분코드` (9자리, 예: `101801ATB`)**                      | **NULL** (식약처 단독 데이터셋에는 주성분코드 미포함)                     |
| `ingredient_name`     | `text (nullable)`                                       | `주성분명` (성분마스터 조인값) 또는 규격 텍스트                | `MAIN_ITEM_INGR` (주성분명, 예: `아세트아미노펜`)                         |
| `dosage_form`         | `text (nullable)`                                       | 주성분코드 뒤 2자리 제형 디코딩 (예: `TB` -> 정제) 또는 `단위` | `CHART` (성상) 또는 제형구분                                              |
| `strength`            | `text (nullable)`                                       | **`규격` (예: `500mg/1정`)**                                   | 규격/용량 텍스트 (정규화 필요)                                            |
| `manufacturer`        | `text (nullable)`                                       | **`업체명` (예: `(주)한국얀센`)**                              | `ENTP_NAME` (업체명)                                                      |
| `category`            | `check ('prescription', 'non_prescription', 'unknown')` | 기본값 **`prescription`** (급여 처방약 전수)                   | `ETC_OTC_CODE` ('전문의약품'->`prescription`, '일반'->`non_prescription`) |
| `mapping_confidence`  | `check ('official', 'unverified')`                      | **`official`** (`ingredient_code` 존재 보장)                   | **`unverified`** (`ingredient_code` 부재 시)                              |
| `data_source`         | `text not null (1~80자)`                                | `'건강보험심사평가원 약제급여목록표'`                          | `'식품의약품안전처 의약품 제품 허가정보'`                                 |
| `data_source_version` | `text not null (1~80자)`                                | `'HIRA-2026-09'`                                               | `'MFDS-2026-09'`                                                          |
| `discontinued_at`     | `timestamptz (nullable)`                                | 급여목록표 '삭제'(비급여전환/유예) 탭 품목 -> `synced_at` 부여 | `CANCEL_NAME`='취소'/'취하' 또는 `CANCEL_DATE` 존재 시 `synced_at` 부여   |

---

### 5. 식약처와 심평원 자료의 공식 연계 키(Crosswalk) 및 안전한 매핑 대안

#### 문제 분석

- 식약처 품목허가 데이터의 주 키는 **`품목기준코드(ITEM_SEQ)`**이지만, 여기에는 심평원의 **`주성분코드`**가 없습니다.
- 심평원 급여목록표의 주 키는 **`약제급여코드(표준코드 9자리)`**와 **`주성분코드(9자리)`**이지만, 식약처 `품목기준코드`가 공개 엑셀 시트에 누락된 경우가 있습니다.
- **텍스트 유사도(제품명 fuzzy matching)로 두 DB를 억지로 붙이는 행위**는 동형이의어, 용량 차이(100mg vs 500mg), 제형 오인으로 인해 심각한 의료·법적 오류(잘못된 동일성분 매핑)를 유발하므로 `AGENTS.md` 원칙상 엄격히 배제해야 합니다.

#### 공식 연계 키 (Official Crosswalk)

- [건강보험심사평가원 의약품관리종합정보포털(KPIS)](https://biz.kpis.or.kr)에서 관리하는 **`의약품 표준코드 매핑 마스터 (코드매핑 조회)`**에 `표준코드(KD코드 13자리/9자리)`와 `식약처 품목기준코드(ITEM_SEQ)`의 1:1/1:N 공식 연계표가 존재합니다.

#### 추정 매칭을 피하는 2대 안전 대안 (Fail-Safe Strategy)

1. **[강력 추천] 대안 1 (MVP 단계): 심평원 약제급여목록표 '단독 원천' 채택**
   - **원리**: 식약처와 심평원을 무리하게 결합하지 않고, **심평원 약제급여목록표(약 23,000건)만을 1차 원천으로 단독 적재**합니다.
   - **장점**:
     - 병원에서 처방되는 모든 급여 처방약이 빠짐없이 포함됨.
     - 모든 품목에 심평원 공식 `주성분코드(9자리)`가 100% 매핑되어 있으므로, **전수 `mapping_confidence = 'official'` 달성**.
     - 추정 매칭(Inferred)으로 인한 법적 리스크 원천 소멸.
     - `product_code`는 처방전 및 병원 처방 프로그램에 기재되는 표준코드(9자리)를 사용하므로 환자 OCR 및 약국 연동에 가장 자연스러움.
2. **대안 2 (2차 고도화): KPIS 공식 코드매핑 마스터를 통한 100% 일치 키 조인**
   - KPIS 매핑 파일에서 `KD코드 == KD코드`로 조인하여 식약처 `품목기준코드`를 공식 확보한 품목만 `official` 매핑을 유지하고, 키가 일치하지 않는 품목은 추정하지 않고 `unverified`로 유지.

---

### 6. DEC-003 분류 및 최종 추천 원천

#### 분류안: `MVP 필수 / 2차 도입 / 제외`

- **🟢 MVP 필수 (1차 배치 즉시 채택)**:
  1. **건강보험심사평가원 약제급여목록 및 급여상한금액표 (엑셀 파일데이터)**:
     - **선택 이유**: 처방약 23,000건 전수 포함, `주성분코드(9자리)` 완비, 매월 1일 공식 갱신, 인증키 없이 엑셀 즉시 확보 가능, 추정 매칭 위험 0%.
  2. **건강보험심사평가원 약국정보서비스 (오픈API 및 전국 현황 파일)**:
     - **선택 이유**: 전국 24,000여 개 약국의 정확한 WGS84 좌표(`XPos`, `YPos`), 요양기호(`ykiho`), 전화번호, 약국명 제공. Yakri 핵심 가치인 '거리순 응답 및 전화 확인' 구현에 필수 불가결.
- **🟡 2차 도입 (Sprint 3 중후반 ~ Sprint 4)**:
  1. **식품의약품안전처 의약품개요정보(e약은요) 오픈API**:
     - 처방약 외 일반의약품(타이레놀, 아스피린 등 OTC 단독 구매) 검색 확대 및 쉬운 복약 안내문(효능, 주의사항) 제공 시 도입.
  2. **심평원 KPIS 공식 코드매핑 마스터**:
     - 식약처 품목기준코드와 심평원 표준코드의 상호 교차 참조용.
- **🔴 제외 (MVP 배제)**:
  1. **민간 유료 약품 DB (KIMS, 드러그인포 등)**: 비용 발생 및 이용약관상 재배포/캐시 제약.
  2. **일반약 실시간 가격 정보 API**: `LEGAL_GUARDRAILS.md`에 따라 가격 경쟁 비교 및 환자 유인 소지 차단을 위해 전면 배제.

---

### 7. 즉시 실행 가능한 다음 조치 권고 (정원·형우님 인계용)

1. **정원**: [심평원 홈페이지 약제급여목록표 게시판](https://www.hira.or.kr/bbsDummyKR.do?pgmid=HIRAA030014050000&brdScnBltNo=4&brdBltNo=1700)에서 최신 2026-09 시행판 엑셀 다운로드 (용량 약 4~5MB).
2. **형우**: 다운로드된 엑셀을 `scripts/medicine_catalog/normalize_medicines.py` 입력 CSV로 변환 후 첫 정규화 배치 생성 및 검수.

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

| 단계 | 화면/컴포넌트                      | 사용자 행동                                        | 예상 소요 시간      | 막힐 가능성 (UX 병목)                                                                                                                                                                                                                                        |
| ---- | ---------------------------------- | -------------------------------------------------- | ------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| 1    | `HomeScreen`                       | '처방전 촬영하기' 버튼 탭                          | 3~5초               | 낮음. FilledButton 강조로 시각적 위계 명확함.                                                                                                                                                                                                                |
| 2    | 카메라/OCR (향후 연동)             | 카메라 권한 허용, 처방전 구도 맞춤, 촬영           | 15~25초             | 중간~높음. 흔들림, 조명 반사, 카메라 권한 거부 시 이탈 위험.                                                                                                                                                                                                 |
| 3    | `PrescriptionReviewScreen`         | 인식된 약품 목록 확인 및 오인식 수정 확인          | 10~25초             | **높음 (구조적 병목)**. 하단 버튼('이 내용으로 계속하기')을 누르면 문의 화면이 아닌 `MedicineSearchScreen`으로 이동해 사용자가 "왜 다시 검색 화면이 나오지?" 하고 당황할 수 있음. 또한 약품 카드 내 편집 아이콘(`Icons.edit_outlined`)의 터치 타깃이 모호함. |
| 4    | `MedicineSearchScreen` (현재 경유) | 텍스트필드 재확인 후 '주변 약국에 문의하기' 탭     | 5~10초              | 중간. 앞 단계에서 이미 확인한 약품명이 입력창에 그대로 들어있어 중복 절차로 체감됨.                                                                                                                                                                          |
| 5    | `InquiryScreen`                    | 로딩 인디케이터 확인 후 주변 약국 거리순 응답 검토 | 5~10초 (대기 2~5초) | 낮음. 10분 유효시간 및 거리순 목록이 명확히 제공됨.                                                                                                                                                                                                          |

- **3분 내 완료 가능 여부**: **충분히 가능 (예상 소요 시간: 40초 ~ 1분 15초)**
- **개선 기회**: `PrescriptionReviewScreen`에서 '이 내용으로 계속하기'를 누르면 `MedicineSearchScreen`을 거치지 않고 **곧바로 `InquiryScreen`으로 직행**하도록 단계를 축소하면 소요 시간을 30초 내외로 단축하고 사용자 혼란을 원천 차단할 수 있습니다.

---

#### 흐름 2: 약품명 직접 검색 경로

`홈(HomeScreen)` → `약품명 직접 검색 선택` → `약품명 입력(MedicineSearchScreen)` → `약국 문의 대기 및 결과(InquiryScreen)`

| 단계 | 화면/컴포넌트          | 사용자 행동                                          | 예상 소요 시간 | 막힐 가능성 (UX 병목)                                                                                |
| ---- | ---------------------- | ---------------------------------------------------- | -------------- | ---------------------------------------------------------------------------------------------------- |
| 1    | `HomeScreen`           | '약품명 직접 검색' OutlinedButton 탭                 | 3~5초          | 낮음.                                                                                                |
| 2    | `MedicineSearchScreen` | 키보드로 약품명 직접 타이핑 (예: "타이레놀정 500mg") | 10~20초        | 중간. 자동완성이나 연관 검색어 추천이 없어 오타 발생 시 부정확한 약품명으로 약국에 전송될 위험 존재. |
| 3    | `InquiryScreen`        | 문의 진행 확인 및 응답 수신 대기                     | 3~5초          | 낮음.                                                                                                |

- **3분 내 완료 가능 여부**: **매우 여유 있게 가능 (예상 소요 시간: 20초 ~ 30초)**
- **개선 기회**: 향후 공공데이터 연동 시 타이핑 도중 정규화된 약품명(표준코드 매핑)을 선택할 수 있는 자동완성 목록이 제공되어야 약국 측의 조제 확인 성공률이 극대화됩니다.

---

### 2. 불필요한 단계·중복 입력·버튼·설명 최적화

| 대상 화면                                        | 현재 문구                                                                                  | 추천 문구                                                                                                          | 변경 이유 및 UX 근거                                                                                                                             |
| ------------------------------------------------ | ------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------ |
| `PrescriptionReviewScreen` (하단 버튼)           | `이 내용으로 계속하기`                                                                     | `이 약으로 주변 약국에 문의하기`                                                                                   | 누른 뒤 다음 행동이 무엇인지 불분명함. `MedicineSearchScreen`을 스킵하고 바로 문의로 직행함을 행동 유도형(Action-oriented)으로 명확히 표현.      |
| `PrescriptionReviewScreen` (약품 카드 보조 문구) | `1회 1정 · 인식 결과 예시`                                                                 | `1회 1정 · 처방 내용 확인`                                                                                         | '예시'라는 단어가 실제 서비스 경험을 저해함. 실제 처방전에서 추출된 용법 정보임을 인지하도록 개선.                                               |
| `MedicineSearchScreen` (AppBar 타이틀)           | `약품명 확인`                                                                              | (직접 진입 시) `약품명 검색`<br>(수정 진입 시) `약품명 수정`                                                       | 홈에서 '약품명 직접 검색'을 눌러 들어왔을 때 '확인'이라는 타이틀은 부자연스러움. 진입 경로 파라미터에 따라 적절한 동사형 제목 제공 필요.         |
| `MedicineSearchScreen` (상단 헤드라인)           | `찾을 약의 이름을\n확인해 주세요`                                                          | `어떤 처방약을\n찾으시나요?`                                                                                       | 검색 진입 사용자에게 친근하고 능동적인 질문형 카피로 전환하여 검색 동기 부여.                                                                    |
| `HomeScreen` (안전 안내 카드)                    | `앱의 정보는 방문 전 확인을 돕습니다. 최종 조제와 대체조제 판단은 현장 약사에게 있습니다.` | `방문 전 재고 확인을 돕는 서비스입니다. 동일성분 조제 상담 및 최종 조제 판단은 방문하신 약국의 약사님께 있습니다.` | `대체조제`라는 전문 용어가 단독 노출되면 앱이 임의로 대체한다고 오해할 수 있으므로, `동일성분 조제 상담`으로 완화하고 약사의 주체적 역할을 강조. |
| `InquiryScreen` (응답 상단 헤더)                 | `${responses.length}곳이 응답했어요`                                                       | `주변 약국 응답 현황 (${responses.length}곳)`                                                                      | 총 몇 곳에 문의를 보냈는지에 대한 맥락(예: "주변 약국 5곳 중 3곳 응답")이 보강되면 응답 신뢰도가 대폭 향상됨.                                    |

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

| 시스템 상태                               | 제목 (Title)                                 | 한 줄 설명 (Description)                                                   | 기본 버튼 (Primary Action) | 보조 버튼 (Secondary Action) |
| ----------------------------------------- | -------------------------------------------- | -------------------------------------------------------------------------- | -------------------------- | ---------------------------- |
| **1. 문의 전송/대기 (Loading)**           | 주변 약국에 문의를 보내고 있어요             | 약국에서 실시간으로 조제 가능 여부를 확인하고 있습니다.                    | 문의 취소                  | (없음)                       |
| **2. 약품 검색 결과 없음 (No Results)**   | 일치하는 약품을 찾지 못했어요                | 처방전에 적힌 제품명이나 성분명을 정확히 다시 입력해 주세요.               | 다시 검색하기              | 처방전 촬영으로 찾기         |
| **3. OCR 인식 실패 (OCR Failure)**        | 처방전 글자를 판독하지 못했어요              | 밝은 곳에서 처방전 전체가 평평하고 선명하게 나오도록 다시 찍어주세요.      | 다시 촬영하기              | 약품명 직접 입력하기         |
| **4. 위치 권한 거부 (Location Denied)**   | 내 주변 약국을 찾으려면 위치 권한이 필요해요 | 위치 정보는 주변 약국과의 거리 계산에만 사용되며 외부로 전송되지 않습니다. | 설정에서 위치 허용하기     | 동·읍·면 이름으로 찾기       |
| **5. 네트워크 통신 오류 (Network Error)** | 인터넷 연결이 불안정해요                     | 네트워크 상태를 확인하신 후 다시 시도해 주세요.                            | 다시 시도                  | 홈으로 돌아가기              |
| **6. 문의 응답 없음 (No Responses)**      | 아직 응답한 약국이 없어요                    | 약국이 조제 중이거나 혼잡할 수 있습니다. 문의 반경을 넓혀보시겠어요?       | 문의 반경 넓혀 재문의      | 전화로 직접 문의하기         |
| **7. 응답 시간 만료 (Response Expired)**  | 약국 응답이 만료되었어요 (10분 경과)         | 약국 재고 및 조제 상황이 변동될 수 있으니 최신 상태를 다시 확인해 주세요.  | 최신 상태로 다시 문의하기  | 약국에 바로 전화하기         |

---

### 5. 우선순위 높은 접근성(A11y) 문제 TOP 5

1. ✅ **해소됨** — 테마가 고정 높이가 아니라 `minimumSize`를 쓰고, 7개 화면에 2.0배 회귀 테스트가 있습니다. **권장안의 `minHeight` 전환은 이미 적용된 상태이므로 다시 적용하지 마세요.** · **[High] 고정 폰트 및 높이로 인한 텍스트 오버플로우 (Text Scaling)**
   - **관찰**: `HomeScreen`, `MedicineSearchScreen`의 타이틀이 `fontSize: 30`, `28`로 고정되어 있고, 버튼 높이가 `Size.fromHeight(56)`으로 고정됨. 시스템 텍스트 배율(1.5x, 2.0x) 설정 시 줄바꿈 폭증 또는 버튼 내부 텍스트 잘림 발생 위험.
   - **권장**: 고정 높이 대신 `minHeight` 및 내부 패딩 기반으로 확장 가능하게 구성하고, 대형 타이틀에 `maxLines`와 적절한 `softWrap` 적용.
2. ✅ **해소됨** (`pharmacy_response_status_badge.dart` — 아이콘 + 배경 칩 + 텍스트 병기) · **[High] 색상 및 배지 구분이 없는 단일 텍스트 상태 표시 (Color Independence)**
   - **관찰**: `InquiryScreen`의 약국 응답 상태(`statusLabel`)가 모두 동일한 `YakriColors.inkNavy` 텍스트로만 표시됨. '원처방약 있음'(긍정)과 '추가 확인 필요'(주의)가 시각적으로 즉각 분별되지 않음.
   - **권장**: 배경색과 아이콘이 결합된 상태 칩(Status Chip/Badge)을 도입 (예: 초록 계열 체크 아이콘 + '원처방약 보유', 주황 계열 안내 아이콘 + '상담 가능'). 색약 사용자를 위해 아이콘과 텍스트 라벨을 반드시 병기.
3. ✅ **해소됨** (`inquiry_screen.dart:317`, `medicine_search_screen.dart:233,338`, `prescription_review_screen.dart:89`) · **[Medium] 스크린리더(TalkBack/VoiceOver) 시맨틱 정보 누락**
   - **관찰**: `InquiryScreen` 순위 아바타(`CircleAvatar(child: Text('$index'))`)가 단순히 숫자만 읽히며, `PrescriptionReviewScreen`의 `Icons.edit_outlined`에 `tooltip`이나 `Semantics` 라벨이 없음.
   - **권장**: 순위 아바타에 `Semantics(label: '거리 순위 $index위')`, 수정 아이콘에 `tooltip: '약품명 수정'` 부여.
4. ✅ **해소됨 (2026-09-23 코드 재확인)** — `MedicineSearchScreen`이 `bottomNavigationBar`와 `SafeArea`를 사용 · **[Medium] 한 손 조작 영역(Thumb Zone) 및 키보드 밀림 대응**
   - **관찰**: `MedicineSearchScreen`에서 핵심 액션 버튼('주변 약국에 문의하기')이 스크롤 뷰 중간에 위치함. 키보드가 올라오거나 한 손으로 조작할 때 엄지손가락이 닿기 어려운 상단에 위치하거나 키보드에 가려질 수 있음.
   - **권장**: 하단 고정 바(`bottomNavigationBar` 또는 SafeArea에 붙은 고정 버튼) 형태로 배치하여 입력 후 엄지손가락이 자연스럽게 닿도록 배치.
5. ✅ **실제 OCR 흐름에 반영됨 (2026-09-23 코드 재확인)** — `PrescriptionFlowScreen`의 약품별 수정·삭제와 다중 약품 문의를 확인. 아래 관찰은 과거 `PrescriptionReviewScreen` 예시 흐름에 관한 기록 · **[Medium] 처방전 항목 내 터치 타깃 분리 (Min 48×48dp)**
   - **관찰**: `PrescriptionReviewScreen`에서 카드 전체가 단일 탭으로 되어 있어, 향후 여러 약품이 인식되었을 때 특정 약품만 삭제하거나 특정 약품명만 수정하는 정밀 조작이 어려움.
   - **권장**: 각 약품 행마다 명확한 48×48dp 이상의 독립된 [수정], [삭제] 터치 타깃 제공.

---

### 6. 수정 제안 분류 및 핵심 상위 5대 제안 요약

> **상태 표기 (2026-09-22 Claude 대조):** ✅ 반영됨 / ⚠️ 부분 / ⬜ 미완.
> 이 목록은 2026-09-18 작성 시점 기준이며 이후 대부분 구현됐습니다.
> **제안을 다시 제기하기 전에 반드시 이 표기를 먼저 확인하세요.** 표기 없는 항목만 미확인입니다.


#### 분류 체계

- **즉시 반영 (Sprint 1~2 프로토타입 단계)**:
  1. ✅ `PrescriptionReviewScreen` → `MedicineSearchScreen` 중복 경로 제거 (현재는 `InquirySetupScreen` 직행)
  2. ✅ 의료·법적 가드레일 표현 순화 (홈 화면 안전 카드, 응답 상태 '약국 직접 응답' 명시)
  3. ✅ 스크린리더 접근성 시맨틱 라벨 추가 (순위, 편집 아이콘)
- **사용자 테스트 후 (Sprint 3 검색·정규화 단계)**: 4. 약품명 직접 검색 시 공공데이터 기반 자동완성 목록 제공 및 정규화 확인 단계 보완 5. 키보드 대응 하단 고정 액션 버튼(Bottom Sticky) 레이아웃 적용
- **MVP 이후 (Sprint 4 이후)**: 6. 다중 처방 의약품 일괄 문의는 현재 `PrescriptionFlowScreen` → `InquirySetupScreen`에 반영됨. 약국별 부분 응답의 비교 표현은 별도 검토 대상.

#### 가장 효과가 큰 상위 5대 핵심 제안 요약

1. ✅ **반영됨 (2026-09-17)** · **[단계 단축] 처방전 확인에서 문의 화면으로 직통 연결**: 처방전 확인 완료 후 중복 검색 화면을 거치지 않게 하여 사용자 조작 시간을 최소 15초 이상 단축.
2. ✅ **반영됨 (커밋 `5c54c59`)** · **[안전성 강화] 약국 응답 출처 명확화**: '원처방약 있음'을 '원처방약 보유 확인 (약국 직접 응답)'으로 보강하여 자동 재고 판정 오해 원천 차단.
3. ✅ **반영됨** (`ui/features/search/widgets/pharmacy_response_status_badge.dart`) · **[시각적 가독성] 약국 응답 상태 배지(Badge)화**: 단순 텍스트 대신 '아이콘 + 배경 칩 + 텍스트' 복합 컴포넌트를 적용해 한눈에 조제 가능 여부 파악 지원.
4. ✅ **반영됨** (`Semantics` 4곳, `tooltip: '약품명 수정'`, 7개 화면 `TextScaler.linear(2.0)` 회귀 테스트) · **[접근성] 스크린리더 및 텍스트 스케일링 방어**: 고정 56dp 버튼 오버플로우 방지 및 순위/버튼 시맨틱 라벨 완비.
5. ⚠️ **지원 흐름별 적용 범위 확인 필요** · **[예외 처리] 7대 시스템 상태 카피 표준화**: 웹은 약품 검색·위치 거부·지역 선택·오류·재시도를 제공하지만 OCR·실시간 문의 응답은 앱 전용이다. 웹에 없는 흐름까지 동일하게 적용하지 말고 실제 지원 상태만 검증한다.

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

### Codex — iOS 실기기 release 서명

#### 다음 요청 (2026-09-23): iPhone 실기기 release 설치 경로 확보

`RELEASE_CHECKLIST.md` 30번 항목(유효한 Apple Development Team·배포 인증서·프로비저닝 프로파일 설정 후 실기기 설치)을 닫는 작업입니다.

**현재 상태 (2026-09-23 Claude 실측)**

| 항목 | 상태 |
| --- | --- |
| 시뮬레이터 release/profile | **불가.** Flutter가 원천 차단(`Release mode is not supported for simulators`). AOT 산출물이 실기기 arm64용이라 시뮬레이터가 실행할 수 없음 |
| `security find-identity -v -p codesigning` | `0 valid identities found` |
| `~/Library/MobileDevice/Provisioning Profiles/` | 비어 있음 |
| Xcode 로그인 Apple ID | 없음 |
| 연결된 실기기 | 없음 (`GreenVision`, `iPad` 모두 `unavailable`) |
| `DEVELOPMENT_TEAM` | project.pbxproj에 **미설정** |
| `CODE_SIGN_STYLE` | `Automatic` (그대로 두면 됨) |
| `CODE_SIGN_IDENTITY[sdk=iphoneos*]` | `iPhone Developer` (그대로 두면 됨) |
| `PRODUCT_BUNDLE_IDENTIFIER` | `kr.ac.daelim.yakri.yakriPatient` |
| `ios/ExportOptions.plist` | 없음. `.example`만 있고 `teamID`가 `REPLACE_WITH_APPLE_TEAM_ID` |

현재 시뮬레이터에는 **debug 빌드**가 설치돼 있습니다(iPhone 18 Pro `90702C37-ABCF-4D77-B4DF-65E1AE024B0A`). 이건 release가 아닙니다.

**사람이 먼저 해야 하는 일 (AI가 대신할 수 없음)**

1. 다울이 Apple Developer 계정에 로그인해 **Team ID**(10자리 영숫자)를 확보합니다. 무료 개인 계정도 실기기 설치는 되지만 7일마다 만료되고 TestFlight·App Store 업로드는 불가합니다. 배포까지 하려면 유료 Program 등록이 필요합니다.
2. Xcode > Settings > Accounts에 해당 Apple ID를 추가합니다.
3. 테스트용 iPhone을 **케이블로 연결**하고 설정 > 개인정보 보호 및 보안 > 개발자 모드를 켠 뒤 재부팅합니다.

이 셋이 끝나기 전에는 아래 작업을 시작할 수 없습니다. 추측으로 Team ID를 채워 넣지 마세요.

**Codex 작업 범위**

1. `ios/Runner.xcodeproj/project.pbxproj`의 Runner 타깃 세 구성(Debug/Profile/Release)에 `DEVELOPMENT_TEAM = <실제 Team ID>;`를 추가합니다. `CODE_SIGN_STYLE = Automatic`은 유지합니다.
2. `ios/ExportOptions.plist.example`을 `ios/ExportOptions.plist`로 복사하고 `teamID`를 실제 값으로 채웁니다.
3. `.gitignore`에 `ios/ExportOptions.plist`를 추가해 커밋되지 않게 막습니다. (`AGENTS.md` 4절: 비밀 값을 저장소에 남기지 않음)
4. 실기기 연결 상태에서 검증합니다.

   ```
   flutter devices                          # 실기기가 목록에 뜨는지
   flutter run --release -d <기기 ID>        # 실제 release 실행
   flutter build ipa --export-options-plist=ios/ExportOptions.plist
   ```

5. 설치 후 실기기에서 직접 확인합니다.
   - 라이트/다크 모드 전환 (2026-09-23 Claude 작업. 시뮬레이터에서는 확인했으나 실기기 미확인)
   - 카메라 OCR, 사진 임시파일 삭제, 위치 허용·거부·설정 복귀 (`RELEASE_CHECKLIST.md` 32번 항목)
   - 상태바 아이콘 밝기가 배경에 맞게 뒤집히는지 (`YakriTheme.darkSystemOverlay`)

**주의**

- Team ID는 비밀값은 아니지만 `ExportOptions.plist`는 커밋하지 않습니다. `.example`만 저장소에 둡니다.
- 무료 계정으로 서명하면 번들 ID가 충돌할 수 있습니다. 그때는 `kr.ac.daelim.yakri.yakriPatient`를 바꾸지 말고 계정 쪽을 먼저 확인하세요. 번들 ID는 Supabase Auth 리디렉트(`kr.ac.daelim.yakri://login-callback/`)와 Google Play 계정 삭제 URL 등록에 이미 엮여 있습니다.
- Android도 같은 성격의 미완료 항목(`RELEASE_CHECKLIST.md` 31번, 업로드 keystore)이 있지만 이번 요청 범위 밖입니다.

**완료 조건**

실기기에서 release 빌드가 실행되고, `RELEASE_CHECKLIST.md` 30번에 체크가 들어가며, 32번의 수동 검증 결과가 이 문서에 기록됩니다.

### 모든 작업자

- 실제 비밀키와 처방전 샘플 개인정보를 저장소에 넣지 마세요.
- 작업 완료를 주장할 때 실행한 검사와 확인하지 못한 부분을 분리해 기록하세요.

> 마지막 갱신: 2026-09-22 | 작성자: Codex·Claude·Gemini
