# Yakri Web

하나의 실행 환경에서 세 페이지를 제공합니다.

- `/#/` — 아이디어 소개 사이트
- `/#/web` — 환자용 웹 프로토타입
- `/#/pharmacy` — 약국포털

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

`service_role` 키는 브라우저 환경에 넣지 않습니다. 포털은 Supabase Auth 세션과 `pharmacy_members` RLS를 사용하며 활성 소속 약국의 대상 문의만 조회합니다. 로그인 UI와 세션 발급은 별도 인증 서버 흐름을 따릅니다.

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
