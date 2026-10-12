# Pretendard 타이포그래피 적용

- 날짜: 2026-10-12
- 범위: Flutter 앱과 React 웹의 기본 UI 서체 및 역할별 두께. 로그인 브랜드 이름의 GowunBatang 유지.
- 공식 안내: https://cactus.tistory.com/306
- 배포본: https://github.com/orioncactus/pretendard/releases/tag/v1.3.9
- 라이선스: SIL OFL 1.1. 앱 assets와 웹 public/fonts에 원문 포함.

## 역할별 기준

| 역할 | 굵기 |
| --- | --- |
| 본문·입력 값·보조 설명 | 400 |
| 보조 라벨·상태 배지 | 500 |
| 버튼·내비게이션·섹션 라벨 | 600 |
| 주요 제목·강조 | 700 |
| 큰 메인 문구 | 800 |

디자인 토큰의 typography.roles와 Flutter YakriTypography, 웹 typography.css에 기준을 정의했다. 기존 화면의 개별 강조는 유지하되 공통 앱바·편집형 행·버튼·제목·입력 라벨의 위계를 조정했다. 웹 히어로 자간은 이전 serif 규격보다 넓은 -0.04em으로 조정했다.

## 폰트 구성

- 앱: 공식 static/alternative TTF 400·500·600·700·800·900 번들. 기존 화면의 Black 강조도 실제 폰트로 표시 가능.
- 웹: 공식 가변 WOFF2 한 파일, 100~900 지원. 자체 호스팅·preload·font-display swap 적용.
- 이전 MaruBuri 파일은 삭제하지 않았으나 활성 pubspec/font-face에서는 사용하지 않는다.
- 웹 서비스워커 캐시 버전 갱신. 서비스 코드는 아직 배포하지 않았다.

## 검증

- Flutter 정적 분석: 최초 전체 분석 통과. 최종 전체 재검사에서는 다른 작업 중 추가된 onboarding_consent_repository_test.dart의 _MemoryPreferences.failWrite must_be_immutable 경고1건 확인. 폰트 변경과 무관한 파일은 수정하지 않았으며 폰트 변경 Dart 4개 경로의 별도 분석은 통과했다.
- Dart 수정 파일 포맷: 통과.
- Flutter 전체 테스트: 271개 통과. 최초 샌드박스 로컬 소켓 차단 후 권한 있는 실행에서 재검증.
- 웹 테스트: 33파일·178개 통과.
- TypeScript/Vite 최종 빌드: 통과.
- Chrome 로컬 웹 1440px/390px: Pretendard 가변 폰트 실제 loaded, 버튼600·메인 제목800, 페이지 가로 넘침 없음. 모바일 렌더 확인.
- 이번 작업에서 앱 실기기 설치·Android/iOS 시각 검사·운영 웹 배포는 수행하지 않음.

## 주요 변경 경로

- design/tokens/tokens.json
- apps/patient_app/pubspec.yaml, assets/fonts/Pretendard-*, lib/ui/core/theme/yakri_typography.dart, yakri_theme.dart
- apps/patient_app/lib/ui/core/widgets/yakri_app_bar.dart, yakri_editorial.dart
- apps/pharmacy_portal/public/fonts/Pretendard*, public/sw.js, index.html
- apps/pharmacy_portal/src/styles/fonts.css, global.css, typography.css, src/main.tsx
- docs/ARCHITECTURE.md, docs/AI_HANDOFF.md

## 운영 웹 배포

- 사용자 요청으로 Cloudflare Pages main 배포 완료: https://8012378e.yakri-demo.pages.dev
- 최신 운영 주소: https://yakri-demo.pages.dev/#/
- 기존 62db9866.yakri-demo.pages.dev는 이전 배포의 고정 주소이며 새 배포로 덮어쓰지 않음.
- 최종 TypeScript/Vite 빌드 통과. 운영 주소 #/web에서 Chrome 1440/390px Pretendard loaded·제목800·버튼600·가로 넘침 없음 확인.
- Git commit/push·서버/DB 변경 없이 웹 정적 산출물 배포.
