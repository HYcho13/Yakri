---
name: yakri-design-accessibility
description: "YakRi 디자인 토큰 보존, Flutter·React 시각 기준 통일, 반응형 레이아웃, 다크/라이트 테마, 모션 감소 및 접근성(WCAG/스크린리더/큰 글자) 검증 스킬. UI 컴포넌트, 스타일, 테마, 모션, 다국어(ko/en) 작업 시 활성화한다."
---

# YakRi Design System & Accessibility (`yakri-design-accessibility`)

## 적용 조건 및 활성화 대상
- `design/tokens/tokens.json`, `design/DESIGN.md`, Flutter 테마/화면(`apps/patient_app/lib/ui/`), React CSS/컴포넌트(`apps/pharmacy_portal/src/`)의 레이아웃, 색상, 타이포그래피, 모션, 테마 전환, 한/영 지역화 및 접근성을 수정·감사할 때 활성화합니다.
- 함께 참고할 공식 스킬: `.agents/skills/web-design-guidelines/SKILL.md`, `.agents/skills/flutter-build-responsive-layout/SKILL.md`, `.agents/skills/extract-design-md/SKILL.md`.

## 필수 참조 문서 (SSOT)
- 디자인 토큰: [`design/tokens/tokens.json`](../../../design/tokens/tokens.json)
- 추출 디자인 시스템: [`design/DESIGN.md`](../../../design/DESIGN.md)
- 화면·접근성 규칙: [`AGENTS.md`](../../../AGENTS.md#3-아키텍처), [`docs/PROJECT_PLAN.md`](../../../docs/PROJECT_PLAN.md#86-화면-공통-구성-규칙) (8.6·8.10절)

## 업무 절차
1. **토큰 우선 확인:** 색상, 간격, 모서리, 서체 두께(`Pretendard` 400–800, 로그인 브랜드 `GowunBatang`), 모션 시간을 임의로 하드코딩하지 않고 `design/tokens/tokens.json`과 각 플랫폼의 테마 계층(Flutter `YakriTheme`/`YakriMotion`, React CSS 변수/`websiteMotion`)을 사용합니다.
2. **플랫폼별 구현 존중:** 시각 기준(헤더 톤, 불투명 정보 카드, 단일 Primary CTA, 상태 배지 규칙)은 Flutter와 React 간 통일하되, 플랫폼 고유의 위젯·CSS·라우팅 구조는 강제 통일하지 않습니다.
3. **상태 및 접근성 점검:**
   - 정상 화면과 함께 **로딩, 빈 상태, 오류, 재시도, 오프라인, 만료** 상태를 설계합니다.
   - 색상만으로 상태를 구분하지 않고 아이콘·제목·설명을 병행합니다.
   - 터치/클릭 영역 최소 크기(앱 48dp, 웹 44px), 키보드 탭 순서·포커스 복원·`Escape` 닫기, 스크린리더 카드 요약 순서를 확인합니다.
   - `320px` 폭, `2.0x` 확대 글자, 키보드 표시, 라이트/다크 테마 전환에서 잘림·겹침이 없는지 확인합니다.
   - `prefers-reduced-motion` / OS 동작 줄이기에서 장식 모션을 제거하되 상태 전달을 유지합니다.
4. **공식 명칭 보존:** 한/영 전환 시 공식 약품 등록명, 성분/규격, 약국명, 법적 원문은 임의 번역하지 않습니다.

## 프로젝트별 불변 조건
- 약품명·응답 상태·안전 고지·법적 안내는 반드시 불투명 표면 위에 표시합니다(유리 효과 금지).
- 한 화면에 채운 주 행동(Primary CTA) 버튼은 하나만 둡니다.
- 이탈하는 인증 화면의 스냅샷을 DOM 전환 캐시에 남기지 않습니다(`privacy: current DOM only`).

## 금지 사항
- 기존 `design/tokens/tokens.json`의 브랜드·역할 토큰을 승인 없이 임의 개편하지 않습니다.
- React Native나 SwiftUI로 Flutter 앱을 대체하거나, 기존 테마 계층을 우회하는 인라인 색상 하드코딩을 추가하지 않습니다.
- 실기기·Safari·스크린리더 미확인 항목을 확인 완료로 표기하지 않습니다.

## 검증 방법
- 웹: `.agents/skills/web-design-guidelines` 감사 + `npm test` + Chrome 1440/820/390px 및 `prefers-reduced-motion` 확인
- 앱: 320px·확대 글자·태블릿 분할 레이아웃 위젯 테스트 (`staff_tablet_ux_test.dart`, `home_screen_test.dart`, `app_language_test.dart`)

## 완료 기준
- 토큰 하드코딩 위반이 없고, 라이트/다크·320px·큰 글자·키보드/포커스·동작 줄이기 회귀 테스트가 `PASS`했습니다.
