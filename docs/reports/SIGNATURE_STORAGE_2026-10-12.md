# 인증 계정에 연결된 동의·자필 서명 비공개 보관

검증일: 2026-10-12. 이전 기기 확인용 서명과 구분되는 서버 보관 기능이다. 저장하지 않았던 과거 서명은 복원하거나 자동 업로드하지 않는다.

## 이용 흐름과 보관 정책

1. 첫 실행 기기 안내를 확인하고 로그인/이메일 인증을 마친다. 로그인 전에는 자필 서명을 수집하지 않는다.
2. 서버가 제공하는 약관·개인정보 처리방침·선택적 원본 보관 안내 원문을 확인한다. 필수 문서 동의와 원본 보관 선택을 구분한다.
3. 원본 보관을 선택하면 손가락으로 작성한 PNG를 저장한다. 선택하지 않으면 이미지 없는 동의 이력으로 이용한다. 선택 항목은 기본 해제되어 있다.
4. 서버가 인증 계정·문서 원문/버전/해시·접수 시각과 연결해 보관한다. 문서 변경 시 예전 화면의 제출을 거절하고 재확인한다.
5. 설정 → 동의 내역 → 보관된 동의·서명 확인에서 본인 기록 조회·새 기록·원본 삭제를 제공한다. 원본 삭제 후 문서/동의 이력은 유지하며 계정 삭제 시 연결 개인정보도 삭제한다.

목적은 동의 의사 확인, 동의 내역 열람 및 분쟁 대응 참고다. 계정 유지 기간에 보관하고 원본 보관 철회/삭제 요청 시 이미지 삭제, 계정 삭제 시 파일과 연결 기록을 삭제한다. 필압·필기 속도·위치·IP는 추가 수집하지 않는다. 법적 본인 인증이나 분쟁 결과를 보장하는 전자서명 서비스는 아니다. 공개 운영 전 위탁/국외 처리·최종 법률 검토 조건은 기존대로 유지한다.

## 기술 구조와 접근 경계

- 이미지: Supabase Storage 비공개 `consent-signatures`, 계정 UUID/서버 생성 UUID.png. PNG 640×240·최대128KiB, 파일 구조/CRC 검증. 직접 클라이언트 Storage 정책은 부여하지 않았다.
- DB: `yakri_private.consent_document_sets`, `consent_receipts`, `consent_evidence_events`, `consent_agreement_events`. 원문 해시 검증, 서버 시각, 중복 요청 키, 원본 SHA-256, 열람/삭제 및 이후 철회·재동의 처리 이력을 보관한다. 사용자에게 과거 이벤트를 소급 생성하지 않는다.
- API: `/functions/v1/consent-evidence`. `getUser`로 토큰 검증 후 이메일 인증·활성 프로필·실제 auth session을 확인한다. 계정/시각/Storage 경로를 클라이언트 입력에서 받지 않는다. 보관 요청은 동일 request_id로 재시도할 수 있고 계정당24시간12건으로 제한한다.
- 일반 사용자·약국 담당자는 다른 사람의 증빙을 볼 수 없다. 지정 관리자의 상세 열람은 현재 관리자 자격과5자 이상 사유를 확인하고 감사 이력을 남긴다. 관리자 웹 목록은 최근100건의 요약이고 이미지 원본은 명시적 열람 시에만 받는다.
- 원본은 공개/서명 URL로 제공하지 않는다. 인증 API의 메모리 응답만 사용하고 `Cache-Control: no-store`를 지정한다. 서버 다운로드 시 저장 해시와 비교한다. 앱은 전역 이미지 캐시를 사용하지 않으며 백그라운드 전환/화면 종료 시 미리보기를 비운다. 관리자 웹은55초·창 blur·탭 숨김·인증 변경 시 미리보기와 Blob URL을 정리하고 늦게 도착한 이전 계정 응답을 버린다.
- Edge의 verify_jwt=false는 공개 데이터 접근 허용이 아니다. 사용자 경로는 위의 명시적 인증을 수행한다. 서비스 RPC는 PUBLIC/anon/authenticated 실행을 금지하고 service_role에만 허용했다. 서비스 키는 서버 환경에만 있다.
- 계정 삭제는 세션 철회 → 두 비공개 버킷의 소유자 파일을100개씩 끝까지 제거 → 인증 계정/연결 DB 삭제 순서다. 업로드 후 기록 저장 실패 시 새 파일을 제거한다.
- 프로세스 중단으로 남은 미연결 파일은 생성1시간 후부터 매시15분 최대100개씩 Storage API로 정리한다. 연결되어 보관 중인 원본은 정리 후보에서 제외한다. Cron 인증은 Vault 키를 직접 전송하지 않고 목적이 고정된5분 유효 HMAC을 사용한다. `net`을 Data API에 노출하지 않는다.

