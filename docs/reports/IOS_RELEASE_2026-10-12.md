# 약리 iOS 무선 릴리즈 (설치 기기: GreenVision) — 2026-10-12

## 빌드·품질 검사

- 최신 patient_app 소스, 기존 비공개 `.env.auth.json`, release 모드. 앱 소스·인증키·시연 설정을 변경하지 않았다.
- Dart 포맷212파일 변경0, analyze 오류0, Flutter 테스트261개 통과.
- iOS 서명 빌드33.3초·76.3MB, codesign strict/deep 검증 통과.
- Bundle ID `kr.ac.daelim.yakri.yakriPatient`, 버전1.0.0(1).
- 빌드 로그 `/private/tmp/yakri-ios-build-20261012.log`, 테스트 `/private/tmp/yakri-ios-tests-20261012.log`.

## 무선 설치 경과

- GreenVision iPhone16 Pro Max·iOS27.0, paired/localNetwork/개발자 모드 enabled 확인.
- 직접 설치는60초 timeout. 기기 세부 조회는 성공했으나 앱 조회는 멈췄다.
- Flutter install 대체 경로에서 기본 선제 제거 동작이 확인되어 중단했다. 이후 Device Hub에 약리가 보이지 않았으므로 기존 앱 제거가 진행된 것으로 판단한다. 기기 내 로그인/로컬 설정 초기화 가능성이 있다. 서버 계정·권한·자료는 수정하지 않았다.
- 사용자가 같은 Wi-Fi와 화면 잠금 해제를 확인한 뒤 직접 설치 재시도. Device Hub 전송 진행률3%→12% 확인했으나60초 제한으로 중단됐다.
- 선제 제거 없는 직접 설치의 대기시간을300초로 늘린 뒤 설치 성공. 설치 sequence4224, bundle ID 일치. Mac 개발자 연결 서비스 재시작은 하지 않았다.

빌드 성공·전송 진행과 실제 설치 완료/실행/화면 QA를 구분한다.

## 최종 설치·실행 결과

**무선 설치와 실행 완료.** 사용자의 개발자 신뢰 직접 확인 후 재실행 성공, PID44611.

- 설치 JSON: `/private/tmp/yakri-ios-install-final-20261012.json`, outcome success.
- 실행 JSON: `/private/tmp/yakri-ios-launch-trusted-20261012.json`, outcome success.
- 최초 실행은 기기 보안(Security: 서명/권한/프로파일 신뢰)으로 거절됐다. 프로파일 유효기간·기기 포함·App ID·codesign 검증은 정상. 사용자가 아이폰에서 개발자 신뢰를 완료한 뒤 같은 바이너리 실행 성공.
- 개발 프로파일 만료: 2026-10-16 09:24:23 UTC(18:24:23 KST). 이후 사용에는 재서명/설치 필요. App Store/TestFlight 배포가 아니라 개발 서명된 release 모드 실기기 설치다.
- 재설치 과정으로 로컬 로그인·설정이 초기화될 수 있다. 서버 계정·권한·사용자 자료는 수정하지 않았다.
- 이번 완료 범위는 빌드/서명/설치/프로세스 실행이다. 실제 앱 화면 외관, 로그인, 앱↔담당자 웹 문의 왕복은 별도 QA다.
