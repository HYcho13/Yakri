# 정원 iPhone 무선 설치 시도 — 2026-10-15

## 현재 상태

- 실제 대상은 정원의 Lightning 포트 iPhone이다. 사용자의 정정 전 GreenVision을 대상으로 잘못 판단해 현재 작업 트리의 YakRi 개발용 iOS release `1.0.0(6)`을 GreenVision에 업데이트 설치했다. GreenVision 설치 목록 `1.0.0(6)`과 원격 실행 요청 성공을 확인했다. 앱 제거와 데이터 초기화는 수행하지 않았다.
- 정원 iPhone은 iPhone 14 Pro, iOS 26.6.2이며 사용자 확인상 개발자 모드 메뉴가 없다. `devicectl list devices`, `flutter devices`, Xcode Device Hub 기기 목록에 없다. Device Hub의 **Pair Nearby Device** 화면은 `Waiting to pair` 상태이며 `devicectl manage pair --device iPhone`도 기기를 찾지 못했다.
- 따라서 정원 iPhone에는 앱을 설치하지 않았고, 설치·실행 성공으로 보고하지 않는다.

## 준비된 빌드

- 현재 작업 트리 Flutter 포맷 검사·정적 분석 통과, `flutter test --no-pub --reporter compact` 296개 통과.
- iOS release `1.0.0(6)` 빌드(86.2MB), `codesign --verify --deep --strict` 통과.
- 내장 개발 프로비저닝은 2026-10-16 18:24:23 KST 만료이며 확인된 기기 2대만 포함한다. 정원 iPhone이 발견되면 기기 등록·서명 갱신 후 해당 기기를 지정해 다시 빌드해야 한다.

## 연결을 위한 다음 단계

- [Apple Device Hub 안내](https://developer.apple.com/documentation/xcode/pairing-your-devices-with-your-mac)에 따르면 iOS 27 이상은 같은 Wi-Fi에서 첫 무선 페어링을 지원하고, iOS 26.6.2는 첫 페어링에 케이블이 필요하다. USB-C↔Lightning 케이블 또는 호환 어댑터로 이 Mac에 한 번 연결해 기기에서 `이 컴퓨터를 신뢰`를 승인한다. 이후 개발자 모드를 켜고 같은 네트워크에서 무선 연결을 확인한다.
- 대상이 Xcode Device Hub에 나타나면 정원 기기 이름·UDID를 대조한 뒤 무선 페어링, 프로비저닝 갱신, 설치 목록과 앱 실행을 확인한다.

## iOS 27 업데이트 후 재확인

- 사용자는 정원 iPhone 14 Pro를 iOS 27.0으로 업데이트했다고 알렸다. 따라서 Apple 안내상 첫 무선 페어링을 시도할 수 있다. 위 iOS 26.6.2/케이블 설명은 업데이트 전 상태다.
- 이 Mac의 `devicectl list devices`와 `flutter devices`에는 아직 정원 iPhone이 없다. Device Hub에서 **Pair Nearby Device**를 다시 열었으나 `Waiting to pair`가 유지됐다. 정원 iPhone의 잠금 해제, 동일 Wi-Fi 연결, 개발자 모드/신뢰 팝업 상태를 사용자에게 확인 요청했다.
- [Apple 개발자 모드 안내](https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device)에 따르면 첫 페어링을 시작하기 전까지 개발자 모드 메뉴가 표시되지 않을 수 있다. 현재 기기 발견·페어링·프로비저닝·설치·실행은 미완료다.
