# 로그인 중앙 배치·브랜드 폰트 — 2026-10-12

## 변경

- 비로그인 첫 로그인 화면을 큰 심볼96px → 이름32px → 로그인 폼의 세로 구조로 변경했다. 심볼/이름은 중앙 정렬, 폼 라벨은 기존 읽기 정렬을 유지한다.
- 기존 고정 상단 여백을 제거했다. LayoutBuilder/SingleChildScrollView/최소 높이 제약으로 콘텐츠가 들어갈 때 사용 가능 영역 중앙, 작은 화면/큰 글자/키보드 상태에서는 스크롤로 전환한다.
- 이름은 기존 locale 기준 ‘약리’/‘YakRi’, 로그인 브랜드에 고운바탕 Regular를 적용했다. 폼 본문은 기존 Pretendard다.
- 회원가입 본문/상단 compact 브랜드 및 스크롤에 따른 등장 동작은 유지했다. 인증/권한/사업자 확인 로직은 변경하지 않았다.
- `YakriAuthStyle`과 `patientApp.authLayout` 토큰에 대응 규격을 기록했다.

## 폰트 출처·포함

- 사용자 지정: https://noonnu.cc/font_page/733
- 제작자: https://github.com/yangheeryu/Gowun-Batang
- 원본 TTF: https://raw.githubusercontent.com/yangheeryu/Gowun-Batang/master/fonts/ttf/GowunBatang-Regular.ttf
- 라이선스: 제작자 OFL.txt를 `assets/fonts/GowunBatang-OFL.txt`에 보존하고 앱 asset에도 포함했다. 폰트는 실행 중 원격 요청 없이 앱에 번들한다.
- TTF SHA256: 466c593e7147412e748af4856d5ad14709b5a860bdf62b9c2546f2c5874e9849

## 검증

- Flutter 전체264개 통과. 신규3개는 한국어/영어 브랜드의 심볼·이름 중앙 정렬과 전체 구성의 세로 중앙, 320×568·2배 글자·키보드260px의 footer 접근성을 확인한다.
- 기존 회원가입 스크롤 브랜드·동작 줄이기·역할/약관/인증 회귀도 통과. 분석 오류0, 포맷/diff 검사 통과.
- iOS27 iPhone18Pro(D2) Simulator debug 빌드21.5초·설치·실행PID19125. 실제 한국어 라이트 화면에서 고운바탕 렌더와 배치를 확인했다.
- [시뮬레이터 미리보기](../../design/qa/auth-login-centered-20261012.png).
- 결과 로그: `/private/tmp/yakri-auth-center-full-tests-20261012.log`, `/private/tmp/yakri-auth-center-analyze-20261012.log`.

## 범위

이번 변경은 앱 로그인 UI와 폰트다. 웹/법적 기준/서버 권한은 변경하지 않았다. GreenVision에도 사용자 USB 연결 후 이 UI의 release 설치4232를 완료했다. 실행·실기기 외관 확인 범위는 [릴리즈 기록](IOS_LOGIN_RELEASE_2026-10-12.md)을 따른다. 시뮬레이터 확인과 실기기 확인을 구분한다.
