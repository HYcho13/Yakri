# YakRi Agent Skills Supply Chain Manifest

> **설치 범위:** 프로젝트 전용 (`.agents/skills/`). 사용자 글로벌 Skill 설정(`~/.agents/skills/`)은 변경하지 않습니다.  
> **최종 갱신일:** 2026-12-08  
> **단일 진실 공급원(SSOT):** 공통 정책은 루트 [`AGENTS.md`](../../AGENTS.md) 및 `docs/`를 따르며, 각 Skill은 해당 작업 수행 시에만 선택적으로 활성화합니다.

## 1. 공식 외부 Skills (12개 설치)

| Skill 이름 | 공식 저장소 (배포자) | 고정 커밋 SHA | 라이선스 | 실행 스크립트 감사 | 도구 권한 / 외부 네트워크 | 적용 조건 및 제한 |
| --- | --- | --- | --- | --- | --- | --- |
| `supabase` | `supabase/agent-skills` (Supabase) | `c9be0e931b7930f7d02126d04774d904c381e7d7` | MIT | 없음 | 코드·SQL·CLI / 지침상 `supabase.com/changelog.md` 선택 조회 | Supabase Auth·RLS·Realtime·Edge Functions·마이그레이션 작업 시 |
| `supabase-postgres-best-practices` | `supabase/agent-skills` (Supabase) | `c9be0e931b7930f7d02126d04774d904c381e7d7` | MIT | 없음 | SQL·스키마 읽기 / 외부 네트워크 없음 | 스키마·인덱스·RLS 성능·락·쿼리 튜닝·CSV 반영 작업 시 |
| `flutter-apply-architecture-best-practices` | `flutter/agent-plugins` (Google Flutter) | `ff6d472ee66dbed566c4500edee460c94fde0a02` | BSD-3-Clause | 없음 | Dart·Flutter 편집 / 외부 네트워크 없음 | `apps/patient_app`·`apps/pharmacy_pos` `UI→Domain→Data` 계층 유지 |
| `flutter-build-responsive-layout` | `flutter/agent-plugins` (Google Flutter) | `ff6d472ee66dbed566c4500edee460c94fde0a02` | BSD-3-Clause | 없음 | Flutter UI 편집 / 외부 네트워크 없음 | 휴대폰·태블릿(iPad 900px+/1000px+)·320px/2배 글자 반응형 대응 |
| `flutter-add-widget-test` | `flutter/agent-plugins` (Google Flutter) | `ff6d472ee66dbed566c4500edee460c94fde0a02` | BSD-3-Clause | 없음 | `flutter test` / 외부 네트워크 없음 | 핵심 화면·예외 상태·접근성 위젯 테스트 보강 |
| `flutter-add-integration-test` | `flutter/agent-plugins` (Google Flutter) | `ff6d472ee66dbed566c4500edee460c94fde0a02` | BSD-3-Clause | 없음 | `integration_test` / 외부 네트워크 없음 | 기존 `apps/patient_app/integration_test/` 시나리오 확장 |
| `dart-add-unit-test` | `dart-lang/skills` (Google Dart) | `f8b0bb938461e87c0fd0bd440f9777b7febc6c76` | BSD-3-Clause | 없음 | Dart 테스트 / 외부 네트워크 없음 | Dart 3.14 도메인·저장소 단위 테스트 작성 (`mockito` 강제 안 함) |
| `dart-fix-runtime-errors` | `dart-lang/skills` (Google Dart) | `f8b0bb938461e87c0fd0bd440f9777b7febc6c76` | BSD-3-Clause | 없음 | Dart 분석·수정 / 외부 네트워크 없음 | 런타임 null-safety·타입·비동기 오류 진단 |
| `web-design-guidelines` | `vercel-labs/agent-skills` (Vercel Labs) | `5a37a6329fbad3666c3207392a6a7c0110e92efb` | MIT | 없음 | 파일 읽기 / **외부 네트워크 없음** (번들 스냅샷 고정) | `apps/pharmacy_portal` UI·접근성·키보드 감사 |
| `react-best-practices` | `vercel-labs/agent-skills` (Vercel Labs) | `5a37a6329fbad3666c3207392a6a7c0110e92efb` | MIT | 없음 | 파일 읽기 / 외부 네트워크 없음 | React 렌더링·번들·요청 최적화만 적용. **Next.js·RSC·SSR 전용 규칙은 YakRi(Vite SPA)에 비적용** |
| `webapp-testing` | `anthropics/skills` (Anthropic) | `c82f95bc9d46711013adb11f692bcd915f559ce0` | Apache-2.0 | `scripts/with_server.py` (106행 원문 감사 완료: Python 표준 라이브러리, 외부 통신 없음) | 로컬 서버 기동 + Playwright / 외부 네트워크 없음 | 환자 웹·약국 포털 실제 브라우저 통합 테스트 (Vitest `jsdom`과 보완) |
| `extract-design-md` | `google-labs-code/stitch-skills` (Google Labs) | `7a82e1be1659aa5c1f3d99fdb5b4b34f4664e71a` | Apache-2.0 | `scripts/extract-live-url.mjs` (374행 원문 감사 완료: 로컬 색상 정규화 + 선택적 로컬 Puppeteer, 외부 서비스 미연동) | 소스/토큰 읽기 / 소스 모드 외부 네트워크 없음 | 기존 `design/tokens/tokens.json` 및 UI 디자인 시스템 추출·보존 (`design/DESIGN.md`) |

