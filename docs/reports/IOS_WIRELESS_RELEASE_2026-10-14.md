# GreenVision iOS 무선 설치 시도 — 2026-10-14

## 현재 결과

최신 앱 코드를 iOS `release`로 빌드했지만 **GreenVision 설치·실행은 미완료**다. `xcrun devicectl`에서 기기가 `paired`이나 `unavailable`이며, 직접 설치 요청은 CoreDevice 오류 `4016`으로 전송 전에 거절됐다. 기존 10-12 설치 결과를 이번 버전 설치로 취급하지 않는다.

## 확보한 산출물과 검사

- 산출물: `apps/patient_app/build/ios/iphoneos/Runner.app`, 앱 버전 `1.0.0(1)`, 약 86.2MB. 빌드 시 `.env.auth.json`을 참조했으며 키 값은 기록하지 않았다.
- `flutter analyze` 문제 없음, `flutter test` 285개 통과, `codesign --verify --deep --strict` 통과. 프로비저닝에 GreenVision이 포함되고 만료는 **2026-10-16 18:24 KST**다.
- 기기: GreenVision iPhone 16 Pro Max, iOS 27.0, Developer Mode 활성, 이전 페어링 유지. 마지막 연결은 10-12이며 이번 검사에서는 `unavailable`.
- Mac은 대림대 기업용 Wi‑Fi에 연결되어 있다. Bluetooth에는 GreenVision이 가까운 기기로 보이지만, 현재 Wi‑Fi에서 Xcode 무선 연결 광고는 확인되지 않았다. 동일 Wi‑Fi의 클라이언트 간 발견/통신 제한 여부는 확정하지 못했다. CoreDeviceService를 1회 재시작해도 상태가 바뀌지 않았다. 이전 10-12에는 아이폰 핫스팟에 Mac을 연결하자 무선 연결이 복구됐지만, 이번에는 사용자가 핫스팟 사용이 어렵다고 답했다.

## 이어서 실행

1. 두 기기를 기기 간 통신을 허용하는 일반 Wi‑Fi에 연결하거나, 가능하면 USB로 잠깐 재페어링한 뒤 무선 연결 상태를 다시 확인한다.
2. `xcrun devicectl list devices`에서 GreenVision이 `available (paired)`로 보일 때만 `xcrun devicectl device install app --device GreenVision apps/patient_app/build/ios/iphoneos/Runner.app`을 실행한다.
3. 설치 성공 식별자와 앱 프로세스 실행 결과를 확인하고, 실제 iPhone 화면에서 새 처방전 가림 미리보기와 로그인·선택 서명 흐름을 별도 확인한다.

설치 요청이 `4016`으로 실패했으며 앱 데이터 삭제나 기존 앱 제거는 하지 않았다.
