---
name: yakri-shadow-evaluation
description: "YakRi 약국 재고 규칙 시험 판정(Shadow Mode) 및 7일 수동 응답 비교 검증 스킬. inventory_shadow_status/inventory_shadow_trial RPC, counter_shadow_repository.dart, backend/inventory_auto_reply/decision.mjs 작업 시 활성화한다."
---

# YakRi Shadow Evaluation (`yakri-shadow-evaluation`)

## 적용 조건 및 활성화 대상
- 약국별 시험 판정 설정·평가 RPC(`inventory_shadow_status`, `inventory_shadow_trial`), 단말 시험 판정 브리지(`counter_shadow_repository.dart`, `terminal_live.js`), 또는 순수 규칙 판단 시제품(`backend/inventory_auto_reply/decision.mjs`)을 수정·검증할 때 활성화합니다.

## 필수 참조 문서 (SSOT)
- 정책 경계: [`docs/LEGAL_COMPLIANCE.md`](../../../docs/LEGAL_COMPLIANCE.md#55-재고-규칙-시험-판정) (5.5절) 및 [`docs/AI_HANDOFF.md`](../../../docs/AI_HANDOFF.md#결정-대기) (`DEC-008~010`)
- 계약·마이그레이션: [`contracts/openapi.yaml`](../../../contracts/openapi.yaml#L40-L76), [`backend/supabase/migrations/20261204015801_pharmacy_shadow_trial.sql`](../../../backend/supabase/migrations/20261204015801_pharmacy_shadow_trial.sql)
- 순수 판단 모듈: [`backend/inventory_auto_reply/README.md`](../../../backend/inventory_auto_reply/README.md), [`backend/inventory_auto_reply/decision.mjs`](../../../backend/inventory_auto_reply/decision.mjs)
- 단말 저장소: [`apps/patient_app/tool/counter_showcase/counter_shadow_repository.dart`](../../../apps/patient_app/tool/counter_showcase/counter_shadow_repository.dart)

## 업무 절차
1. **기본 OFF 및 권한 범위 검증:** 새 약국의 `inventory_shadow_settings.enabled` 기본값이 `false`인지 확인합니다. `require_demo_operator`, `inventory_access`, `can_handle_pharmacy` 3중 범위 확인 없이는 읽기/쓰기가 차단되어야 합니다.
2. **규칙 조건 점검:** 시험 판정은 활성(`queued`/`received`, 미만료) 문의에 대해 최대 5품목, 명시적 허용 품목(`allowed_positions`), 임계 수량(`1..1000`), 승인된 `source_type = 'csv'` 기록, 공식 `product_code` + 전체 `display_name` 일치, 6시간 이내 기준시각(`as_of`)을 검사합니다.
3. **비간섭(Non-interference) 보장:** `inventory_shadow_trial` 실행이 `demo_inquiries`(환자 응답/상태), `pharmacy_inventory`(재고), 푸시 outbox를 일절 변경하지 않음을 확인합니다. 동일 문의 재시험은 행을 중복 생성하지 않고 최신 판정 1건만 갱신합니다.
4. **재로그인 영속성 및 7일 비교 검증:** 시험 설정 켜기 → 재로그인 후 설정 유지 → 시험 판정 저장 → 담당자 명시적 수동 응답(`response_origin = 'staff_manual'`) 완료 후 최근 7일 비교 집계(`trials`, `compared`, `matches`)를 확인합니다. 모의 자동 응답(`demo_auto`)과 비대상 판정(`mixed`/`borderline`/`stale` 등)은 일치율 분모에서 제외합니다.

## 프로젝트별 불변 조건
- 시험 판정은 **기본 OFF** 상태를 유지합니다.
- 시험 판정은 담당자 단말 내부 비교용이며 환자 응답·재고·알림을 변경하지 않습니다.
- **수동 응답과 시험 판정의 일치율을 실제 물리적 재고 정확성이나 조제 가능성으로 해석·표기하지 않습니다.**
- 순수 규칙 기반 판정을 유지하며, 외부 LLM 추가 및 환자 자동 회신은 `DEC-008~010` 검토 및 별도 사용자 승인 없이는 수행하지 않습니다.

## 금지 사항
- 시험 판정 결과를 환자에게 자동 전송하거나 `demo_inquiries.response_items`에 기록하지 않습니다.
- `mysql_demo`나 미래 시각/6시간 초과 오래된 기록을 유효 시험 근거로 통과시키지 않습니다.
- 격리 PostgreSQL 픽스처 통과만으로 전체 Supabase 통합 스택 또는 원격 운영 검증 완료로 표기하지 않습니다.

## 검증 방법
- 순수 규칙 테스트: `node --test backend/inventory_auto_reply/*.test.mjs`
- DB 회귀: `backend/supabase/tests/pharmacy_inventory_step1.sql` (시험 설정·판정·7일 비교·차단 케이스 포함)
- Flutter/단말: `apps/patient_app/test/counter_live_session_test.dart`

## 완료 기준
- 기본 OFF, 설정 저장·재로그인 유지, 비간섭(문의/재고 미변경), 7일 `staff_manual` 비교 집계(`demo_auto` 제외), 타 약국/일반 계정 차단 검증이 모두 `PASS`했습니다.
