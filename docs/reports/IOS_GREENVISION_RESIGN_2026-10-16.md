# GreenVision 재서명·무선 업데이트 — 2026-10-16

## 결과

- 대상: 사용자 기기 GreenVision iPhone16 Pro Max. 형우·혜연 기기는 현재 unavailable이므로 이번 설치 대상이 아님.
- 기존 최신10 프로파일에는 형우 기기만 포함되고 GreenVision은 없어 대상별 재서명 필요 확인.
- Flutter config-only로 release1.0.0(11) 설정 생성 후 Xcode 대상 UDID를 GreenVision으로 지정, provisioning updates/device registration 옵션으로 빌드.
- 대상 등록·codesign deep/strict 검증·Info.plist 버전1.0.0/빌드11 확인.
- 새 프로파일 만료: **2026-10-23 18:35:58 KST**.
- 무선 업데이트 설치 성공 `databaseSequenceNumber=4616`, 기기 목록에서 빌드11 확인.
- 최초 원격 실행은 iOS Security/개발자 신뢰 오류로 거절됨. 사용자에게 설정의 개발자 신뢰를 요청했고, **사용자가 신뢰 후 앱 열림을 직접 확인**했다. 원격 PID 성공으로 바꿔 기록하지 않음.
- 앱 제거·계정/문의 데이터 변경 없음. 실제 로그인 복원·문의 왕복·지도/저장 기능 검증은 사용자 촬영 QA로 확인 필요.

## 포함 범위와 검증

- 팀 QA의 문의 기록 상세·4상태·홈 복귀·저장 약국·슬라이더·문구 수정 포함.
- 같은 소스의 Flutter318·분석·웹182·DB 회귀 결과는 [팀 QA 처리 결과](TEAM_QA_RESOLUTION_2026-10-16.md). 이번 재서명 단계에서 전체 테스트를 중복 실행하지 않았다.
- 설치/실행 확인은 실기기 전체 기능 합격과 구분한다.

## 산출물과 재현

- 실제 서명/설치한 앱: `/private/tmp/yakri-greenvision-release-11/Build/Products/Release-iphoneos/Runner.app`.
- 일반 `apps/patient_app/build/ios/iphoneos/Runner.app` 경로의 이전10은 형우용 서명일 수 있으므로 혼용하지 않는다.
- 설정 로그: `/private/tmp/yakri-greenvision-config-11.log`
- Xcode 빌드 로그: `/private/tmp/yakri-greenvision-sign-11.log`
- 설치 JSON: `/private/tmp/yakri-greenvision-install-11.json`
- 최초 실행 오류 JSON: `/private/tmp/yakri-greenvision-launch-11.json`
- 서명 인증서/계정·토큰 내용은 보고서에 기록하지 않았다.

[사용자 촬영 장면 안내](../TEAM_QA_CAPTURE_GUIDE_2026-10-16.md)
