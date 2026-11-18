# 조혜연 iPhone 17 Pro 설치 (2026-10-22)

## 결과

- 사용자 확인 대상: 조혜연 iPhone 17 Pro(UDID 끝3401C). paired/available 연결 확인.
- 기존 형우 빌드17 프로파일에는 대상이 없어 혜연 기기를 지정해 최신 소스로 release1.0.0(17)을 다시 빌드했다.
- Xcode BUILD SUCCEEDED, codesign deep/strict 검증 통과. 새 embedded profile의 대상 포함·앱 식별자·빌드17 확인.
- 기존 앱 삭제 없이 업데이트 설치2008, 설치 앱 목록1.0.0/17 확인.
- 최초 실행은 iOS 개발 서명 보안 오류로 차단됐다. 사용자가 개발자 신뢰를 허용했다고 알린 뒤 원격 실행 재시도 성공.
- **프로파일 만료: 2026-10-29 10:27:25 KST.** 이 날짜는 혜연 빌드에 해당하며 다른 기기의 유효기간은 연장하지 않았다.

## 검증 범위

동일 최신 소스의 앱326개·정적 분석은 직전 형우 빌드17 작업에서 통과했다. 이번 작업은 대상별 서명·빌드·설치·실행 검증이며 새로운 기능·DB·계정 변경은 없다. 실제 로그인·카메라·새 문의→모의 응답의 기기 조작 QA는 사용자가 확인해야 한다.

## 산출물

- 앱: /private/tmp/yakri-hyeyeon-release-17/Build/Products/Release-iphoneos/Runner.app
- 빌드 로그: /private/tmp/yakri-hyeyeon-build-17.log
- 설치/신뢰 후 실행 JSON: /private/tmp/yakri-hyeyeon-install-17.json, yakri-hyeyeon-launch-trusted-17.json
