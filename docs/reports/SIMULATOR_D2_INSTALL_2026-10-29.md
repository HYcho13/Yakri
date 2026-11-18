# iPhone 18 Pro (D2) 설치 및 보완 TODO 등록

## TODO

- [교수님 피드백 보완 TODO](../TODO_PROFESSOR_FEEDBACK.md)에 NEXT-01~23을 우선순위·완료 기준과 함께 등록했다.
- 범위: 변경 정리/백업·문서 정합성·기기 서명·수동 기준정보 확인, 약국 태블릿/알림/빠른 응답·현장 의견, OCR 데이터/평가/후속 모델, 실기기 통신/위치/권한/개인정보/접근성, 시연/실운영 분리·파일럿/비교/사업성, 사진·출시 조건.
- 사용자가 보고한 현직 약사1인의 초기 의견과 전용 단말 제안을 계획에 반영했다. 사용성·업무 경감 실측 완료로 기록하지 않았다.
- 과거10-14 체크리스트를 보존하되 최신 백로그가 우선임을 명시했다. TODO 등록 이외의 기능 구현·Git 커밋/푸시·DB 갱신은 수행하지 않았다.

## 대상·설치

- Device Hub **iPhone 18 Pro (D2)**, 시뮬레이터 ID `90702C37-ABCF-4D77-B4DF-65E1AE024B0A`, iOS27.0 booted 상태 확인.
- 최신 소스를 **1.0.0(18), simulator debug**로 빌드했다. iOS 시뮬레이터용이며 실기기 release/개발 서명 갱신과 구분한다.
- `.env.auth.json`을 dart-define-from-file로 포함. URL·publishable key의 존재 및 생성된 빌드 정의와 일치함을 값 노출 없이 확인했다.
- simctl install 성공, 설치 경로 확인, simctl launch PID30181 성공.
- 실제 Device Hub D2 화면에서 로그인 화면·계정 유형·입력/로그인 버튼 표시를 확인했다. 기존 인증 서버 미설정 경고는 표시되지 않았다.
- 실제 계정 로그인·문의 전송·응답 왕복은 이번 설치 검사에서 수행하지 않았다. 실기기·다른 시뮬레이터·서버 계정은 변경하지 않았다.

## 검증·산출물

- Xcode simulator 빌드 성공(36.7초), Flutter 정적 분석 문제 없음.
- NEXT-ID23개 고유성 및 TODO 로컬 링크 경로 검사 통과, git diff --check 통과.
- 앱 코드 변경은 없으며 전체 회귀 테스트를 이번 문서/배포 작업에서 다시 실행하지 않았다. 기존326개 통과 기록은10-22 설치 보고서 참조.
- 앱: `apps/patient_app/build/ios/iphonesimulator/Runner.app`
- 로그: `/private/tmp/yakri-d2-build-18.log`, `/private/tmp/yakri-d2-analyze-18.log`
