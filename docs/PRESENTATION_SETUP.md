# 혜연 브랜치 발표 실행·Render 배포

현재 구현/검증 범위는 [12-11 결과](reports/MOCKUP_WORKFLOW_IMPLEMENTATION_2026-12-11.md)에 있다. **합성 발표와 기존 서버 업무는 별도 환경**이다. 새 UI의 주문·서명·촬영·푸시는 체험이며 실제 PG·배송사·서명 제출·OS 푸시를 대신하지 않는다.

## 로컬 실행

저장소 루트에서 실행한다.

```powershell
npm ci --prefix apps/pharmacy_portal
npm run --prefix apps/pharmacy_portal dev -- --host 127.0.0.1
```

브라우저에서 `http://127.0.0.1:4173/#/demo`를 연다. 전체 목업 동시 시연과 환자/단말 단독 표시, 전체화면, 응답 만료, 초기화를 제공한다. `/app/index.html?session=rehearsal`과 `/terminal/index.html?session=rehearsal`을 같은 브라우저에서 열어도 연결된다. 서로 다른 브라우저·기기는 합성 저장소를 공유하지 않는다.

`서버 연결`은 로컬과 Render에서 같은 앱형 웹 화면을 연다. 환자는 `/?presentation=live#/web?view=patient`에서 로그인·약품 검색·약국 문의를 이용하고, 하단 메뉴로 내 문의·계정 설정으로 이동한다. 담당자는 `/terminal/index.html?mode=server`에서 로그인한다. 로그인 전·권한 만료·로그아웃 후에는 전용 진입 화면만 보이며 예시 문의·재고로 전환하지 않는다. 상위 시연 페이지의 라이트/다크 테마를 두 화면에 함께 적용하고, 환경·기기 전환 중에는 로그인과 입력 상태를 유지한다.

환자는 기존 Supabase SDK 세션을, 단말기는 메모리 전용 세션을 사용해 서로 다른 계정으로 동시에 시연할 수 있다. 두 계정을 같은 브라우저의 기존 React 환자/담당자 포털에 각각 로그인하면 SDK 저장소를 공유하므로 이 동시 시연 경로를 사용한다. 별도 Flutter Web `/live-app/`, `/live-terminal/`도 Render 전체 빌드에 유지하며 직접 접속할 수 있다. `npm run dev`만으로 Flutter 산출물이 생성되지는 않는다.

## 발표 순서

1. 초기화 후 환자 화면에서 건너뛰기 → 복용약 또는 검색 → 반경·약국 선택 → 복수 문의 전송.
2. 단말에서 업무 약국을 선택하고 문의 상세를 연다. 모든 품목에 직접 응답을 고르고 유효시간·안내 문구를 선택해 전송한다. 환자 화면의 응답을 확인한다. 연장·철회·재응답 및 상단 응답 만료를 확인한다.
3. 단말 문의 받기를 30/60분 또는 수동 재개까지 멈춘다. 새 문의가 차단되고 기존 문의는 남는 것을 확인한다.
4. 파일 올리기에서 샘플 또는 실제 합성 XLSX/CSV를 선택한다. 시트·개인정보 제외·열 매핑을 확인한다. 중복/단위/함량·전체 이름/시각 오류를 검토하고 확인란을 선택한 뒤 반영한다. 재고 조회·사유 보정·되돌리기를 확인한다. 이후 보정한 품목은 되돌리기가 덮어쓰지 않는다.
5. 환자 화면의 상황별 상품에서 비의약품 선택 → 수량/약국/수령 방식 → 주문서 → 모의 결제 → 주문 상태·취소/배달 상태를 시연한다. 일반의약품은 문의만 제공한다.
6. 복수 단골·대표 약국, 알림 4범주, 테마·글자·언어, 동의 기록·로컬 삭제와 단말 설정을 확인한다. 소리·진동·화면 유지 효과는 기기·브라우저 지원과 첫 사용자 동작에 따른다.

## 기존 서버 준비

공개 클라이언트 설정은 `apps/pharmacy_portal/.env.local` 또는 빌드 환경변수 `VITE_SUPABASE_URL`, `VITE_SUPABASE_PUBLISHABLE_KEY`로 제공한다. 값은 기존 프로젝트의 HTTPS URL과 publishable/anon 키만 쓴다. 서버 비밀키는 넣지 않는다. 생성 스크립트는 공개 설정만 HTML에 넣고 비밀키를 거부한다.

서버 담당자가 다음 migration을 기존 적용 이력과 대조한 뒤 적용해야 새 단말 기능을 사용할 수 있다.

`backend/supabase/migrations/20261210100000_terminal_workflow.sql`

이는 기존 `demo_inquiries`, 재고 테이블과 승인/소속 검사 함수를 확장한다. 운영 적용 전 백업/기존 migration 상태를 확인한다. 이 작업에서 원격 적용은 하지 않았다. 적용 후 승인된 QA 담당자로 단말의 서버 연결에 로그인하고, QA 환자와 문의 생성→접수→수동 응답→환자 조회, 만료·철회·접수 중지, 재고 반영·충돌·되돌리기를 확인한다. 일반 계정·다른 약국 접근이 거부되는지도 확인한다. 실서버 설정의 약국 정보/직원 승인은 기존 관리 화면을 사용한다.

실제 로그인 토큰은 단말 어댑터의 메모리에만 있다. 창을 다시 열면 다시 로그인한다. 공개 키만으로 권한이 생기지 않는다. 원격 권한·설정이 없거나 새 RPC가 미배포면 오류를 표시한다.

## Render

