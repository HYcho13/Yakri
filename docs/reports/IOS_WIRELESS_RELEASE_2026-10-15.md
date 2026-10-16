# GreenVision 무선 릴리즈 — 2026-10-15

## 결과

- 최신 소스로 iOS 개발 서명 release **1.0.0(4)** 생성, GreenVision iPhone 16 Pro Max에 업데이트 설치.
- `devicectl` 설치 성공: `databaseSequenceNumber=4408`.
- 설치 목록: `kr.ac.daelim.yakri.yakriPatient`, 버전1.0.0, 빌드4.
- 앱 실행 요청 성공: 새 설치 경로의 프로세스 PID60545 반환. 이후 별도 프로세스 목록 확인에서는 지속 실행 근거를 확보하지 못했으므로 앱 전체 조작·장기 실행 검증으로 확대하지 않는다.
- 앱 제거·계정/DB 변경 없이 업데이트 설치. 로그인·로컬 설정 유지 여부는 사용자 조작 확인 필요.

## 빌드·서명

- `flutter build ios --release --no-pub --build-number=4 --dart-define-from-file=.env.auth.json` 통과, Xcode27.5초, 앱86.2MB.
- `codesign --verify --deep --strict` 통과(권한 있는 실행).
- 프로비저닝에 대상 기기 포함 확인, 만료 **2026-10-16 18:24:23 KST**. 내일 저녁 이후와 다음 발표 전에는 재서명·재설치 필요.
- 이번 요청은 재빌드/설치이며 서비스 소스 변경 없음. 최근 10-14 Flutter289개·분석·iOS/Android 빌드 결과는 기존 보고서 기준이며 이번에 전체 테스트를 다시 실행하지 않음.

## 연결과 검증 한계

- Xcode 기기 상태 available(paired). Flutter 무선 기기 검색은 실패해 CoreDevice 직접 설치로 완료.
- 초기 샌드박스 서명/기기 조회 오류는 권한 있는 실행으로 재확인.
- 실제 처방전 촬영·다품목 문의·담당자 왕복·서명 삭제/철회·로그인 복원은 별도 실제 사용자 QA 대상.

## 실행 근거

- 빌드 로그: `/private/tmp/yakri-release-20261015.log`
- 설치 JSON: `/private/tmp/yakri-install-device-20261015.json`
- 실행 JSON: `/private/tmp/yakri-launch-20261015.json`
- 이전 기능 검증: [다품목 검색 보고서](PRESCRIPTION_BATCH_SEARCH_2026-10-14.md)
