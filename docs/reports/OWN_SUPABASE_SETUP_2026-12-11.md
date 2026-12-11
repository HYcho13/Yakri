# 본인 소유 Supabase 설치 — 2026-12-11

사용자가 팀원의 기존 설정을 받을 수 없어 새 서버 생성을 지시하고 `Poop-Machine` 조직을 선택했다. 연결된 Supabase 도구로 `Yakri` 프로젝트를 서울(`ap-northeast-2`)에 생성했다. 조직 요금제는 free다. 기존 `Project-Stamply`와 팀 서버는 수정하지 않았다.

- 프로젝트: `wpwgzjvgedntcxdjdgqs`
- [대시보드](https://supabase.com/dashboard/project/wpwgzjvgedntcxdjdgqs)
- 공개 API: `https://wpwgzjvgedntcxdjdgqs.supabase.co`
- 상태: `ACTIVE_HEALTHY` 확인.

## 적용

빈 public/yakri_private와 migration 이력 0개를 확인한 뒤 저장소의 59개 migration을 순서대로 적용했다. 단말은 기존 전역 demo operator 권한보다 엄격하게 배정 약국과 활성 세션을 검사하도록 `20261211070000_terminal_assigned_scope.sql`을 추가 적용했다. 최종 60개이며 원격 migration 버전·이름을 로컬 파일 이력과 정렬했다.

`legal`, `consent-evidence`, `delete-account` Edge Function을 배포했고 모두 ACTIVE다. 법률 문서 공개 함수 외 두 함수는 내부에서 사용자 토큰/세션을 검사한다. 원본의 자체 인증 설정을 유지했다. 서버 secret/service-role 키는 가져오거나 코드에 넣지 않았다.

공개 URL과 publishable 키만 `apps/pharmacy_portal/.env.local`에 저장했다. Git 제외를 확인했으며 생성 HTML도 새 서버 공개 설정을 사용한다. Render 배포에는 이 공개 설정 2개를 별도로 넣어야 한다.

## 데이터·검증

저장소의 HIRA 2026-09-01 검증 fixture 7개를 기존 정규화 도구로 검증해 `HIRA_fixture_subset` 출처·부분집합 버전으로 적재했다. 가격은 적재하지 않았다. 이는 최신 전체 의약품 목록이 아니다. 기존 팀 서버의 22,062개 품목과 실제 환자·약국 자료는 복사하지 않았다.

새 서버에서 `pharmacy_inventory_step1.sql`, `terminal_workflow.sql`을 실행해 공식 품목·수량·시각·버전·약국 소속·권한 철회·중복·되돌리기 및 수동 응답 유효시간·안내 문구·연장·철회·접수 중지를 확인했다. 모든 fixture는 rollback했고 Auth 테스트 계정 잔여 0명을 확인했다. JWT 클레임/세션 행을 fixture가 구성한 DB 검사이며 실제 GoTrue 로그인 왕복과 구분한다.

실제 HTTP 검증: Auth health 200, 법률 문서 200, 미로그인 동의 기록 401, 미로그인 계정 삭제 401, 공개 주변 약국 집계 200. 재실행 도구는 `scripts/supabase/verify-public-config.mjs`다.

public 18개·yakri_private 36개·private 1개 테이블의 RLS 활성화를 확인했다(비활성 0개). 보안 점검은 완료됐다. SECURITY DEFINER RPC의 authenticated 실행과 공개 약국 수 집계 실행에 대해 Supabase가 일반 경고를 제공한다. 인증 RPC는 내부 역할·소유·활성 세션 검사를 쓰며 공개 집계는 개인/문의 정보를 반환하지 않는다. 경고를 무시해 보안 검사 0건으로 표현하지 않는다. [공개 함수 경고 설명](https://supabase.com/docs/guides/database/database-linter?lint=0028_anon_security_definer_function_executable), [인증 함수 경고 설명](https://supabase.com/docs/guides/database/database-linter?lint=0029_authenticated_security_definer_function_executable).

## 다음 단계

사용자 Dashboard 로그인 후 Auth URL Configuration 저장을 확인했다. Site URL은 `http://127.0.0.1:4173/?auth_callback=1`이며 허용 redirect는 `http://127.0.0.1:4173/**`, `http://localhost:4173/**`, `kr.ac.daelim.yakri://login-callback/` 3개다. 로컬 `config.toml`과 맞췄다. Render URL은 실제 소유 도메인 확인 후 추가한다.

사용자가 `yakri-patient@example.com`, `yakri-staff@example.com` 앱 Auth 계정2개를 직접 생성했고 이메일 인증 상태를 확인했다. 비밀번호는 수집하지 않았다. `backend/supabase/qa/provision_presentation.sql`로 **약리 발표용 가상 약국**을 준비하고 환자에게 전송, 담당자에게 수신 권한을 연결했다. 이 스크립트는 migration이 아닌 본인 새 QA 프로젝트의 초기 데이터 구성용이며 재실행해도 약국·신청·멤버가 중복되지 않음을 확인했다.

약국 출처는 `yakri_project_test`, 실제 참여/전체 시연 디렉터리 노출은 모두 false, 좌표는 가상0,0이다. 소유자 요청에 따른 관리 연결로 QA 링크만 승인 상태로 만들었다. 실제 면허 승인·관리자 권한·자기 신청의 사람 심사·증빙·약관 동의는 생성하지 않았다. 원래 신청은 pending이고 승인자 식별자는 비워 두어 실제 심사를 가장하지 않는다. 담당자의 기존 project operator 역할은 기존 스키마가 요구하는 역할이며, 새 단말·재고 RPC는 추가로 배정 약국과 유효 로그인 세션을 검사한다.

실제 DB에서 환자의 지정 약국 조회/업무 응답 차단, 담당자의 지정 약국 업무 허용/환자 전송 차단, 로그인 세션 없는 재고 접근 차단을 확인했다. 이 검사는 JWT sub를 설정한 DB 검사이므로 실제 비밀번호 로그인 성공으로 표시하지 않는다. 환자 웹과 목업 단말의 서버 연결 로그인 화면에 이메일만 채워 두었다. 사용자가 각 비밀번호로 로그인하고 필요한 약관을 직접 확인한 뒤 실제 문의 왕복을 이어간다.

사용자가 두 계정의 실제 비밀번호 로그인을 진행했다. Auth의 last_sign_in_at 및 브라우저 환자 계정/단말 배정 약국 화면을 확인했다. 환자가 직접 저장한 동의 이후 공식 아크로펜정 검색→가상 약국 문의 생성(번호 앞8자리 EAE64647) 성공을 확인했다. 단말 검증 시 staff 세션은 0개, patient 세션은1개였다. 기존 웹의 전역 로그아웃 후 다른 단말의 메모리 토큰이 남는 상황과 일치하며, 서버는 종료된 세션의 업무 접근을 거절했다. 토큰·비밀번호는 읽거나 수집하지 않았다.

단말은 이런 상황에서 연결 상태로 남아 재로그인할 수 없어 보완했다. 401/403이면 문의·재고·초안·파일을 비우고 `서버 다시 연결` 버튼을 제공하며, 재연결 전 폴링을 멈춘다. 늦은 응답은 이전 약국/세션에 반영하지 않는다. 발표 어댑터 자체 로그아웃은 `scope=local`로 한정했다. 기존 웹의 전역 로그아웃과 서버의 활성 세션 검사는 유지했다. 생성 UI 회귀 검사 포함19/19, lint·포맷·타입·웹 빌드 통과. 환자 웹 로그인은 유지하고 단말을 다시 로그인한 뒤 수동 응답·환자 조회를 이어가야 한다. 이 후속 수정은 생성 웹/네이티브 자산에 반영됐으며 기존 APK는 최종 QA 후 다시 빌드할 예정이다.

위 문단은 초기 연결 시점의 기록이다. 아래 최종 QA에서 환자 웹↔목업 단말의 실제 서버 왕복을 확인했다. 최신 전체 카탈로그·약국 디렉터리, iOS 실물·Render 공개 배포는 미완료다.


## 최종 실제 서버·브라우저 QA

이후 원격 혜연의 추가6개 앱 디자인 커밋도 보존해 통합했고 Flutter491개 검사를 통과했다. 병합본 Android 환자·단말32.2초/16.8초, 실제 서버 Flutter Web 환자·단말35.9초/24.5초 컴파일 성공. 이 작업의 DB/API 계약과 실제 서버 QA 데이터는 유지했다. Git 통합과 전체 검사 근거는 [구현 보고서](MOCKUP_WORKFLOW_IMPLEMENTATION_2026-12-11.md)를 따른다.

| 검사 | 결과·근거 |
| --- | --- |
| 두 계정 로그인 | PASS. 사용자가 비밀번호 직접 입력, 별도 실제 Auth 세션2개 |
| 공식 검색·문의 | PASS. 코드642502460 선택, EAE64647 문의1건 |
| 수신·수동 응답·환자 확인 | PASS. 확인 필요 응답·staff_manual 출처·30분 TTL, 환자 응답/유효 시각 표시 |
| 연장·철회·재응답 | PASS. 45분으로 연장→환자 시각 변경, 철회→수신 상태, 동일 선택 재응답→새 응답 시각·30분 유효 |
| 만료·재확인 | PASS. 이 QA 문의의 유효시각만 강제 만료해 문의함의 `응답 만료 · 재확인 필요` 확인 후 30분 TTL 복원. 자연 경과 대기와 구분 |
| CSV 검토·확정·재조회 | PASS. 합성 환자명 열을 포함한 실제 CSV1행 선택→개인정보 열 잠금/빈값→공식 대조→확인 후 수량12·정·버전1 저장/재조회 |
| 되돌리기 | PASS. UI1개 복구·0개 이후 변경 유지, DB 재고0행 복구, 문의 응답 유지 |
| 개인정보 제외 | PASS. batch 키는 as_of/base_version/display_name/product_code/quantity/unit만 존재, 개인정보 키0개 |
| 환자 업무 접근 차단 | PASS. 실제 환자 세션의 담당자 화면에 `담당자 확인이 필요합니다`, 문의/재고 업무 미노출. 타 약국 등의 DB fixture와 구분 |

실서버 모드의 목업 약국명·POS 정상 연결/가짜 상세 이력은 실제 배정 약국/서버 파일 재고 문구로 보완했다. 빈 유효기간은 임박 집계에서 제외하고 반영 완료 시각을 고정했다. 환자 화면과 문의함에 수동 응답 출처를 표시한다. 생성 UI19/19·웹298/298·lint·포맷·타입·빌드 통과. 수정한 생성 자산을 포함해 Android 환자·단말 debug APK를 재빌드했다(23.3초/13.1초). 실물 설치 검증은 아니다.

설치 파일은 `output/apps/yakri-patient-presentation-debug.apk`, `output/apps/yakri-terminal-presentation-debug.apk`다. 같은 패키지 ID라 같은 기기에 설치하면 서로 교체된다. Git 제외 상태다. 이번 왕복은 **환자 웹↔목업 단말**이며 실물 Flutter 앱, 운영 POS, iOS/Safari, Render 공개 배포 완료로 확대하지 않는다.
