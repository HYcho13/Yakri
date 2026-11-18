# 약사 새 문의 안내 및 푸시 준비

2026-11-17. NEXT-06/PF12-04·06. 실제 기기 백그라운드 푸시는 아직 활성화·배포·검증되지 않았다. 사용자는 Apple Developer Program 미가입을 확인했으며, 무료 iOS Live Activity 로컬 프로토타입은 별도 담당자가 작업한다. 잠금·백그라운드에서 새 문의가 자동으로 갱신된다고 가정하지 않는다.

## 후속 구현·최신 검증

- 화면이 보일 때의 배너/선택적 소리는 아래 초기 구현 그대로 유지한다. 별도 iOS Live Activity나 원격 FCM을 이 전경 알림으로 대체했다고 표시하지 않는다.
- 사용자 승인으로 별도 Firebase **Spark 프로젝트와 iOS·Android 앱 등록**이 이루어졌고 결제 비활성 상태를 확인했다. 공개 클라이언트 빌드 설정은 저장소 밖 기기 로컬에 있으며 기본 푸시 플래그는 false다. 서비스 계정 키·APNs 인증키·운영 worker/Vault 설정은 만들거나 활성화하지 않았다.
- 고정 버전 `firebase_core 5.2.0`, `firebase_messaging 17.1.0`을 사용한다. Android/iOS의 Firebase Messaging 자동 초기화를 빌드 설정에서 끄고, 설정·빌드 플래그가 없으면 Firebase 초기화나 OS 알림 권한을 요청하지 않는다. 승인된 해당 약국 소속 확인 → 사용자의 별도 설명/동의 → OS 권한 → Firebase의 `register`/`onRegistered` FID 취득·갱신 → 인증 RPC로 등록한다. FID 원문은 앱 자체 저장소에 저장하지 않는다.
- iOS APNs capability 파일 `Runner/Runner-Push.entitlements`은 **기본 서명에 연결하지 않았다**. 사용자에게 Apple Developer Program 가입이 없으므로 네이티브 iOS 원격 푸시는 현재 활성화할 수 없다. 유료 프로그램 가입이나 APNs 키 발급은 수행하지 않았다.
- Android에서는 `YAKRI_ENABLE_STAFF_PUSH_NATIVE=true`와 `YAKRI_FIREBASE_ANDROID_CONFIG` 로컬 파일 경로를 둘 다 명시한 빌드에서만 Firebase 공개 설정을 빌드 자원으로 주입한다. 기본 빌드는 자원을 넣지 않는다. `aapt2`로 기본 자원 미포함 및 선택 빌드의 네 필드 일치를 값 출력 없이 검사했다. Android 알림 권한과 Firebase 자동 등록 OFF 메타데이터도 추가했다. 리소스 빌드는 양쪽 성공했으나 최종 APK·실기기 수신은 검사하지 않았다. 사용자별 Dart 실행 플래그도 기본 false이며, 기기 등록을 활성화하려면 공급자·서버·명시적 동의가 모두 준비되어야 한다. 빌드 설정 변경을 안정적으로 반영하려면 추후 최초 실기기 빌드에서 Gradle configuration cache를 끄고 생성 자원과 실제 계정 설정 일치를 재검증한다.
- 암호화된 FCM 기기 등록/해제 migration `20261117112616_staff_push_device_registration.sql`: 활성 로그인 세션·인증 이메일·명시적 승인 약국 소속·별도 동의·`expected_owner_id`를 서버 검증하며, 일반 관리자/운영자 권한만으로 타약국 토큰을 등록하지 못한다. 서버 Vault 키가 없거나 정확히 하나가 아니면 failclosed한다. 로컬·운영 Vault는 키 이름에 고유 인덱스가 있어 실제 중복 취약점은 확인되지 않았다. 사용자당 10기기·약국당 100기기 제한은 owner→pharmacy 순서의 트랜잭션 락으로 검사하고, 세션/계정 삭제 시 기기 행도 삭제한다.
- 실제 로컬 GoTrue 로그인→PostgREST RPC에서 합성 약사의 자기 약국 등록, 타 계정 접근 거부, 로그아웃 세션 삭제와 기기 행 연쇄 삭제를 검증했고 생성한 테스트 사용자·약국·Vault 키·RPC/테이블은 정리했다. 추가 SQL 롤백 테스트에는 승인 약사(전역 운영자 아님), 승인 프로젝트 소속, 전역 운영자 단독 거부, 동의/암호화/계정 전환·토큰 교체·철회·100기기 제한이 포함된다. `scripts/qa_staff_push_local.py`, `backend/supabase/tests/staff_push_device_registration.sql`.
- 서버 내부 FCM HTTP v1 어댑터는 서버 전용 서비스 계정 RSA 서명→OAuth 교환, `message.fid` 표적, 공통 collapse key `yakri-staff-inquiries`, 고정된 개인정보 없는 문구와 기본 알림 소리만 사용한다. 전송 주소는 Google 고정 HTTPS, 비밀값은 로그/앱에 넣지 않으며 미등록 FID만 삭제하고 임시 오류는 재시도한다. 단위 및 실제 dispatch와 연결한 가짜 HTTP 테스트를 통과했다. FCM 처리 성공 뒤 기록 전 중단 시 알림은 중복될 수 있고, 여러 문의 알림이 하나로 합쳐질 수 있다.
- 계정 전환/로그아웃을 약사 화면이 닫힌 뒤에도 감지하도록 SupabaseClient별 공유 manager를 쓴다. 로그아웃 전 등록 해제와 FCM unregister를 best-effort로 시도하며, 네트워크·제공자 실패는 로그아웃을 막지 않는다. 계정 삭제 성공 뒤에는 이미 서버 계정/세션이 삭제된 점을 반영해 로컬 FCM과 동의를 별도 정리하고 기존 `PendingDemoRequests.clearOwner` 예외 처리는 보존한다. 오프라인에서 서버와 FCM 양쪽 철회가 모두 실패하면 즉시 철회까지 보장하지 못하며 작업자는 발송 직전 세션·소속을 다시 검사해야 한다.
- 기기 등록 요청을 보내기 **전에** 보안 저장소에 opt-in `pending` 상태를 기록하고, 서버 성공을 확인한 경우에만 `confirmed`로 바꾼다. 응답 유실과 해제 실패가 겹치면 ‘등록 상태 확인/끄기’로 남겨 다시 정리할 수 있다. 식별자/FID 원문은 저장하지 않는다.
- 기기 알림 끄기·계정 전환·권한 철회 시에는 네트워크 처리 전에 계정별 `off` 마커와 기기 단위 철회 장벽을 보안 저장소에 기록한다. 중단/오프라인 실패 뒤 재시작해도 재등록하지 않고 철회를 재시도하며, 이전 계정 FID 철회가 미확인인 동안 다른 계정의 기기 등록을 진행하지 않는다. OS 보안 저장소 기록 자체와 서버/FCM 철회가 모두 실패한 상황의 외부 상태까지 보장하지 않는다.
- Android는 FID 수동 등록 중에도 native auto-init을 계속 끈다. iOS의 현재 FlutterFire 플러그인은 APNs 연결을 위해 일시적으로 auto-init을 켠 뒤 FID를 얻으면 다시 끈다. 기존 등록은 유지하되 다음 앱 시작에서는 이전 동의·off 마커·세션/소속을 확인한 후 수동 재등록한다. 앱이 종료된 동안의 FID 변경과 실제 백그라운드 전달은 기기에서 아직 검증하지 않았다.

