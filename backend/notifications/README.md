# 약국 문의 푸시 전송 코어 초안

`dispatch.ts`는 **서버 전용 작업자**의 전송 정책이다. 후속 작업으로 장치 등록·비공개 DB outbox, 비공개 worker/스케줄러 인증 경계, FCM HTTP v1 공급자 어댑터가 로컬에 구현되었다. `ready()`가 false이면 어떤 작업이나 토큰도 조회하지 않는다. 현재 운영 키·스케줄러·DB 설정은 적용되지 않았으며 실제 기기 백그라운드 전달은 미검증이다. [현재 outbox/worker 상태](OUTBOX.md)와 [앱·기기 등록 검증 보고서](../../docs/reports/STAFF_NOTIFICATION_2026-11-17.md)를 우선한다.

## 채워야 할 운영 계약

1. 승인된 약국 담당자만 알림 수신을 명시적으로 켠 뒤 자신의 기기 토큰을 인증 API를 통해 등록한다. 계정·약국·기기 연결은 서버가 확인하며 토큰은 비공개로 보관하고 클라이언트나 로그에 노출하지 않는다. 토큰 갱신/무효화, 로그아웃·권한 철회·계정 삭제와 약국 변경에서 등록 해제한다.
2. 서버 트랜잭션 안에서 신규 문의와 outbox 사건을 함께 생성한다. 발송 작업자는 DB로부터 사건을 읽으며 외부 요청자가 기기 토큰·계정·약국·메시지를 지정하지 못한다. 시연 데이터와 실제 문의 출처도 구분한다.
3. 저장소 구현은 각 `(job_id, device_id)`에 원자적 유일성/리스·만료·재시도 상태를 보장하고, 발송 직전에 문의 미처리 상태·활성 소속·알림 동의·유효한 기기 토큰을 재확인한다. DB 구현 및 검사는 [outbox 기록](OUTBOX.md)에서 확인한다.
4. 코어는 100개 초과 대상을 거부한다. 더 큰 약국은 반복·페이징과 각 페이지의 재검사를 구현해야 한다. 외부 공급자 성공 후 DB 반영 전 프로세스가 종료될 수 있으므로 전송은 적어도 한 번일 수 있고 `collapseKey`는 중복 완화에만 사용한다. 정확히 한 번 발송으로 광고하지 않는다.
5. 페이로드는 고정된 일반 안내만 포함한다. 사용자·약품·처방·약국명·재고 등은 띄우지 않는다. 알림 탭 후 앱은 로그인·현재 권한을 다시 확인하고 목록을 조회한다. 권한 철회와 외부 공급자 전송 사이의 완전한 원자성은 보장할 수 없다.
6. 사용자에게 사전 설명 후 OS 권한을 요청한다. iOS는 App ID Push capability·서명 entitlement·APNs 토큰 등록 및 전송 서버 인증이 필요하다. Android는 FCM 프로젝트/설정·토큰 등록 및 전송 서버 인증이 필요하다. FCM을 iOS에도 사용하면 APNs 인증키를 Firebase에 등록해야 한다. 키·서비스 계정 자격은 서버 비밀로만 보관한다.
7. 네트워크 실패·토큰 무효·서버 재시작·동시 작업·권한 철회·세션 변경·사용자 수신 거부·잠금 화면 개인정보·앱 종료 후 전달을 실기기에서 검증한다. 5초 화면 polling은 앱이 보이지 않을 때 푸시의 대체 수단이 아니다.

[Apple APNs 등록](https://developer.apple.com/documentation/usernotifications/registering-your-app-with-apns.md) · [Firebase Flutter 설정](https://firebase.google.com/docs/cloud-messaging/flutter/get-started) · [Firebase 가격](https://firebase.google.com/pricing) (FCM은 확인 당시 무과금 표시, 다른 서버·계정 비용은 별도).

검사: `deno test backend/notifications/dispatch_test.ts` / `deno lint backend/notifications/dispatch.ts backend/notifications/dispatch_test.ts`. 이는 주입한 가짜 저장소·공급자 검증이며 실 DB·실제 알림 송신이 아니다.
