# 추형우 iPhone 무선 릴리즈 — 2026-10-15

## 결과

- 대상: ‘추형우의 iPhone’, iPhone 18 Pro Max, iOS 27.0.1, UDID 끝 `400A`. GreenVision 또는 조혜연 기기와 구분해 확인했다.
- USB-C로 최초 신뢰·페어링하고 개발자 모드를 활성화했다. 케이블 분리 후 `flutter devices`에서 `추형우의 iPhone (wireless)`를 확인했다.
- 현재 작업 트리로 개발용 iOS release `1.0.0(7)`을 빌드했다. 대상 기기를 포함해 Xcode 자동 서명을 갱신한 앱을 무선 설치했다. `devicectl` 설치 성공(`databaseSequenceNumber=2028`), 기기 앱 목록에서 YakRi `1.0.0(7)` 확인.
- 첫 원격 실행은 기기에서 개발자 서명을 아직 신뢰하지 않아 거부됐다. 사용자가 iPhone에서 개발자를 신뢰한 뒤 YakRi 아이콘으로 앱이 열리는 것을 직접 확인했다. 이후 원격 재실행은 CoreDevice 연결 상태 오류 4016으로 실패했으므로 자동화된 지속 실행 근거는 없다.

## 빌드와 서명

- `dart format --output=none --set-exit-if-changed lib test integration_test`: 변경 없음.
- `flutter analyze --no-pub`: 문제 없음.
- `flutter test --no-pub --reporter compact`: 300개 통과.
- `flutter build ios --release --no-pub --build-number=7 --dart-define-from-file=.env.auth.json`: 성공, 86.2MB.
- `xcodebuild -workspace Runner.xcworkspace -scheme Runner -configuration Release -destination 'platform=iOS,id=00008160-0009786E2021400A' -allowProvisioningUpdates -allowProvisioningDeviceRegistration -quiet build`: 성공. 대상 전용 서명 프로파일에 추형우 기기 UDID 포함 확인.
- 새 프로파일 만료: **2026-10-22 12:27 KST**. 권한 있는 환경에서 `codesign --verify --deep --strict` 통과.
- 현재 작업 트리에는 커밋되지 않은 약봉투 OCR 등 앱 변경이 포함돼 있다. 이 설치는 해당 작업 트리 빌드이며 App Store/TestFlight 배포가 아니다.

## 남은 실기기 QA

- 로그인·세션 유지, 실제 처방전/약봉투 촬영과 OCR 정확도, 품목 수동 선택·다품목 문의, 담당자 웹 응답, 선택 동의·서명 열람/삭제는 이번 설치에서 조작 검증하지 않았다.
- 개발 서명 만료 이후 시연에는 재서명·재설치가 필요하다.
