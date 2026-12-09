# 약국 문의 알림: 비공개 전달 워커

## 현재 상태

기기 등록(`20261117112616_staff_push_device_registration.sql`)과 별도
대기열(`20261117113843_staff_push_outbox.sql`), FCM 전송 코어, 서버 전용
실행기가 **로컬 구현·합성 테스트**되어 있다. 사용자 승인 후 Firebase Spark
프로젝트에 iOS·Android 앱을 등록했고 부모 담당자가 결제 비활성 상태를 확인했다.
APNs 연동, FCM 서비스 계정 비밀키, 서버 실행 환경, 스케줄러, Vault 값 설정 및
운영 배포는 하지 않았다. 따라서 현재 실제 기기에 백그라운드 푸시가 전달된다고
주장할 수 없다.

사용자는 현재 Apple Developer Program에 가입하지 않았으며, 우선 시뮬레이터에서
iOS Live Activity/다이내믹 아일랜드의 로컬 프로토타입을 검토하기로 했다. 이 FCM
알림 코드에는 ActivityKit Live Activity가 구현되어 있지 않다. iOS 홈 화면 PWA
Web Push는 조사만 했고 구현·배포하지 않았다.

DB Vault의 `yakri_staff_push_enabled` 값이 명시적으로 `on`이고
`yakri_staff_push_token_key`가 존재하기 전에는 새 문의에 알림 작업을 생성하지
않는다. 실행기 또한 `STAFF_PUSH_WORKER_ENABLED=true`와 모든 서버 설정을
요구한다. 기능 활성화 전의 과거 문의는 소급해 전송하지 않는다. 프로젝트에 이미
존재할 수 있는 Vault 값·자동응답 설정·실제 문의는 변경하지 않는다.

### 환자 답변 알림과 Live Activity

환자 문의별 동의를 받은 현재 로그인 세션에 한해 답변 알림을 준비한다.
일반 알림과 ActivityKit 갱신 모두 답변 도착 상태만 전달한다.
ActivityKit 갱신에는 APNs 연동, 기기 서명 및 유효한 ActivityKit 토큰이 필요하다.
운영 활성화에는 기존 FCM 설정, `PATIENT_REPLY_SCHEDULER_SECRET`,
`PATIENT_REPLY_WORKER_ENABLED=true`, Vault의 `yakri_patient_reply_push_key`와
`yakri_patient_reply_push_enabled=on`, 그리고 비공개 예약 호출이 필요하다.
앱에서 환자 설정을 열려면 기존 Firebase 앱 설정과 함께
`YAKRI_ENABLE_PATIENT_REPLY_PUSH=true`를 넣어 빌드한다.
iOS 푸시 서명 빌드는 Runner에만
`YAKRI_RUNNER_ENTITLEMENTS=Runner/Runner-Push.entitlements`와 서명 프로필에 맞는
`YAKRI_APNS_ENVIRONMENT`를 지정한다. 실기기 수신은 이 설정을 완료한 환경에서 별도로 검증한다.

## 경계와 처리

1. 새 `demo_inquiries` 접수 시 원자적으로 작업을 기록한다. 외부에서 임의 작업
   ID를 제출하는 기능은 없다. 스케줄러 Edge 요청은 별도 비밀키로 인증하고 본문을
   받지 않는다. 알림 대기열에 사람 이름·약품명·연락처·위치·토큰 원문을 넣지
   않는다.
2. 비공개 워커는 service_role 전용 RPC로 작업을 한 건씩 임대한다. 기기 토큰은
   서버 Vault 키로 복호화하고 서버 메모리에서만 사용한다. 요청 시점과 전송
   직전마다 문의가 미수신·미응답·미만료인지, 기기 세션·사용자·정확한 약국 소속과
   프로젝트 약국 승인 상태가 유효한지 재검사한다.
3. 알림에는 `새 문의가 있어요`와 `약국 업무 화면에서 확인해 주세요.`만 넣는다.
   FCM collapse key가 동일해 여러 문의가 알림 하나로 합쳐질 수 있고, 앱에서 실제
   미처리 목록을 확인해야 한다.
4. 작업 및 기기별 lease, 만료 복구, 백오프와 최대 5회 시도를 사용한다. 확정된
   invalid FCM FID만 해당 기기 레코드에서 제거한다. 실패한 작업은 `failed`로
   남는다. 워커 실행 시 완료·실패한 7일 초과 작업을 정리한다. 워커가 중단된 동안
   정리가 자동 실행되는 것은 아니다.
5. 전송이 FCM에 수락된 직후 워커가 기록 전에 중단되면 재시도 알림이 발생할 수
   있다. collapse key는 중복을 줄이지만 exactly-once 보장은 아니다. 권한 재검사
   직후의 철회나 사용자 응답도 이미 발송 중인 알림까지 회수하지 못할 수
   있으므로, 앱에서 최신 상태를 재조회한다.