시연 페이지는 현재 앱의 심볼·Pretendard·라이트/다크 토큰을 쓰는 전용 화면이다. `서비스 체험`에서 환자/단말을 조작하고 `서버 연결`에서 실제 계정을 사용한다. 환경이나 화면을 바꿔도 열린 iframe을 유지한다. `이용 흐름`은 원본 설계 참고 문서다. 전체화면·응답 만료·체험 초기화 도구도 제공한다.

개인 저장소는 `https://github.com/HYcho13/Yakri`이며 같은 `혜연` 브랜치로 반영한다. 개인 저장소를 Render에 연결할 때도 브랜치는 `혜연`, 빌드 설정은 이 문서와 동일하게 선택한다. 기존 개인 `main`의 별도 이력은 유지한다.

`render.yaml`은 `혜연` 브랜치, 루트 디렉터리 `.`, 빌드 `bash scripts/build-render-web.sh`, 게시 경로 `apps/pharmacy_portal/dist`를 지정한다. Flutter 3.50.1과 Node 24를 사용해 새 목업과 기존 Flutter Web 앱을 함께 만든다. 공개 설정 2개는 Dashboard에서 입력한다. 새 migration은 Render 정적 사이트 배포가 대신 적용하지 않는다.

변경이 원격 `혜연`에 push된 후 [Render Blueprint 만들기](https://dashboard.render.com/select-repo?type=blueprint)에서 저장소·브랜치·`render.yaml`을 선택한다. 기존 서비스를 재사용할 때는 이름과 변경 미리보기를 확인한다. [공식 Blueprint 설명](https://render.com/docs/blueprint-spec)은 Git에 올라간 구성을 읽는 절차를 설명한다. 로컬 구현 f08a1b6과 원격 최신6개 커밋의 병합 a0e1b5d를 만들었다. 첫 push의 GitHub 인증 문제를 사용자 승인으로 해결했고 HYcho13 계정을 명시해 원격 혜연에1ed5f25까지 반영·일치를 확인했다. 두 GitHub 계정이 등록된 이 PC에서는 `git -c credential.username=HYcho13 push origin HEAD:혜연`으로 계정 선택을 명시할 수 있다. Render 공개 배포는 미실행이다.

배포 후 `https://서비스.onrender.com/#/demo`와 `/app/`, `/terminal/`, `/live-app/`, `/live-terminal/`이 각각 올바른 화면을 여는지 확인한다. Supabase Auth의 Site URL/허용 redirect에 실제 Render 도메인도 추가하고 가입 메일·비밀번호 재설정 복귀를 QA한다. 전체화면에서 실제 발표 장비로 리허설한다. Render 공개 URL에서의 빌드·Auth·왕복 확인이 끝나기 전에는 공개 배포 완료로 표시하지 않는다.

## 네이티브 발표 앱

먼저 루트에서 `npm run --prefix apps/pharmacy_portal presentation:assets`를 실행한다. 생성 HTML은 Git에 저장하지 않으며 CI와 Render가 자동으로 만든다. `apps/patient_app`에서 다음 중 하나를 빌드한다.

```powershell
flutter build apk --debug --dart-define YAKRI_PRESENTATION_UI=true
flutter build apk --debug --target tool/payment_terminal_showcase.dart --dart-define YAKRI_PRESENTATION_UI=true
```

첫 명령은 환자, 둘째는 단말이다. 같은 앱 ID를 쓰므로 같은 Android 기기에 설치하면 앞선 빌드를 교체한다. 서로 다른 기기의 합성 문의는 자동 공유하지 않는다. 동시 시연은 브라우저의 공유 세션을 사용하고, 실제 두 기기는 기존 서버 모드로 검증한다. 이 플래그가 없으면 기존 네이티브 앱 흐름을 유지한다. iOS 빌드·서명은 Mac에서 수행해야 하며 이 Windows 세션에서는 검증하지 않았다.

Windows에서 Gradle이 한글 프로젝트 경로를 거부하면 ASCII 경로의 별도 검사 복사본에서 빌드한다. 원본 폴더를 옮기거나 사용자 변경을 삭제하지 않는다. debug APK 컴파일은 설치/실물 카메라/파일 선택 검증과 구분한다.

## 반복 검사

```powershell
npm run --prefix apps/pharmacy_portal presentation:assets
npm run --prefix apps/pharmacy_portal format:check
npm run --prefix apps/pharmacy_portal lint
npm run --prefix apps/pharmacy_portal test
npm run --prefix apps/pharmacy_portal test:presentation
npm run --prefix apps/pharmacy_portal test:postgres
npm run --prefix apps/pharmacy_portal build
```

Flutter는 자산 생성 후 `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze --no-fatal-infos`, `flutter test`를 실행한다. PostgreSQL fixture는 격리 엔진으로 원격 DB를 수정하지 않으며 기존 인증/소속 검사는 stub인 점을 유의한다.


## 생성한 Android 설치 파일

로컬 `output/apps/yakri-patient-presentation-debug.apk`와 `output/apps/yakri-terminal-presentation-debug.apk`를 생성했다. 둘 다 debug 서명이며 스토어 제출용이 아니다. 설치·실물 사용 검증은 별도로 진행한다. 파일은 Git에서 제외했다.


## 12-11 본인 소유 서버 설치 후속

현재 로컬 공개 설정은 본인 소유 `Yakri` 서버를 가리킨다. 60개 migration·필수 Edge3종·로컬/네이티브 인증 redirect를 적용했다. 사용자 생성 QA 계정2개로 환자 웹↔목업 단말의 실제 수동 응답·연장·철회·재응답·만료, CSV 검토/확정/재조회/되돌리기를 확인했다. [새 서버 인계와 실제 검사 범위](reports/OWN_SUPABASE_SETUP_2026-12-11.md)를 따른다. 위의 팀 서버 준비 설명은 다른 환경 재설치용이다. Render 도메인의 Auth redirect와 공개 왕복, 실물 검증은 배포 후 확인한다.
