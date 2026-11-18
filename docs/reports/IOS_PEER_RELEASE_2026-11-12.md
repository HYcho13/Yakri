# 새 조원 iPhone 18 Pro Max 약리 설치 (2026-11-12)

## 대상·범위

- 사용자 지정 새 조원 iPhone 18 Pro Max, iOS27.2.1, UDID 끝700036.
- 기존 형우 기기(끝1400A)와 다른 기기이며 새 대상만 설치했다.
- 최신 소스 release1.0.0(21), 서버 인증 정의 포함. 앱 기능·DB·계정 권한·다른 프로젝트/기기는 변경하지 않았다.

## 초기 연결 및 복구

- 처음에는 목록에 새 기기가 없었으나 사용자가 USB 연결·컴퓨터 신뢰 후 available/paired로 인식됐다.
- 현재 쉘의 Flutter PATH 누락(exit127)을 로그로 확인하고 /Users/daoule/flutter/bin/flutter 전체 경로로 해결했다. 소스 수정 없음.
- 첫 대상 지정 빌드는 Developer Mode disabled로 진행하지 못했다. 기기 비종속 빌드를 먼저 준비했다.
- Xcode/Device Hub에서 새 기기를 선택해 초기 연결과 Enable Developer Mode 안내를 확인했다. 사용자가 설정을 다시 열어 개발자 모드를 활성화한 뒤 Device Hub 경고 해제·View Screen 활성화 확인.
- 대상 지정 빌드 재시도 성공. codesign deep/strict, 프로파일 대상 포함, 앱 식별자·빌드21 및 인증 정의 일치를 검증했다.

## 설치·실행 결과

- devicectl 설치 성공(databaseSequenceNumber1944), 설치 앱 목록1.0.0/21 확인.
- 최초 실행은 개발자 앱 신뢰 보안 오류로 차단됐다. 사용자 개발자 신뢰 후 원격 실행 재시도는 연결 중단4016으로 실패했다.
- 이후 기기는 unavailable로 남았지만 **사용자가 휴대폰에서 약리를 직접 열어 로그인 화면이 표시됨을 확인**했다. 원격 실행 성공으로 기록하지 않는다.
- 개발 프로파일 만료: 2026-11-19T10:34:26+09:00 (KST).
- 실제 계정 로그인·카메라·문의/응답 전체 흐름 QA는 이번 설치 작업에서 수행하지 않았다.

## 검증·산출물

- Flutter331개 테스트·정적 분석 통과. 대상 지정 Xcode BUILD SUCCEEDED.
- 앱: /private/tmp/yakri-peer-release-21/Build/Products/Release-iphoneos/Runner.app
- 로그: /private/tmp/yakri-peer-config-21.log, yakri-peer-generic-build-21.log, yakri-peer-target-build-21.log, yakri-peer-tests-21.log, yakri-peer-analyze-21.log
- 설치/원격 실행 시도 JSON: /private/tmp/yakri-peer-install-21.json, yakri-peer-launch-21.json, yakri-peer-launch-trusted-21.json
- 프로파일 검증 메타데이터: /private/tmp/yakri-peer-verified-21.json (키 값·원본 증빙을 공개 문서에 복사하지 않음).