6. 기기 등록에는 명시적 사용자 동의·활성 세션·승인된 소속 약국이 필요하고 앱
   권한 거부/로그아웃 시 등록 해제가 필요하다. 약국별 대상은 한 번에 최대
   100개다. 101개 이상이면 개인정보 누출 없이 해당 작업은 실패 처리하며 현재
   자동 분할 전송은 없다.
7. Vault·알림 대기열 오류가 발생해도 문의 접수는 중단하지 않는다. 오류는
   사용자·약품·위치를 포함하지 않는 private 집계 지표만 갱신하며, SQL 경고에
   원래 요청이 기록되도록 하지 않는다.

## 사전 조건과 실행

FCM 전송·서버 비밀이 설정되기 전에는 실행하지 않는다. 실제 활성화 전 운영자가
보유한 프로젝트에 iOS/Android 앱을 등록하고, APNs 인증 키와 Firebase 연결, iOS
Push Notifications capability·서명/프로비저닝, Android 설정을 완료해야 한다.
Firebase 서비스 계정 키는 서버의 비밀 보관소에만 두고, Supabase 비밀키와 Vault
암호화 키 역시 서버 전용으로 관리한다. 비용과 할당량은 활성화 시점에 공식 문서를
확인한다.

운영 환경에서는 정확히 허용된 `https://<project-ref>.supabase.co` 호스트로만
통신한다. 비공개 실행기의 환경 값: `STAFF_PUSH_WORKER_ENABLED`,
`STAFF_PUSH_SUPABASE_PROJECT_REF`, `SUPABASE_URL`, `SUPABASE_SECRET_KEY`(또는
구형 `SUPABASE_SERVICE_ROLE_KEY`), `FCM_PROJECT_ID`, `FCM_CLIENT_EMAIL`,
`FCM_PRIVATE_KEY`. 이 값들을 앱·소스·Git·로그에 두지 않는다. 새 `sb_secret_...`
키는 `apikey`에만, 구형 JWT service-role은 호환용 `apikey`와 Bearer에 전달한다.
[Supabase 키 설명](https://supabase.com/docs/guides/getting-started/api-keys).

서비스 운영자가 비공개 스케줄러에서
`deno run --allow-env --allow-net=oauth2.googleapis.com,fcm.googleapis.com,<project-ref>.supabase.co backend/notifications/private_worker.ts`를
주기적으로 실행하도록 구성해야 한다. 표준 출력은 성공·재시도 **집계만**
포함한다. 배치·실패·최종 재시도 소진 모니터링과 경보, 실행 간격·실제 기기 권한
및 OS 전달 검증은 운영 설정 시 필수다.

## 검증과 제한

- 기기 등록 migration + outbox migration +
  `backend/supabase/tests/staff_push_outbox.sql`을 합성 계정/약국/문의 및
  트랜잭션 내 합성 Vault 비밀값으로 로컬 DB에서 실행하고 ROLLBACK했다.
- 기본 비활성, 인증 역할 직접 접근 금지/RLS, 정확한 약국·사용자/프로젝트
  소속·운영자·세션 철회, 작업/기기별 중복 임대 차단, 기간 경과 후 복구, 재시도
  예약, 수신 완료 처리 중단, 잘못된 토큰 격리, 합성 Vault 오류에도 문의 저장이
  유지됨을 확인했다.
- Deno `private_worker_test.ts`, `db_worker_test.ts`, `dispatch_test.ts`,
  `fcm_provider_test.ts` 및 Edge·Cloudflare 테스트 합계 30개 통과. FCM 요청은
  mock이며, 실제 Firebase·APNs 호출이나 실제 푸시 수신은 수행하지 않았다.
- 일반 문의와 시연 자동 응답을 구분해 검증해야 한다. 이 워커는 보내기 직전 요청
  상태를 확인하지만, 실제 사용자·약사의 수동 왕복과 알림 조합은 실기기에서 별도
  QA가 필요하다.

## 선택적 외부 예약 호출 준비

배포 전 상태의 `backend/supabase/functions/staff-push-worker`는 POST 빈 본문만
허용하고, 별도의 서버용 무작위 `STAFF_PUSH_SCHEDULER_SECRET`을 고정 시간 비교로
검사한다. 인증 실패는 워커·DB에 접근하지 않으며, 응답은 집계뿐이다. DB
`staff_push_worker_begin_tick()`은 service_role 전용 10초 전역 호출 제한을
적용한다. 프로젝트 API 키·FCM 비밀과는 다른 충분히 긴 무작위 비밀을 사용하고
Edge와 스케줄러 비밀 보관소에만 넣는다.

`backend/notifications/cloudflare-scheduler/worker.mjs`는 Cloudflare scheduled
이벤트만 처리하고 일반 HTTP 요청은 404를 반환한다. `wrangler.toml.example`의
활성화 값은 false이고 Cron 설정은 주석이다. 배포/비밀/예약 설정은 수행하지
않았다. 활성화 시 고정된 20자리 Supabase 프로젝트 ID와 Worker secret으로 위
Edge의 고정 URL만 POST하며, 리다이렉트·사용자 본문은 허용하지 않는다. 한 번에
최대 10개 작업을 하나씩 claim하며 전달 완료한 기기는 재시도 대상에서 제외한다.
비정상 종료는 lease 후 재시도하고 반복 실패 5회는 별도 failed 상태로 남는다.
수신 시점과 서버·네트워크 상태에 따라 알림이 지연·통합될 수 있으며 정확한 전달
시각이나 exactly-once를 보장하지 않는다.

Cloudflare Free의 현재 문서상 계정당 Cron 5개·100,000 requests/일, Supabase
Free의 Edge 500,000회/월(조직 합산)이 제시된다. 1분 주기만으로 월 약
43,200~44,640회의 Edge 호출이 추가된다. 다른 사용량·계정 요금제·Firebase/APNs
조건과 실제 잔여 한도는 미확인이며 무료 운영을 보장하지 않는다. 유료가 발생하지
않는 조건을 확인하기 전에는 스케줄러나 워커를 활성화하지 않는다.
[Cloudflare limits](https://developers.cloudflare.com/workers/platform/limits/),
[Supabase 사용량](https://supabase.com/docs/guides/platform/manage-your-usage/edge-function-invocations).

pg_cron/pg_net에는 스케줄러 비밀을 넣지 않는다. 현재 로컬과 운영 DB의 역할 권한
읽기 점검에서 `anon`·`authenticated` 등에 `net.http_request_queue` SELECT가
가능했다. 로컬 PostgREST의 노출 스키마는 `public,graphql_public`이며 익명
HTTP에서 net 프로필은 406이었지만, 이것이 다른 SQL 경로 또는 운영 설정의 안전을
보장하지는 않는다. Supabase도 pg_net 큐에 복호화된 요청 헤더가 일시 저장되는
위험을 안내한다.
[공식 주의사항](https://supabase.com/kb/troubleshooting/database-roles-can-read-request-headers-queued-by-pg_net-ad6357).
운영 권한은 수정하지 않았다.

추가 검사: Edge scheduler 인증·빈 POST·임의 본문 거부·오류 비노출, 실제 loopback
HTTP, Cloudflare scheduled/비활성 경로 및 워커 경로의 로컬 테스트. 실제
Firebase·APNs 수신이나 Cloudflare 예약 실행은 여전히 미검증이다.

## 실제 로컬 RPC 통합

`python3 scripts/qa_staff_push_outbox_local.py`는 외부 호스트를 거부하고 합성
세션·약국·문의·Vault 비밀을 로컬에만 생성한다. 실제 PostgREST service-role RPC를
통해 신규 문의 → outbox claim → 기기 권한 재확인 → 메모리 mock FCM 호출 1회 →
`sent`/`done` 저장을 확인했다. 즉시 두 번째 실행은 10초 tick에 의해 차단되었다.
함수·테이블·합성 사용자/자료·Vault 값은 종료 시 삭제하고, 별도 재조회로 테이블
absent·Vault 값 0개를 확인했다. Firebase에 실제 요청을 보내지는 않았다. 로컬
fixture가 이미 존재하면 작업을 시작하지 않고 다른 소유자의 자료를 발견하면
제거를 거부한다.

단위 테스트와는 별도로 실제 loopback HTTP에서 빈 POST를 확인했고,
`deno bundle`로 Edge의 공유 모듈 6개를 하나로 묶었다. Cloudflare Scheduler는
`wrangler deploy --dry-run`으로만 빌드했다. 실제 호스팅 공급자의 Edge
배포/스케줄 실행/FCM/APNs 전송은 아직 확인하지 않았다.

## 로컬 동시성 추가 확인

`scripts/qa_staff_push_outbox_concurrency.py`는 합성 계정·약국·문의와 임시 Vault
값으로 실제 두 트랜잭션을 실행했다. 같은 작업은 `SKIP LOCKED`로 다른 워커가 즉시
건너뛰었고, 같은 기기의 전달 임대 경합은 대기 후 1건만 유지됐다. 종료 시 합성
객체·값을 제거했다. 실 FCM 전송·실기기 알림은 포함되지 않는다.

## Vault 이름 방어 검증

현재 로컬·운영 Vault에는 NULL이 아닌 `name`에 대해 부분 unique 인덱스가 있어
중복 이름이 기본적으로 차단된다. 추가 방어로 outbox 활성 플래그와 기기 토큰
암호화 키가 각각 정확히 하나이며 유효해야만 알림을 사용하고, 기기 토큰 복호화
직전에도 키 개수를 확인한다. 설정이 없거나 중복·불완전한 경우 실패 닫힘이며,
문의 본문과 키는 저장하거나 로그에 출력하지 않는다.

인덱스를 제거하지 않고 별도 합성 집계 값으로 on/off 충돌·중복 키·누락·꺼짐·정상
단일 키를 테스트했다. 최신 기기 등록과 outbox migration을 결합한 로컬 롤백 SQL과
실제 로컬 PostgREST→워커→모의 전송·정리를 다시 통과했다. 이는 기존 운영
Vault에서 중복 문제가 발생했다는 뜻이 아니다.
