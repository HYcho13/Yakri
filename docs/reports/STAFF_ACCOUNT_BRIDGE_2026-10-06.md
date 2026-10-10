# 같은 앱의 약국 담당자 계정과 응답 연결 검증

## 구현

동일 Flutter 앱의 일반 사용자/약국 담당자 선택 → 인증 후 약국명·주소·면허/등록 번호·수집 동의 → 서버 승인 확인 → 약국별 문의함 → 모든 약품에 상태 응답 → 환자 화면 자동 갱신을 구현했다. 웹에는 `#/pharmacy-workspace`를 추가했다. 구조·권한 경계는 [아키텍처](../ARCHITECTURE.md#같은-앱의-약국-담당자-계정과-응답-연결), 정책은 [법 준수 기준](../LEGAL_COMPLIANCE.md)을 따른다.

## 경로

- API: `contracts/openapi.yaml`의 계정·등록·문의함·수신·응답 계약.
- DB: `20261006062210_demo_operator_response_bridge.sql`, `20261006062213_staff_registration_verification.sql`. 원격 적용 완료, 로컬 버전도 일치.
- 앱: `staff_account_repository.dart`, `staff_account_gate.dart`, `staff_workspace_screen.dart`, `auth_screen.dart`, `yakri_app.dart`, `demo_inquiry.dart`, `demo_inquiry_screen.dart`.
- 웹: `staffWorkspaceRepository.ts`, `StaffWorkspacePage.tsx`, 라우트/내비게이션, 문의 모델/응답 표시와 CSS.
- 검증: `staff_response_bridge.sql`, `staff_account_test.dart`, 환자 문의 테스트, `StaffWorkspacePage.test.tsx`.

## 검증 증거

| 검증 | 결과 | 범위 |
| --- | --- | --- |
| Flutter format/analyze | 통과·문제 0 | 최종 코드 정적 분석 |
| Flutter tests | 181 통과 | 담당자 분기·동의·응답 실패/성공·환자 갱신/만료·회귀 |
| 웹 tests | 79 통과 | 미승인 로그인 차단·전 품목 선택·응답 실패/성공·로그아웃·취소/수신 |
| 웹 typecheck/build | 통과 | TypeScript/Vite |
| 원격 DB rollback | 통과 | 역할·환자 RLS·증빙 암호화/마스킹/동의·품목 검증·왕복·취소/만료/권한 철회 |
| iOS Simulator build | 통과 | Xcode 11.9초 |
| Simulator 설치/실행 | 통과 | iPhone18Pro, PID37518 |
| Android debug build | 통과 | Gradle 19.7초; 실제 화면 QA 미실행 |
| Chrome 웹 | 확인 | 기존 일반 계정에 담당자 확인 안내 표시, 문의 데이터 미노출 |
| GreenVision | unavailable | 최신 실기기 설치·로그인 왕복 미실행 |

서버 테스트는 임시 역할과 문의·증빙을 전부 되돌렸다. 영구 담당자 계정은 아직 0명이다. Flutter 테스트는 샌드박스 소켓 제한으로 첫 실행이 실패했고, 승인된 제한 밖 실행에서 통과했다. 새 웹 코드 세 파일은 Prettier로 포맷했다. 별도 lint script는 기존 프로젝트에 없어 실행하지 않았다.

## 보안 점검

Supabase advisor의 private 증빙 테이블 RLS 정책 없음은 직접 접근을 의도적으로 차단한 구성이다. API 비노출 스키마, schema USAGE/client grants 철회를 SQL로 확인했다. authenticated SECURITY DEFINER RPC 경고는 승인/소유권을 검사하는 API로 확인했으며 거부 조건을 테스트했다. 기존 공개 약국 수 RPC anon definer 경고와 Auth 유출 비밀번호 보호 비활성화도 남아 있다. 모든 advisor 경고가 사라졌다고 보고하지 않는다.

- [RLS 정책 없음 안내](https://supabase.com/docs/guides/database/database-linter?lint=0008_rls_enabled_no_policy)
- [SECURITY DEFINER RPC 안내](https://supabase.com/docs/guides/database/database-linter?lint=0029_authenticated_security_definer_function_executable)
- [Auth 비밀번호 보호](https://supabase.com/docs/guides/auth/password-security#password-strength-and-leaked-password-protection)

## 남은 연결

1. 사용할 담당자 이메일을 받아 해당 계정에만 프로젝트 운영 권한을 지정한다. 실제 면허/약국 멤버 승인과는 별개다.
2. 두 계정으로 환자 문의 → 담당자 응답 → 사용자 화면 반영을 확인한다. SQL 역할 전환 검증은 실제 기기 로그인 E2E와 구분한다.
3. 실제 면허 확인·소속 심사·승인/반려 관리 화면·증빙 보관 기간·삭제 요청 운영은 후속 설계다. 번호 제출은 접수이며 공식 자격 조회가 아니다.
4. GreenVision/Android 실제 화면·Safari QA, push 알림은 미검증/미구현. 자동 반영은 활성 화면의 5초 polling이다.

## 배포

최종 Cloudflare 배포: https://e1c46f11.yakri-demo.pages.dev (운영 주소 https://yakri-demo.pages.dev/#/pharmacy-workspace). 이전 첫 배포 fb6466da 이후 Chrome에서 승인 화면의 기존 portal hero 여백 문제를 발견해 전용 compact section CSS로 수정했다. 웹79개/build 재검증 후 재배포했다. 커밋하지 않았다.

최종 운영 URL을 Chrome에서 새로고침해 승인 안내·작은 상태 확인 버튼·로그아웃 버튼의 배치를 확인했다. 승인 대기 안내가 두 열로 나뉘거나 화면 높이를 차지하던 문제는 해소됐다. 담당자 승인 후 실제 문의 목록 화면 QA는 계정 지정 뒤 진행한다.

## 사용자 후속 계획

2026-10-06 요청으로 두 기기 실제 QA를 다음 날(2026-10-07) 진행할 예정이다. 계정 연결과 최신 설치를 포함한 실행 항목은 [QA TODO](../RELEASE_CHECKLIST.md#두-기기-문의응답-qa-todo-2026-10-07-예정)에 두고 이 보고서의 자동 검증과 구분한다. 아직 실기기 QA 통과로 표시하지 않는다.

## 2026-10-07 GreenVision 릴리즈 적용

사용자가 유선으로 연결한 GreenVision만 대상으로 최신 소스를 빌드·업데이트했다. `.env.auth.json`을 주입한 iOS release 빌드가 35.7초에 완료됐고 Runner.app은61.6MB였다. `codesign --verify --deep --strict` 검증 후 설치 sequence3720, 실행 PID21559를 확인했다. 앱 버전은1.0.0(1), bundle은 `kr.ac.daelim.yakri.yakriPatient`다. 실행 JSON outcome은 success였다. 증빙·키 값은 기록하지 않았다.

이전 unavailable 기록은 10-06 당시 상태다. 10-07 설치와 프로세스 실행은 완료했지만 실제 화면·담당자 로그인·두 계정 왕복 QA는 아직 미실행이며 사용자가 확인할 예정이다. 코드 변경이나 데이터 초기화·삭제 없이 업데이트했고 커밋하지 않았다.
