---
name: yakri-cross-platform-contract
description: "YakRi OpenAPI 계약과 Flutter 환자 앱, React 웹/약국 포털, iPad 단말, Windows POS, Supabase RPC/Edge Function 간 요청·응답 스키마 및 상태 의미 동기화 스킬. 공유 API·필드·오류 코드를 추가하거나 변경할 때 활성화한다."
---

# YakRi Cross-Platform Contract (`yakri-cross-platform-contract`)

## 적용 조건 및 활성화 대상
- `contracts/openapi.yaml`, Supabase RPC/Edge Function 시그니처, 또는 클라이언트 Repository(`apps/patient_app/lib/data/`, `apps/patient_app/tool/counter_showcase/`, `apps/pharmacy_portal/src/features/`, `apps/pharmacy_pos/lib/`)의 요청·응답 필드를 추가·수정·폐기할 때 활성화합니다.

## 필수 참조 문서 (SSOT)
- 공유 API 계약: [`contracts/openapi.yaml`](../../../contracts/openapi.yaml)
- 아키텍처·계약 규칙: [`AGENTS.md`](../../../AGENTS.md#3-아키텍처), [`docs/ARCHITECTURE.md`](../../../docs/ARCHITECTURE.md)
- Edge Function 설정: [`backend/supabase/config.toml`](../../../backend/supabase/config.toml)

## 업무 절차
1. **계약 선행 수정:** 백엔드나 클라이언트 구현을 바꾸기 전에 [`contracts/openapi.yaml`](../../../contracts/openapi.yaml)의 경로, 요청 스키마(`required`, `additionalProperties`, 길이/범위 제한), 응답 필드, 오류 코드(`400`/`401`/`403`/`409`/`40001`/`503`)를 먼저 갱신합니다.
2. **영향 클라이언트 전수 식별:** 변경된 RPC/Edge Function을 호출하는 모든 계층을 확인합니다.
   - Flutter 환자/담당자/관리자 앱 (`apps/patient_app/lib/data/repositories/`)
   - iPad 카운터 시연 세션 (`apps/patient_app/tool/counter_showcase/`)
   - React 환자 웹·약국 포털·관리자 (`apps/pharmacy_portal/src/features/`)
   - Windows POS 시제품 (`apps/pharmacy_pos/lib/`)
3. **상태·시각 의미 통일:**
   - `response_origin` (`staff_manual` vs `demo_auto` vs 미제공 시 확인 불가)
   - `as_of`, `responded_at`, `expires_at`, `is_stale` (ISO-8601 타임존 명시)
   - `already_applied` vs 신규 반영 (`inventory_commit`), 낙관적 잠금 충돌(`SQLSTATE 40001` / HTTP `409`)
4. **계층 경계 검증:** Flutter 화면에서 Supabase SDK/HTTP를 직접 호출하지 않고 Repository를 거치도록 유지하며, React는 기능별 Repository를 통해 호출합니다.
5. **교차 테스트 실행:** SQL/Edge 계약 테스트, Flutter 단위·위젯 테스트, React Vitest + TypeScript `tsc --noEmit`을 함께 통과시킵니다.

## 프로젝트별 불변 조건
- `contracts/openapi.yaml`과 실제 RPC 파라미터 이름·타입·오류 코드가 항상 1:1 일치해야 합니다.
- 기존 배포된 클라이언트와 하위 호환이 필요한 필드는 임의 삭제·타입 변경하지 않습니다.
- `additionalProperties: false`가 선언된 계약은 알 수 없는 필드를 fail-closed로 거부합니다.
- 시간 초과(timeout)를 쓰기 실패로 단정하지 않고 서버 재조회로 실제 상태를 확인합니다.

## 금지 사항
- `contracts/openapi.yaml` 업데이트 없이 공유 RPC/Edge 응답 구조를 임의로 변경하지 않습니다.
- 한 플랫폼(예: 웹)만 필드 이름을 바꾸고 Flutter/POS/DB 계약을 불일치 상태로 방치하지 않습니다.
- 클라이언트에서 서버 정렬(거리순)이나 권한 필드를 임의로 재해석·덮어쓰기하지 않습니다.

## 검증 방법
- OpenAPI 문서 구문·필드 대조 (`contracts/openapi.yaml` vs `backend/supabase/migrations/*.sql`)
- `apps/patient_app`: `flutter analyze`, `flutter test`
- `apps/pharmacy_portal`: `npm run typecheck`, `npm test`, `npm run build`
- `apps/pharmacy_pos`: `flutter analyze`, `flutter test`

## 완료 기준
- 변경된 모든 엔드포인트가 `contracts/openapi.yaml`에 반영되었고, 영향받는 모든 플랫폼의 정적 분석·타입 검사·테스트가 `PASS`했습니다.