### 보류 및 제외된 외부 Skills
- **제외:** `flutter-setup-declarative-routing` (`go_router` 미사용, 기존 `YakriRoute` 유지), `dart-generate-test-mocks` (`mockito` 미사용), `dart-build-cli-app`, `dart-setup-ffi-assets`, `react-native-skills` (Flutter 대체 금지), `deploy-to-vercel`, `vercel-optimize`, `vercel-cli-with-tokens` (Cloudflare Pages 배포 사용)
- **보류:** `taste-design` (기존 디자인 덮어쓰기 방지), `design-md`·`enhance-prompt` (Google Stitch MCP 미연결), `Maestro` (Flutter Integration Test와 중복, 실기기 자동화 필요 시 재검토)

## 2. 약리 전용 커스텀 Skills (12개 구축)

| 우선순위 | Skill 이름 | 경로 | 적용 대상 |
| --- | --- | --- | --- |
| P0 | `yakri-inquiry-e2e` | `.agents/skills/yakri-inquiry-e2e/SKILL.md` | 문의 생성·접수·품목별 응답·만료·취소·재조회 E2E |
| P0 | `yakri-tenant-isolation` | `.agents/skills/yakri-tenant-isolation/SKILL.md` | RLS·RPC·View·Realtime·Edge Function 권한/약국 격리 (OWASP API1) |
| P0 | `yakri-medication-integrity` | `.agents/skills/yakri-medication-integrity/SKILL.md` | OCR·약품 검색·HIRA 공식 기준정보·외부 링크 대조 |
| P0 | `yakri-legal-compliance` | `.agents/skills/yakri-legal-compliance/SKILL.md` | 약사법·의료법·개인정보·금지 문구·DEC-008~010 준수 |
| P0 | `yakri-cross-platform-contract` | `.agents/skills/yakri-cross-platform-contract/SKILL.md` | OpenAPI 계약과 Flutter·React·POS·Supabase 필드 동기화 |
| P1 | `yakri-inventory-integrity` | `.agents/skills/yakri-inventory-integrity/SKILL.md` | CSV/인쇄 OCR 재고 검증·미리보기·확정·기준시각·중복 no-op |
| P1 | `yakri-pharmacy-workflow` | `.agents/skills/yakri-pharmacy-workflow/SKILL.md` | 약국 포털·앱 담당자·iPad 단말·Windows POS 워크플로 |
| P1 | `yakri-shadow-evaluation` | `.agents/skills/yakri-shadow-evaluation/SKILL.md` | 시험 판정 기본 OFF·저장·재로그인 유지·7일 수동 비교 |
| P1 | `yakri-assistant-safety` | `.agents/skills/yakri-assistant-safety/SKILL.md` | 사용자 길잡이·약국 업무 도우미 규칙 기반 안전 경계 |
| P1 | `yakri-design-accessibility` | `.agents/skills/yakri-design-accessibility/SKILL.md` | `tokens.json`·`DESIGN.md` 기반 시각 일관성·접근성·모션 |
| P2 | `yakri-cost-observability` | `.agents/skills/yakri-cost-observability/SKILL.md` | 검색 요청 병합 보존·로컬/QA k6·쿼리 성능·운영비 계측 |
| P2 | `yakri-product-validation` | `.agents/skills/yakri-product-validation/SKILL.md` | 전화 vs 약리 비교 실험·현직 약사 파일럿·교수님 피드백 증빙 |

## 3. 프로젝트 범위 MCP 설정
- 설정 파일: [`.mcp.json`](../../.mcp.json)
- 등록 서버: `dart` (`dart mcp-server`, 로컬 stdio, Dart `3.14.0` / Flutter `3.50.1` 내장, 외부 네트워크·과금 없음)
- 주의: 원격 Supabase MCP, Stitch MCP 등 외부 연결/과금 가능 MCP는 별도 승인 전 등록하지 않습니다.
