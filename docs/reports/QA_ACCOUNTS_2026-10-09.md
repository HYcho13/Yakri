# 문의 왕복용 일반 사용자·약사 역할 테스트 계정

- 생성·API 검사: 2026-10-09
- 근거: 사용자의 두 역할 계정 생성 요청. Supabase Auth Admin API로 계정·이메일 로그인 identity 생성, 클라이언트 비밀번호 로그인 및 실제 역할 RPC 검사.
- 목적: [교수님 피드백 TODO](../TODO_PROFESSOR_FEEDBACK.md)의 실제 계정 문의 왕복 준비.

| 역할 | 로그인 이메일 | 서버 역할 | 문의 업무 | 관리자/실제 약사 소속 |
| --- | --- | --- | --- | --- |
| 일반 사용자 | qa-user-1009-58ea@example.com | user | 접근 거부(HTTP403, 42501) | 없음 |
| 약사 역할 시연 | qa-pharmacist-1009-58ea@example.com | project_operator | 접근 가능(HTTP200) | 없음 |

비밀번호는 프로젝트 밖 `/Users/daoule/.yakri/테스트계정_2026-10-09.md`에 보관했다. 디렉터리700·파일600, 서로 다른 무작위 비밀번호이며 저장소·로그·이 보고서에 포함하지 않는다. 기계 검사용 원장은 같은 비공개 폴더의 JSON이다. 서버 비밀키는 파일에 저장하지 않았으며 Admin API 요청에만 사용했다.

## 실제 확인한 범위

- 두 계정 모두 공개 클라이언트 키를 이용한 비밀번호 로그인 성공.
- 일반 계정: `can_respond=false`, `can_admin=false`, `account_role=user`, 담당자 조회 RPC HTTP403.
- 시연 계정: `can_respond=true`, `can_admin=false`, `account_role=project_operator`, 담당자 조회 RPC HTTP200.
- 서버 승인 테이블에는 시연 계정만 연결. 실제 약사 소속 테이블·관리자 권한에는 두 계정 모두 미연결.
- 검사 세션은 각각 로그아웃했고 토큰은 저장하지 않았다. 기존 사용자 계정·승인 권한·약국 자료를 변경하지 않았다.
- 약관 동의 기록을 미리 생성하지 않았다. 앱 첫 로그인에서 테스트 수행자가 필요한 안내·동의를 확인한다.
- 수신함이 없는 example.com QA 식별자로 관리자 생성 시 로그인 가능 상태를 준비했다. 이메일 소유 확인이나 실제 가입 메일 클릭 검사에 사용하지 않는다.
- Supabase Advisor 상태는 기존 기록과 같은 INFO6·익명 SECURITY DEFINER WARN1·로그인 SECURITY DEFINER WARN23·유출 비밀번호 보호 WARN1. 계정 역할 RPC를 직접 검사했으며 다른 서버/Auth 설정은 변경하지 않았다. [함수 권한 점검](https://supabase.com/docs/guides/database/database-linter?lint=0029_authenticated_security_definer_function_executable), [비밀번호 보호](https://supabase.com/docs/guides/auth/password-security#password-strength-and-leaked-password-protection).

## 다음 실행 순서

1. 일반 계정은 iPhone 앱(또는 웹 `#/web`)에서 로그인하고 필수 안내·동의를 확인한다.
2. 시연 계정은 별도 브라우저의 `#/pharmacy-workspace`(또는 다른 기기 앱)에서 로그인한다. 한 브라우저 안의 탭은 세션을 공유하므로 서로 다른 역할을 같은 브라우저 탭에 동시에 로그인하지 않는다.
3. 일반 계정에서 검증된 제품을 선택하고 약국 한 곳에 문의한다. 요청 대상·품목 수·가린 문의 ID를 기록한다.
4. 시연 담당자가 같은 문의를 수신하고 모든 품목을 직접 확인해 응답한다.
5. 일반 계정의 응답 표시·제품 일치·응답 시각·유효시간·재로그인 후 상태를 확인한다.
6. 취소/만료/무응답·계정 전환·철회 검사는 [실기기 체크리스트](../RELEASE_CHECKLIST.md)에 따라 별도로 기록한다.

## 권한 범위와 종료 관리

약사 역할 계정은 **프로젝트 시연 담당자**이며, 실제 면허·소속 검토를 완료한 약사가 아니다. 현재 프로젝트 운영 권한은 전체 데모 문의를 처리할 수 있어 QA 수행자만 사용한다. 이 두 계정으로 실제 약사 증빙 신청/검토/승인 절차까지 통과했다고 보고하지 않는다. 그 절차는 [수동 약사 검토 QA](PHARMACIST_MANUAL_REVIEW_2026-10-09.md)의 별도 실행 대상이다.

검사 종료 후 이 시연 계정의 `demo_pharmacy_operators.revoked_at`을 설정하고 작업 세션 종료·조회/응답 차단을 확인한다. 계정 삭제가 필요하면 승인된 탈퇴/Admin API 절차로 수행한다. 실사용 계정은 정리 대상이 아니다. 이메일 수신함이 없어 비밀번호 재설정 이메일을 받을 수 없으므로 로컬 자격정보를 보관하고 필요 시 관리자 경로로 재설정한다.

**현재 상태:** 계정 생성·비밀번호 로그인·서버 역할 접근 검사 완료. 앱/브라우저 UI 로그인과 실제 문의 왕복은 다음 단계이며 아직 수행하지 않았다.
