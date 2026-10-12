# 로그인 UI 포함 iPhone 릴리즈 — 2026-10-12

## 준비 완료

- 중앙 로그인·큰 심볼·고운바탕 브랜드 포함 release 빌드31.5초·84.7MB.
- codesign strict/deep 검증 PASS, bundle ID `kr.ac.daelim.yakri.yakriPatient`.
- 앱 번들의 GowunBatang-Regular.ttf가 원본과 SHA256 일치.
- 같은 소스의 Flutter264개·분석 오류0·포맷 통과 및 Simulator 실제 UI 확인은 [로그인 UI 보고서](AUTH_LOGIN_LAYOUT_2026-10-12.md) 참조.
- 빌드 로그 `/private/tmp/yakri-auth-login-release-build-20261012.log`.

## 연결 대기 경과

GreenVision은 paired지만 CoreDevice 직접 조회와 Device Hub 모두 unavailable. 사용자 Wi-Fi 재연결과 Mac CoreDeviceService1회 재시작 후에도 tunnelState unavailable이었다. 기존 앱을 제거하거나 설치 전송을 시작하지 않았다. USB 연결을 사용자에게 요청했다. 실제 설치·실행 결과는 연결 후 추가한다.

## USB 연결 후 설치 결과

- 사용자 케이블 연결 후 GreenVision available(paired) 재확인.
- 기존 앱 선제 제거 없이 직접 업데이트 성공. 설치 sequence4232, bundle ID 일치.
- 설치 JSON `/private/tmp/yakri-login-ui-install-20261012.json`, outcome success.
- 최초 실행은 기기 잠금(Locked)으로 거절됐다. 사용자 잠금 해제 후 실행 재확인 대기이며, 서명/설치 실패와 구분한다.

## 최종 설치·실행 확인

사용자 케이블 연결 후 설치4232와 실행PID45584를 확인했다. 잠금 상태의 첫 실행 실패 후 재시도 outcome success. 중앙 로그인·고운바탕 포함84.7MB release가 GreenVision에 반영됐다. 직접 업데이트로 기존 앱 선제 제거는 하지 않았다.

실행 JSON: `/private/tmp/yakri-login-ui-launch-retry-20261012.json`. 이번 결과는 설치·프로세스 실행이며 실제 계정 문의 왕복/효익 QA와 구분한다. 개발 서명 유효기간은 기존 [릴리즈 기록](IOS_RELEASE_2026-10-12.md)을 따른다.