### 최신 검사와 남은 조건

- Flutter 알림·계정 전환·취소 경합·태블릿 회귀 관련 **36개 통과** 후 추가 보완한 사용 중지/소속 철회 후 재시작·계정 전환 manager 및 로그아웃 helper **24개 통과**, 담당 파일 정적 분석 통과. 실제 OS 권한·기기 소리·앱 종료 중 전달은 별도다. 이후 사용자·약사 UI 6개 파일 **72개 통과**: 설정 거절 전용 안내/설정 열기와 320px·2배 글자 밝기별 동의 모달을 포함한다. 가짜 OS 콜백이므로 실제 설정 앱 진입은 별도다. [앱 UI 감사](APP_UI_UX_AUDIT_2026-11-17.md).
- FCM OAuth 서명·HTTP payload·에러와 실제 dispatch→FCM 어댑터 연결에 대한 가짜 HTTP 4개 및 dispatch 6개 통과. 실제 Google 네트워크 송신은 하지 않았다.
- 로컬 DB 기기 등록 롤백 및 실제 Auth/PostgREST QA 통과. worker/outbox 및 scheduler의 별도 구현과 검사는 [outbox 기록](../../backend/notifications/OUTBOX.md)을 확인한다. 설정을 켜거나 서버에 배포하지 않았다.
- 최종 iOS native 통합 빌드는 Live Activity 병렬 구현을 합친 후 실행한다. Android 자원 빌드만 통과했고 서명 APK·실제 Android FCM 수신은 미확인이다.
- Firebase 서비스 계정 서버 비밀·대상 프로젝트 설정·worker/scheduler 활성화·키 회전·비용 모니터링·기기 토큰 정리·실기기 송수신이 남아 있다. iOS의 유료 APNs 의존 경로와 별도인 무료 홈 화면 웹 푸시/로컬 Live Activity는 다른 담당자가 검토·구현 중이다.

