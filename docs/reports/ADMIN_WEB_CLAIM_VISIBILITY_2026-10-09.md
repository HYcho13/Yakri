# 웹 약국 신청 관리자 목록 누락·로그인 대기 수정 (PF-04)

## 확인한 사실

- 사용자 캡처의 웹 `#/pharmacy` 신청은 `pharmacy_claim_requests`에 정상 저장되어 있었다. 다울약국 신청 status와 project review_status는 pending이다.
- 앱의 기존 약사 가입 검토는 `list_staff_reviews`만 조회해 웹 계정 연결 신청을 표시하지 않았다. 관리자 홈의 pending_registrations 집계도 해당 신청을 제외했다.
- 웹 관리자 캡처는 로그인/권한 확인 상태에 머물렀다. 기존 코드에는 인증 확인의 화면 대기 상한이 없었고 여러 Repository가 개별 Auth 클라이언트를 생성했다. 반복 SIGNED_IN 알림도 진행 중인 목록 조회를 초기화했다. 이것들이 해당 기기에서 각각 얼마나 영향을 줬는지는 콘솔/네트워크 측정으로 분리하지 않았다.
- 내 문의는 본인 약품 문의 화면이며 계정 연결 신청이나 약국 담당자 수신함이 아니다.

## 수정

- 앱 관리자 **약국 가입 검토**에 웹 계정 연결 신청 영역 추가. 동일 `admin_project_claims`와 `admin_approve_project_pharmacy`를 Repository를 통해 사용한다.
- 관리자 홈 가입 검토 집계에 pending 웹 연결 신청 포함. 실제 약사 증빙 승인과 프로젝트 승인 상태는 별도로 유지한다.
- 웹 관리자 화면 제목을 약국 가입 검토로 바꾸고 프로젝트 계정 신청/약사 면허·소속 검토를 구분했다. 계정 연결 신청에 로딩/실패/새로고침을 제공한다.
- 프로젝트별 공유 Supabase Auth 클라이언트로 통일. 계정 삭제의 별도 비영속 Auth 클라이언트는 기존 격리를 유지했다.
- 인증/권한/목록 대기에 15초 상한과 재시도 추가. HTTP fetch도 abort를 적용한다. 같은 계정의 반복 SIGNED_IN은 화면 재초기화하지 않으며 계정 변경/로그아웃/사용자 갱신은 초기화한다. 실제 승인 권한은 서버에서 매번 검사한다.
- 내 문의 안내에 가입 신청과 약품 문의 차이를 명시하고 담당자 문의함 링크를 추가했다.

## 검증·배포

- Flutter257개, analyze 통과. 웹 연결 신청 표시/검토 체크 전 승인 금지/명시 승인 후 갱신/조회 오류 재시도 신규2개 포함.
- 웹124개, TypeScript/Vite 빌드 통과. 공유 Auth 인스턴스/시간 초과 후 타이머 정리/동일 계정 반복 이벤트와 계정 변경 초기화 회귀5개 포함.
- 원격 SQL 합성 검사: pending claim 제출 시 관리자 대기 +1, 명시 승인 후 -1 통과. 테스트 데이터는 rollback했다. 실제 신청은 승인하지 않았다.
- 서버 마이그레이션 `20261009114236_admin_pending_claim_count` 적용.
- 웹 main 배포 `https://2f51c234.yakri-demo.pages.dev`, 운영 `https://yakri-demo.pages.dev/#/admin`, SW v30.
- iOS release26.2초/75.9MB, Simulator24.1초 빌드 통과. GreenVision 설치sequence4076·실행PID33052 outcome success.
- Chrome 최종 배포본에서 지정 관리자 이메일, 다울약국 신청 카드·검토 대기·검토 체크0·승인 버튼 disabled를 실제 AX로 확인했다. 승인 버튼은 누르지 않았다. 실제 승인/두 계정 왕복은 후속 QA로 구분한다.
- 이번 작업에서 실제 약국 승인·권한 부여·약품 문의 전송·커밋을 수행하지 않았다.

- Device Hub iPhone18Pro 동일 소스 설치·실행PID10733 확인. 네이티브 신청 카드의 실제 조작은 미실행.