## 검증 결과

| 검사 | 실제 결과 |
| --- | --- |
| Flutter 전체 테스트 | 279/279 |
| Flutter 정적 분석·변경 파일 포맷 | 통과 |
| 웹 전체 테스트 | 180/180, 34파일 |
| 웹 TypeScript·Vite build·포맷 | 통과; 별도 lint 스크립트 없음 |
| Deno 서버/삭제/공개 문서/정리 테스트 | 17/17 및 Edge entrypoint typecheck 통과 |
| 로컬 및 운영 DB rollback 검사 | 소유자/관리자/다른 계정 격리·실제 session·문서 해시·서버 시각·중복·요청 한도·원본 삭제·철회/재동의 이력·계정 연쇄 삭제·임시 파일 범위/HMAC 통과. 합성 사용자/행은 rollback |
| 운영 API | 지정 QA2계정·합성 PNG로21/21. 저장·원문/원본 조회·중복 재시도·위조 필드 무시·다른 계정 조회/삭제 차단·약국의 관리자 목록 차단·원본 삭제·이미지 없는 동의 통과 |
| 정리 작업 실제 호출 | pg_net request1 HTTP200, removed0/failed0; 매시15분 cron 활성 확인 |
| iPhone release | 빌드25.1초·86.2MB·codesign strict/deep 통과, GreenVision 무선 직접 업데이트4256·프로세스PID47474 실행 성공 |

운영 API 원자료: [21개 검사 JSON](SIGNATURE_EVIDENCE_QA_2026-10-12.json). 이용자의 실제 서명을 대신 작성하거나 실제 이용자 대신 동의를 제출하지 않았다. 운영 검사에 쓴 합성 서명 원본은 삭제했고 해당 요청 세션을 로그아웃했다. QA 계정에는 이미지 삭제된 시험용 동의 이력이 남는다. 실제 이용자의 서명 제출·Android 실기기·모든 Safari/Chrome 관리자 화면의 시각 QA는 별도 확인 범위다.

## 배포와 재현

- DB migration: `20261012121159_consent_signature_evidence`, `20261012124454_consent_signature_cleanup`. 로컬/운영 버전 동기화.
- Edge: consent-evidence v2, delete-account v7, legal v10.
- 웹: https://9a14859d.yakri-demo.pages.dev / 운영 https://yakri-demo.pages.dev, SW49.
- iPhone: 개발 서명 release1.0.0(1). 프로파일 만료2026-10-16 18:24 KST; 서명 제출/실제 계정 기능 QA 완료를 의미하지 않는다.
- DB 검사: `backend/supabase/tests/consent_signature_evidence.sql`을 `ON_ERROR_STOP=1`로 실행. fixture transaction은 rollback된다.
- 서버: `deno test backend/supabase/functions/consent-evidence backend/supabase/functions/legal backend/supabase/functions/delete-account`.
- 앱/웹: 각 앱에서 `flutter test`, `flutter analyze`, `npm test`, `npm run build`.
- 새 환경의 정리 job은 Vault의 `consent_evidence_maintenance_url`에 해당 프로젝트 HTTPS Edge 주소를 설정한 후 사용한다. 키는 migration이 Vault 내부에서 생성한다. 키 값을 코드·로그·Git에 넣지 않는다. 원본 삭제는 반드시 Storage API를 사용한다.

## 보안 Advisor 대조

새 서명 관련 RPC의 anon/authenticated 실행 경고는 없다. 비노출 테이블4개는 RLS를 켜고 허용 정책을 만들지 않은 의도적 차단이므로 [RLS no-policy INFO](https://supabase.com/docs/guides/database/database-linter?lint=0008_rls_enabled_no_policy)가 추가됐다. 기존 프로젝트의 [anon SECURITY DEFINER WARN](https://supabase.com/docs/guides/database/database-linter?lint=0028_anon_security_definer_function_executable)1건, [authenticated SECURITY DEFINER WARN](https://supabase.com/docs/guides/database/database-linter?lint=0029_authenticated_security_definer_function_executable)43건, [유출 비밀번호 방지 비활성 WARN](https://supabase.com/docs/guides/auth/password-security#password-strength-and-leaked-password-protection)1건은 이번 변경 전과 동일하며 별도 운영 점검 대상이다.

구현 근거: [Supabase 비공개 버킷](https://supabase.com/docs/guides/storage/buckets/fundamentals), [인증된 자산 제공](https://supabase.com/docs/guides/storage/serving/downloads), [Cron·Vault를 통한 함수 예약](https://supabase.com/docs/guides/functions/schedule-functions). 기능 범위는 [법 준수 문서13절](../LEGAL_COMPLIANCE.md#13-동의-증빙-및-선택적-자필-서명-보관-2026-10-12-구현-범위)을 따른다.