## 초기 전경 구현 당시 기록


## 이번 구현

- 약국 문의함이 실제로 화면에 보이고 앱이 활성 상태일 때, 해당 약국의 성공한 5초 주기 조회를 비교한다. 최초 로드와 약국 전환은 알림 없는 기준점으로 삼고 이후 생성 시각과 문의 ID가 확인된 새 미수신 문의만 화면 배너로 표시한다.
- 같은 문의는 반복해서 소리를 내지 않는다. 지연된 옛 페이지 항목, 생성 시각 미확인, 취소·만료·응답 완료 항목은 새 도착으로 추정하지 않는다. 실패한 조회는 기준점을 변경하지 않는다.
- 배너에는 건수만 표시하고, 사용자가 ‘확인’을 누르면 배너만 지운다. 수신 확인이나 답변 처리로 바뀌지 않는다. 선택적 소리는 기본 꺼짐이며 현재 화면에서만 사용한다. 소리 스위치는 화면 세션 내 상태다.
- 다른 화면에 가려졌거나 앱이 백그라운드면 polling/소리를 실행하지 않는다. 돌아온 후 조회 시 놓친 신규 항목이 확인되면 그때 표시할 수 있다. 조회 한도는 기존 서버의 최근 50건으로, 전 약국·전체 건수 또는 누락 없는 전달을 보증하지 않는다.
- 초기에는 `backend/notifications/dispatch.ts`에 미설정 시 차단·승인 재확인·일반 문구·리스 계약을 가진 전송 정책만 작성했다. 이후 로컬 token RPC·공급자·outbox/worker를 추가했으며 최신 상태는 위와 [outbox 기록](../../backend/notifications/OUTBOX.md)을 따른다.

## 검사

- `test/foreground_inquiry_alerts_test.dart`: 최초 기준점, 신규·중복·예전 항목·시간 누락·응답된 문의·약국 전환 검사 3개.
- `test/staff_foreground_alert_test.dart`: 위젯에서 소리 켜기, 신규 문의 안내, 중복 방지, 다른 화면으로 이동 중 무음과 복귀 후 알림 검사 1개. SystemSound는 테스트 채널 가짜 호출로 검사했으며 실제 기기 소리를 확인하지 않았다.
- 위 4개 및 기존 태블릿/갱신 검사를 포함한 관련 Flutter 16개 통과. 대상 Dart 분석과 포맷 통과.
- 송신 정책 6개 Deno 테스트·타입·lint 통과. 가짜 저장소·가짜 공급자 기반이므로 실제 APNs/FCM·DB·네트워크 결과가 아니다.

## 초기 조사 당시의 푸시 과제

초기 조사 당시 Firebase 기기 설정 파일, APNs push entitlement, 푸시 토큰 등록/발송 경로를 확인하지 못했다. 현재 별도 entitlement 템플릿과 등록/발송 로컬 구현은 있으나 실제 iOS 서명·운영 인증·푸시 활성화/실기기 검증은 없다. iOS의 실제 푸시는 [Apple 공식 설명](https://developer.apple.com/documentation/usernotifications/registering-your-app-with-apns.md)대로 App ID capability·APNs 등록 및 기기 토큰·공급자 서버가 필요하다. FCM을 iOS에 쓰는 경우 [Firebase 공식 안내](https://firebase.google.com/docs/cloud-messaging/flutter/get-started)에 따라 Firebase 설정과 APNs 인증키 등록도 필요하다. Android는 FCM 프로젝트와 장치 등록이 필요하다. [Firebase 요금표](https://firebase.google.com/pricing)는 확인 당시 FCM을 무과금으로 표시하지만, 외부 서버·계정의 전체 비용까지 무과금이라고 단정하지 않는다.

초기 조사 시에는 계정별 토큰 등록/갱신/삭제, 소속별 수신자 선정, outbox, 공급자 어댑터 등이 없었다. 이후 위에 적은 범위로 로컬 구현·테스트했으며, 운영 키/스케줄러 설정과 실기기 토큰·알림 권한·백그라운드/앱 종료 전달 및 실패 복구의 실제 검증은 여전히 남았다. 실제 약사의 업무 효과·알림 방해와 iOS/Android 운영 전달은 미검증이다. 이 초기 구현 당시 Firebase 프로젝트·APNs 자격·유료 기능·배포·운영 DB를 생성/수정하지 않았다. 이후 사용자 승인으로 결제 비활성 Spark 프로젝트와 플랫폼 앱만 생성된 최신 상태는 위에 기록한다.
