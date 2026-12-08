# Yakri Web

하나의 실행 환경에서 소개·환자 검색·약국 포털·문의 수신함을 제공합니다.

- `/#/` — 아이디어 소개 사이트
- `/#/web` — 환자용 웹 프로토타입
- `/#/pharmacy` — 약국 계정용 포털
- `/#/inbox` — 프로젝트 운영 문의 수신함 (앱과 같은 계정으로 로그인, 이전 `#/demo-inbox`도 지원)

## 실행

프로젝트 루트의 `웹 실행.command`를 더블클릭하거나 아래 명령을 사용합니다.

```bash
npm install
npm run dev
```

기본 주소는 `http://127.0.0.1:4173`입니다.

약국포털의 실제 문의함을 사용하려면 공개 클라이언트 환경값을 설정합니다.

```bash
VITE_SUPABASE_URL=https://PROJECT_REF.supabase.co
VITE_SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```

위 값을 이 디렉터리의 Git 제외 `.env.local`에 넣습니다. `service_role` 키는 브라우저 환경에 넣지 않습니다. 포털의 로그인·회원가입은 Supabase Auth에 연결되며 `pharmacy_members` RLS로 활성 소속 약국의 대상 문의만 조회합니다. owner/staff 소속과 약사 면허 검증은 별개이며 실제 상담 운영의 조건은 [법 준수 기준](../../docs/LEGAL_COMPLIANCE.md)을 따릅니다.

## 현재 제공 범위 (2026-10-05 문서 대조)

- 환자 웹은 로그인과 최신 필수 약관 동의 확인 후 검색·결과·주변 약국 영역을 표시합니다. 로그아웃·계정 변경 시 이전 검색과 위치를 초기화합니다.
- 공식 품목 정보는 [약품 사진과 공식 품목 정보 정책](../../docs/LEGAL_COMPLIANCE.md#54-약품-사진과-공식-품목-정보)에 따라 제공합니다.
- 주변 약국 목록은 공개 디렉터리이며 YakRi 가입·문의 응답·영업·재고를 보증하지 않습니다.
- 이용약관·개인정보처리방침은 `#/legal/terms`·`#/legal/privacy`에서 서버 JSON으로 표시합니다. 원문은 `backend/supabase/functions/legal/documents.ts`에서 관리합니다.
- 증상 기반 제품 검색은 잠정 중단 상태입니다. 최신 배포·기기 검증 기록은 [인계 보드](../../docs/AI_HANDOFF.md)를 확인합니다.

## 검사

```bash
npm run typecheck
npm test
npm run build
```

프로덕션 빌드는 설치 manifest와 정적 앱 셸 Service Worker를 포함합니다. 문의·응답 API 데이터는 교차 출처 Supabase 요청이므로 Service Worker 캐시에 저장하지 않습니다.

## 공개 계정 삭제 경로

`#/delete-account`는 앱을 다시 설치하지 않고도 YakRi 계정과 서버 데이터를 삭제할 수 있는 공개 진입점입니다. 사용자가 이메일·비밀번호로 본인 확인한 뒤 복구 불가 안내, 확인 문구, 동의 체크를 모두 완료해야 기존 `delete-account` Edge Function을 호출합니다. 브라우저에는 publishable key만 사용하며 비밀번호나 세션을 영구 저장하지 않습니다.

운영 사이트를 배포한 뒤 완전한 HTTPS URL(예: `https://서비스도메인/#/delete-account`)을 Google Play Console의 계정 삭제 URL에 등록합니다. 웹에서는 휴대전화 내부의 로컬 복용약을 지울 수 없으므로 화면에서 앱 데이터 삭제가 별도로 필요하다고 안내합니다.

## 약국 앱 형태와 문의 경로

약국용 화면은 React PWA이며 manifest의 시작 주소는 `/#/pharmacy`입니다. 별도 iOS/Android 네이티브 약국 앱은 없습니다. 약국 포털은 활성 `pharmacy_members` 소속에 따라 실제 대상 문의를 조회하고 품목별로 수동 응답합니다.

현재 전체 등록 약국을 선택할 수 있는 졸업 프로젝트 문의는 별도 `demo_inquiries`에 저장되며 `/#/inbox`에서 같은 사용자 계정으로 수신 확인합니다. 이 문의를 약국 담당자 계정별 포털로 전달하는 경로는 후속 작업입니다. 최신 검증·기기 상태는 [인계 보드](../../docs/AI_HANDOFF.md)를 따릅니다.

## 약국 업무 연결

`#/pharmacy-workspace`는 프로젝트 운영 담당자가 사용자 앱의 문의를 확인하고 품목별 응답을 보내는 화면입니다. 서버에 등록된 담당자 권한이 필요하며 일반 로그인으로는 문의함을 조회할 수 없습니다. 같은 Flutter 앱에서도 담당자 로그인·증빙 신청·문의함을 제공합니다. 번호 입력은 검토 신청이며 권한 자동 승인이나 실제 면허 인증이 아닙니다. 데이터/권한 경계는 [아키텍처](../../docs/ARCHITECTURE.md#같은-앱의-약국-담당자-계정과-응답-연결)를 따릅니다.


## Render 발표용 Flutter Web

Render Blueprint의 루트 빌드 명령은 `bash scripts/build-render-web.sh`입니다.
같은 배포에서 환자 앱(`/app/`), 카운터 단말기(`/terminal/`), React 포털을 제공합니다.
`#/demo`에서 서버 연동 앱과 합성 데이터 시연을 전환할 수 있습니다.
카운터 단말기는 담당자 로그인 후 기존 Flutter 약국 업무 화면을 엽니다.
발표에서는 기존 QA 계정과 승인된 QA 약국을 사용합니다.

Render 환경 변수 `VITE_SUPABASE_URL`과 `VITE_SUPABASE_PUBLISHABLE_KEY`는
양쪽 Flutter 앱과 포털에서 사용하는 공개 연결 설정입니다.
로컬에 Flutter SDK가 있으면 `FLUTTER_BIN`에 실행 파일 경로를 지정할 수 있습니다.
