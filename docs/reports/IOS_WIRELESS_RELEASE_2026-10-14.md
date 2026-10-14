# GreenVision iOS 무선 설치 결과 — 2026-10-14

## 현재 결과

최신 앱 코드를 iOS `release`로 빌드해 **GreenVision에 무선 설치·실행했다**. 기기 연결이 `available (paired)`로 복구된 뒤 설치 `databaseSequenceNumber=4352`가 반환됐다. 설치 목록에서 YakRi `1.0.0(1)`을 확인했고, 실행 프로세스 `Runner` PID `56480`이 기기에서 조회됐다. 기존 10-12 설치 이력과 구분되는 이번 설치 결과다.

## 확보한 산출물과 검사

- 산출물: `apps/patient_app/build/ios/iphoneos/Runner.app`, 앱 버전 `1.0.0(1)`, 약 86.2MB. 빌드 시 `.env.auth.json`을 참조했으며 키 값은 기록하지 않았다.
- `flutter analyze` 문제 없음, `flutter test` 285개 통과, `codesign --verify --deep --strict` 통과. 프로비저닝에 GreenVision이 포함되고 만료는 **2026-10-16 18:24 KST**다.
- 기기: GreenVision iPhone 16 Pro Max, iOS 27.0, Developer Mode 활성, 이전 페어링 유지. 처음에는 `unavailable`이었으나 사용자 네트워크 조정 뒤 `available (paired)`로 복구됐다.
- Mac은 대림대 기업용 Wi‑Fi에 연결되어 있다. Bluetooth에는 GreenVision이 가까운 기기로 보이지만, 현재 Wi‑Fi에서 Xcode 무선 연결 광고는 확인되지 않았다. 동일 Wi‑Fi의 클라이언트 간 발견/통신 제한 여부는 확정하지 못했다. CoreDeviceService를 1회 재시작해도 상태가 바뀌지 않았다. 이전 10-12에는 아이폰 핫스팟에 Mac을 연결하자 무선 연결이 복구됐지만, 이번에는 사용자가 핫스팟 사용이 어렵다고 답했다.

## 연결·실행 이력

1. 처음에는 직접 설치 요청이 CoreDevice 오류 `4016`으로 전송 전에 거절됐다. 연결 서비스 재시작만으로 해결되지는 않았다.
2. GreenVision이 `available (paired)`로 보인 뒤 같은 서명 빌드를 무선 설치했다. 설치 명령이 `App installed`와 번호 `4352`를 반환했다.
3. 첫 실행 요청은 아이폰 화면 잠금 때문에 거절됐다. 사용자가 잠금을 해제한 뒤 다시 실행했고, `devicectl`이 성공을 반환했다. 기기 프로세스 목록에서 PID `56480`을 확인했다.

## 남은 실기기 QA

사용자가 실제 iPhone 화면에서 새 처방전 전체 가림 미리보기, 로그인·선택 서명, 문의 왕복을 조작해 확인하는 검사는 설치·프로세스 실행과 별도다. 앱 데이터 삭제나 기존 앱 제거는 하지 않았다. 현재 설치는 개발용 서명이며 App Store/TestFlight 출시는 아니다.
