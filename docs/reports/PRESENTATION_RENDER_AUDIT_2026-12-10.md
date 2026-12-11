# 발표 및 Render 배포 준비도 점검 — 2026-12-10

## 점검 대상과 판단

- GitHub `daoulee/yakri`의 원격 기본 브랜치 `main`, 커밋 `3ca0004adeeaa4f09b0428003c459a5cc6bf20bb`(PR #11 병합)을 별도 임시 clone에서 검사했다.
- 기존 작업 폴더는 `혜연` 브랜치의 오래된 기준 코드와 미커밋 UX 변경을 포함한다. 이 폴더의 소스를 원격 최신 코드로 덮어쓰지 않았다. 이 보고서는 **원격 main**에 대한 결과다.
- **합성 데이터로 핵심 기능을 보여주는 발표는 가능하다.** 브라우저에서 문의 발행 → 단말기 수신 → 수동 응답 → 환자 화면 반영을 직접 확인했다.
- **실서비스 전체 구현·출시 완료로 발표할 근거는 부족하다.** 실제 약국 재고/POS 연결, 현장 사용 효과, 실물 기기·최신 운영 서버 검증은 별도다. 현재 미완료 조건은 원격 main의 `docs/RELEASE_CHECKLIST.md`와 교수님 보고서를 따른다.
- **Render 배포 구성은 이미 준비되어 있다.** 다만 실제 Render 계정의 배포 성공·공개 URL 왕복은 이번에 확인하지 못했다. 연결 도구가 `USER_NOT_LOGGED_IN`을 반환했고 서비스 생성·변경·배포는 하지 않았다.

## 직접 실행한 검사

환경: Windows, Node 24.19.0, npm 11.17.0, Flutter 3.47.7 / Dart 3.13.5. Render 스크립트는 Flutter 3.50.1을 설치하므로 동일 SDK/Linux 환경의 전체 빌드 재현과 구분한다.

| 대상 | 이번 결과 | 해석 |
| --- | --- | --- |
| 포털 의존성 설치 | `npm ci` 성공 | 새 clone의 lockfile로 설치 |
| 포털 타입 검사 | 통과 | `npm run typecheck` |
| 포털 기본 테스트 | 45개 파일/279개 테스트 통과, 1개 파일 로딩 실패 | Windows Vite 파일 경로 문제로 전체 성공은 아님 |
| 실패 파일 원인 확인 | 검사본의 임시 Vite 설정에서 경로만 `fileURLToPath`로 변환하자 8개 통과 | 원격 소스는 수정하지 않음. 원래 설정의 문제는 남아 있음 |
| 포털 배포 빌드 | 성공 | 기본 빌드와 `VITE_YAKRI_FLUTTER_PREVIEWS=true` 빌드 각각 성공 |
| 환자 Flutter 포맷 | 293개 파일, 변경 0 | `lib test` 범위 |
| 환자 Flutter 분석 | 오류/경고 없음, info 3개 | CI의 `--no-fatal-infos` 기준. 엄격한 무지적 상태는 아님 |
| 환자 Flutter 테스트 | 472개 통과 | 합성 시연 왕복·초기화·390px 레이아웃 테스트 포함 |
| 별도 약국 POS Flutter | 포맷 6개/변경 0, 분석 통과, 테스트 5개 통과 | Render의 `/terminal/`은 이 패키지가 아니라 환자 앱의 별도 tool 진입점임 |
| Flutter Web 산출물 | 환자 `/app/`, 단말기 `/terminal/`, 합성 `/synthetic/` 모두 컴파일 성공 | 실제 공개 연결값을 주입하지 않은 컴파일 검사. 서버 기능 성공을 의미하지 않음 |
| 재고 판정/커넥터 Node | 8개 통과 | 로컬 규칙 및 게이트웨이 검사 |
| 교수님 비교 도구 Python | 3개 통과 | 실제 비교 실험의 실행·효과 입증과 별개 |
| OCR 품질 도구 Python | 7개 통과 | 실제 OCR 정확도 수치가 아님 |
| 의약품 적재 도구 Python | 30개 중 28개 통과, 실패 1/오류 1 | Windows의 POSIX 0600 파일 권한 차이. 발표 웹 빌드와 별개 |
| Render 빌드 스크립트 구문 | Git Bash `bash -n` 통과 | Linux에서 전체 스크립트를 실행한 것은 아님 |

DB 마이그레이션/pgTAP, Deno 전체 테스트, GitHub Actions 최신 실행 상태, 운영 Supabase 계정 왕복, iOS/Android 실물 및 Safari는 이번에 실행하지 않았다. 과거 보고서의 통과 수치를 이번 결과에 합산하지 않는다.

## 브라우저에서 확인한 발표 흐름

내장 브라우저, 로컬 production 포털에 합성 Flutter 산출물을 결합하고 1440×1000 발표 화면에서 검사했다.

1. `#/demo` → **합성 데이터 시연** → **발표용 전체화면**.
2. 환자 앱에서 타이레놀 시연 품목과 합성 약국을 확인하고 **문의 보내기**.
3. 약국 단말기에서 같은 문의 `시연-1` 확인 → **문의 수신 확인**.
4. **보유 확인**을 수동 선택 → **사용자에게 응답 보내기**.
5. 환자 앱에서 응답 내용·응답 시각·유효 시각 확인.
6. **응답 만료 미리보기** 후 `응답 만료 · 재확인 필요` 확인.
7. **동시 시연**의 휴대폰/단말기 배치 확인 → **시연 초기화** 후 최초 문의 화면 복귀.
8. 전체화면 종료 확인.

초기 Flutter 로딩 때 Service Worker의 4초 준비 시간 경고가 있었으나 이후 정상 표시됐다. 무중단·완전 오프라인 보장으로 해석하지 않는다. 발표 전에 같은 PC·네트워크에서 페이지를 미리 열어 두는 편이 좋다.

## 발표 전에 알아야 할 제한과 발견 사항

| 우선순위 | 발견 내용 | 발표/배포에 미치는 영향 |
| --- | --- | --- |
| 발표 전 필수 | 합성 Flutter 검색 카탈로그는 타이레놀 **1품목**이다 | 임의 약품·다품목 검색 시연으로 구성하지 않는다. 합성 세션은 메모리 상태라 새로고침/초기화하면 사라지며 서로 다른 기기의 서버 왕복을 증명하지 않는다 |
| 발표 전 필수 | Render 빌드는 Supabase URL·공개 키를 필수로 검사한다 | 합성 시연만 사용할 계획이어도 두 값이 없으면 빌드가 초반에 실패한다. 발표용 Supabase 프로젝트의 공개 연결값을 설정한다 |
| 발표 전 필수 | Flutter Web에서 처방전 OCR Repository가 `null`이다 | Render 브라우저에서 처방전 촬영 OCR까지 시연할 수 있다고 안내하지 않는다. OCR은 별도 네이티브 앱 시연/촬영 자료로 준비한다 |
| 서버 모드 사용 시 필수 | 환자/담당자 인증 메일 복귀 URL이 Cloudflare 주소에 고정되어 있다 | Render에서 신규 가입/인증을 시연하면 기존 사이트로 이동한다. Render 도메인에 맞춘 코드와 Supabase 허용 URL 정비 또는 미리 인증한 QA 계정 준비가 필요하다 |
| 서버 모드 사용 시 필수 | Render 빌드가 선택하는 기본 모드는 **서버 연동 앱**이다 | 합성 발표는 발표 시작 전 합성 모드로 전환해야 한다. 환자/단말 서버 모드에는 별도 QA 계정과 승인된 QA 약국이 필요하다 |
| 품질 보완 | Vite의 `.pathname`은 Windows에서 `/C:/...` 경로가 된다 | CSV fixture 로딩이 차단되어 기본 웹 테스트 전체 통과를 재현하지 못했다. Render Linux 실패의 직접 증거는 아니다 |
| 품질 보완 | 웹 `format`/`lint` 스크립트가 없고 환자 앱 info 3개가 남아 있다 | 프로젝트의 전체 품질 완료 기준을 모두 충족했다고 표시하지 않는다 |

구체 근거:

- [Render 설정](https://github.com/daoulee/yakri/blob/3ca0004adeeaa4f09b0428003c459a5cc6bf20bb/render.yaml)
- [통합 빌드 스크립트](https://github.com/daoulee/yakri/blob/3ca0004adeeaa4f09b0428003c459a5cc6bf20bb/scripts/build-render-web.sh#L24)
- [시연 기본 모드](https://github.com/daoulee/yakri/blob/3ca0004adeeaa4f09b0428003c459a5cc6bf20bb/apps/pharmacy_portal/src/pages/DemoShowcasePage.tsx#L392)
- [합성 카탈로그](https://github.com/daoulee/yakri/blob/3ca0004adeeaa4f09b0428003c459a5cc6bf20bb/apps/patient_app/tool/synthetic_showcase/demo_repository.dart#L28)
- [웹 OCR 비활성](https://github.com/daoulee/yakri/blob/3ca0004adeeaa4f09b0428003c459a5cc6bf20bb/apps/patient_app/lib/main.dart#L109)
- [인증 메일 복귀 URL](https://github.com/daoulee/yakri/blob/3ca0004adeeaa4f09b0428003c459a5cc6bf20bb/apps/pharmacy_portal/src/features/patient/authCallback.ts#L3)
- [Windows 경로 설정](https://github.com/daoulee/yakri/blob/3ca0004adeeaa4f09b0428003c459a5cc6bf20bb/apps/pharmacy_portal/vite.config.ts#L8)

## 사용자가 Render에 올리는 방법

기존 [Blueprint](https://dashboard.render.com/blueprint/new?repo=https://github.com/daoulee/yakri)에서 GitHub 접근을 연결하고 **main** 브랜치의 저장소 루트 `render.yaml`을 사용한다. 비공개 저장소라면 Render GitHub 연동에서 해당 저장소의 접근을 허용해야 한다.

| 설정 | 값 |
| --- | --- |
| 서비스 종류 | Static Site (`type: web`, `runtime: static`) |
| 브랜치 | `main` — 검사 커밋 `3ca0004` |
| Root Directory | 저장소 루트 `.` |
| Build Command | `bash scripts/build-render-web.sh` |
| Publish Directory | `apps/pharmacy_portal/dist` |
| Node | Blueprint의 `NODE_VERSION=24` |
| 환경 변수 | `VITE_SUPABASE_URL`, `VITE_SUPABASE_PUBLISHABLE_KEY` |

`apps/pharmacy_portal`만 루트로 잡고 `npm run build`만 실행하면 통합 Flutter 시연 산출물은 만들어지지 않는다. 저장소 루트의 스크립트를 사용한다. 서버 secret/service-role 키를 넣지 않는다. 현재 백엔드는 Supabase이므로 이 프런트엔드 배포만으로 DB·Edge Function·약국 권한이 신규 생성되지 않는다.

배포가 `Live`가 된 뒤 발급된 주소에서 다음 경로를 확인한다.

- `/#/demo`: 합성 시연 선택 → 전체화면 → 위 8단계 리허설.
- `/synthetic/index.html`: 합성 Flutter 앱 로딩.
- `/app/`: 서버 연결 환자 앱. 실제 QA 계정으로 확인해야 한다.
- `/terminal/`: 단말기. 상단 담당자 로그인과 승인된 약국의 업무 진입 확인이 필요하다.

같은 발표 PC·프로젝터에서 글자 크기, 문의 왕복, 응답 만료, 초기화를 한 번 더 확인하고 짧은 시연 영상도 준비한다. 발표에서는 “합성 데이터로 환자–약국 문의 흐름을 구현·검증했다”라고 설명할 수 있다. 실재고 연동·실제 약사의 업무 경감·실서비스 출시 완료는 이번 검사로 입증되지 않았다.

## 공식 배포 문서 대조와 미확인 범위

2026-12-10 Render 공식 Markdown 문서를 직접 읽었다: [Static Sites](https://render.com/docs/static-sites), [Monorepo](https://render.com/docs/monorepo-support), [Node 버전](https://render.com/docs/node-version), [Blueprint 명세](https://render.com/docs/blueprint-spec). Static Site, rootDir 기준 build/publish 경로, 공개 키 수동 입력 구성이 문서와 맞는다. `pullRequestPreviewsEnabled`는 지원되는 구식 필드이며 즉시 실패 원인으로 보지 않았다.

Render CLI가 없어 `render blueprints validate`는 실행하지 못했다. Render 계정/공개 URL, Linux·Flutter 3.50.1 전체 빌드, 실제 Supabase 데이터·마이그레이션 적용 상태는 미확인이다. 기존 Cloudflare 주소의 HTTP 조회도 403으로 확인이 제한되었으므로 현재 운영 상태를 판단하지 않았다.

## 변경과 인계

- 제품 소스 변경·커밋·푸시·서비스 배포 없음. 로컬 문서 2개(이 보고서, `docs/AI_HANDOFF.md`)만 기록했다.
- 검사 clone에서 생성된 의존성·빌드 산출물과 임시 경로 진단 설정은 원격 저장소에 반영하지 않았다.
- 다음 담당자: 사용자/배포 담당자. Render 배포 후 공개 URL에서 합성 리허설을 수행하고, 서버 모드는 별도 두 계정 QA로 검증한다.
