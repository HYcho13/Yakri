# 추형우 iPhone 18 Pro Max 설치 (2026-10-22)

## 설치 결과

- 사용자 요청 대상 iPhone 18 Pro Max(기존 형우 기기, UDID 끝1400A)의 paired/available 연결 확인.
- 최신 작업 트리를 iOS release1.0.0(17)로 대상 지정 빌드. 기존 앱 삭제 없이 업데이트 설치2648.
- 설치 앱 목록1.0.0/17 확인 및 원격 실행 성공. 다른 기기에 설치하거나 DB를 수정하지 않았다.
- 실제 로그인·문의 전송·모의 응답 표시 조작 QA는 사용자가 확인해야 한다.

## 검증·서명

- Flutter326개 테스트·정적 분석 통과, Xcode BUILD SUCCEEDED.
- codesign deep/strict 검증 통과. embedded profile에 대상 기기 포함, 앱 식별자와 빌드17 확인.
- 현재 사용된 개발 프로파일 만료: **2026-10-23 18:35:58 KST**. 빌드를 새로 했지만 프로파일 유효기간은 연장되지 않았다. 이후 발표에는 재서명 필요.

## 산출물

- 앱: /private/tmp/yakri-hyungwoo-release-17/Build/Products/Release-iphoneos/Runner.app
- 로그: /private/tmp/yakri-hyungwoo-build-17.log, yakri-hyungwoo-tests-17.log, yakri-hyungwoo-analyze-17.log
- 설치/실행 JSON: /private/tmp/yakri-hyungwoo-install-17.json, yakri-hyungwoo-launch-17.json

서버 자동 응답·시연 범위는 [자동 응답 보고서](DEMO_AUTO_REPLY_2026-10-16.md)를 따른다. 설치·실행 성공은 실제 약사 응답이나 전체 기기 QA의 완료를 뜻하지 않는다.
