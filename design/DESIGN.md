# YakRi Design System (`DESIGN.md`)

> **추출 근거:** [`design/tokens/tokens.json`](tokens/tokens.json), [`docs/ARCHITECTURE.md`](../docs/ARCHITECTURE.md), [`docs/PROJECT_PLAN.md`](../docs/PROJECT_PLAN.md)  
> **원칙:** 기존 디자인 토큰과 플랫폼 구현 구조(Flutter `YakriTheme`/`YakriMotion`, React CSS 토큰)를 보존하며, Flutter와 React 사이의 시각·접근성 기준을 일관되게 유지합니다. 값을 임의로 하드코딩하거나 기존 톤을 덮어쓰지 않습니다.

## 1. Visual Identity & Surfaces
- **브랜드 방향:** "사용자에게 약을 찾는 길을 잇다(藥·里)". 차분한 짙은 남색(`#12304F`→`#174760`→`#175D62`) 신뢰 헤더와 절제된 청록 강조, 둥근 불투명 정보 카드로 의료·약국 정보의 명확성을 우선합니다.
- **유리(Glass) 효과 경계:** 내비게이션과 하단 플로팅 컨트롤에만 제한적으로 사용합니다(`headerBlurSigma: 24`). **약품명, 응답 상태, 안전 고지, 법적 안내는 반드시 불투명 표면(`surface`)에 배치**합니다.

### Color Roles (Light / Dark)
| Role | Web (`color.light` / `color.dark`) | Patient App (`patientApp.light` / `patientApp.dark`) | 용도 |
| --- | --- | --- | --- |
| Brand Header Gradient | `#12304F` → `#174760` → `#175D62` | `#12304F` → `#174760` → `#205C75` | 상단 바·공통 헤더 |
| Canvas | `#FAFBF9` / `#09151B` | `#F7F9FB` / `#0E1721` | 기본 배경 |
| Surface | `#FFFFFF` / `#192F32` | `#FFFFFF` / `#1A2835` | 정보 카드·입력 영역 |
| Surface Muted | `#F1F7F3` / `#203A39` | `#F1F5F7` / `#223242` | 보조 패널·구분 배경 |
| Text Primary | `#10212B` / `#EEF7F2` | `#10212B` / `#F2F7FA` | 제목·핵심 약품명 |
| Text Secondary | `#4D655F` / `#B3C7C0` | `#566572` / `#B7C6D0` | 보조 설명·기준시각 |
| Border | `#C7D3D0` / `#3A5D53` | `#D5E0E5` / `#40515F` | 카드·목록 구분선 |
| Primary CTA (`fillStrong`) | `#102B36` (`#FFFFFF`) / `#91E4C5` (`#0E2931`) | `#183443` (`#FFFFFF`) / `#D8EAF1` (`#102633`) | 화면당 1개 주 행동 버튼 |
| Semantic Status | Success `#16875B`/`#4ADE9B` · Warning `#C46A09`/`#F5A524` · Danger `#CC3D4A`/`#FF7A85` | 동일 | 반드시 텍스트·아이콘 병행 |

## 2. Typography
- **기본 UI 서체:** `Pretendard` v1.3.9 (Flutter TTF 400–900 / Web 자체 호스팅 가변 WOFF2 100–900, SIL OFL 번들).
- **로그인 브랜드 서체:** `GowunBatang` (로그인 첫 화면 중앙 로고 하단 앱명 전용, SIL OFL 번들).
- **역할별 두께:** Body `400` · Supporting `500` · Control/Button `600` · Title `700` · Hero `800` (fallback `900`).
- **원문 보존:** 공식 약품명·성분·규격·약국명 및 법적 원문은 번역·임의 축약하지 않습니다.

## 3. Spacing, Radius & Layout
- **Spacing scale:** `xs: 4` · `sm: 8` · `md: 12` · `lg: 16` · `xl: 24` · `xxl: 32` (px/dp).
- **Radius:** Web `sm: 8 / md: 14 / lg: 20 / xl: 24 / pill: 999`; Patient App `sm: 8 / md: 16 / lg: 24 / xl: 30 / pill: 999`.
- **반응형 기준:**
  - 휴대폰 최소 `320px` 폭 + 글자 `2.0x` 확대에서도 제목·CTA·검색 결과 잘림/겹침 금지.
  - 앱 담당자 태블릿: `900px`~`1000px` 이상 보통 글자에서 목록·상세 2열 분할, 확대 글자·협소 폭에서는 단일 열.
  - 웹 계정 카드: `maxWidth: 960`, `singleColumnMaxWidth: 720`, `fieldMinHeight: 48`.
- **계층 배치:** 상단 제목 → 직하 설명 → 불투명 표면 카드 → 하단 단일 Primary CTA(보조 행동은 outline/text).

## 4. Motion & Reduced Motion
- **화면 전환:** `routeReverseMs: 170ms` → `routeForwardMs: 420ms` (`contentSwapMs: 380ms`, `contentEnterOffsetPx: 10`).
- **웹 인터랙션:** `themeMs: 480ms`, `stateMs: 320ms`, `inputMs: 140ms`, `privacy: current DOM only` (이탈 인증 화면 스냅샷 금지).
- **동작 줄이기 (`prefers-reduced-motion` / `disableAnimations`):** 웹 `instant`, 앱 `reducedMotionMs: 280` 이하 또는 장식 이동 제거. 상태·완료 여부는 텍스트와 아이콘으로 항상 유지.

## 5. Accessibility & Platform Respect
- **터치 타깃:** 앱 CTA/지도 핀 최소 `48dp` (`pinHitSize: 48`), 웹 브랜드·컨트롤 최소 `44px` (`minimumTargetSize: 44`).
- **색상 단독 전달 금지:** 모든 응답 상태(`원처방약 보유 응답`, `동일성분 후보 약사 상담 가능`, `미보유 응답`, `조제 가능 여부 확인 필요`, `응답 만료 · 재확인 필요`)는 배지·텍스트·아이콘을 함께 표시.
- **플랫폼 구현 존중:** Flutter는 `YakriTheme`/`YakriMotion`/`YakriRoute`, React는 CSS 변수·`websiteMotion`·`ServiceHelpPanel` 포커스 트랩/ESC 규칙을 각각 유지하며 공통 수치 변경 시 [`design/tokens/tokens.json`](tokens/tokens.json)을 먼저 갱신합니다.
