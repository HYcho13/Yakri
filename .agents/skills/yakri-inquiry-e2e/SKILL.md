---
name: yakri-inquiry-e2e
description: "YakRi 핵심 의약품 문의 생성·접수·담당자 수동 응답·환자 확인·만료·취소·재조회 및 CSV 반영 12단계 E2E 통합 검증 스킬. 문의 왕복 흐름, 문의함, 응답 만료, 중복 방지(idempotency) 또는 E2E 통합 테스트를 다룰 때 활성화한다."
---

# YakRi Inquiry E2E (`yakri-inquiry-e2e`)

## 적용 조건 및 활성화 대상
- 환자 앱(`apps/patient_app`), 환자 웹/약국 포털(`apps/pharmacy_portal`), iPad 단말(`tool/counter_showcase`), 또는 Supabase RPC에서 문의 생성·조회·접수·수동 응답·취소·만료 흐름을 수정하거나 통합 검증할 때 활성화합니다.
- 격리 PostgreSQL 검증과 전체 Supabase 스택 통합 검증, 실기기 검증을 엄격히 구분해 보고해야 할 때 사용합니다.

## 필수 참조 문서 (SSOT)
- 최상위 규칙: [`AGENTS.md`](../../../AGENTS.md)
- 핵심 흐름·예외 상태: [`docs/PROJECT_PLAN.md`](../../../docs/PROJECT_PLAN.md)
- 문의·만료·취소 구조: [`docs/ARCHITECTURE.md`](../../../docs/ARCHITECTURE.md)
- 공유 API 계약: [`contracts/openapi.yaml`](../../../contracts/openapi.yaml)
- 기존 통합 테스트: [`apps/patient_app/integration_test/two_simulators_local_qa_test.dart`](../../../apps/patient_app/integration_test/two_simulators_local_qa_test.dart), [`scripts/qa_idempotency_concurrency.py`](../../../scripts/qa_idempotency_concurrency.py)

## 업무 절차 (12단계 핵심 E2E)
1. **환경 및 데이터 경계 확인:** 승인된 로컬(Docker Supabase) 또는 별도 승인된 QA 환경인지 확인하고, 합성 QA 계정·합성 의약품/재고 데이터만 준비합니다.
2. **환자 흐름(1~3):** 테스트 환자 로그인 → 공식 기준정보(제품코드·제품명·함량·제형) 명시적 선택 → 참여 QA 약국에 문의 생성(중복 탭/재시도 멱등성 포함).
3. **담당자 흐름(4~6):** 별도 승인된 담당자 계정으로 로그인 → 소속 약국 문의 조회·접수 → 전 품목 수동 상태 선택 후 응답 전송.
4. **환자 확인·만료(7~8):** 최초 환자 계정에서 응답 내용·출처(`staff_manual` vs `demo_auto`)·응답 시각·만료 시각(10분 TTL) 및 만료 시 `재확인 필요` 전환을 확인.
5. **재고 반영·재조회(9~11):** 담당자 화면에서 CSV 검증·미리보기 → 명시적 확정 후 반영 → 재로그인 및 실제 서버 재조회로 영속성 확인.
6. **접근 차단(12):** 일반 사용자 계정과 타 약국 소속 담당자 계정에서 문의·응답·재고 접근이 `403`/빈 결과로 차단됨을 확인.
7. **정리 및 보고:** 합성 테스트 데이터를 정리(또는 롤백)하고, `PASS`/`FAIL`/`BLOCKED`/`NOT RUN`과 실행 환경(격리 Postgres vs 전체 Supabase vs 브라우저 vs 시뮬레이터/실기기)을 분리 기록합니다.

## 프로젝트별 불변 조건
- 문의 응답은 반드시 `약국 직접 응답` 출처, 응답 시각, 만료 시각을 함께 유지합니다.
- 응답 목록은 서버가 계산한 거리 오름차순(동거리 약국명순)을 변경하지 않습니다.
- 요청 TTL과 응답 TTL(10분)을 혼동하지 않습니다.
- 중복 전송/응답 유실 재시도 시 동일 요청이 중복 문의 행을 생성하지 않아야 합니다.
- 시연 자동 응답(`demo_auto`)은 실제 약국 수동 왕복(`staff_manual`) 성공으로 대체하지 않습니다.

## 금지 사항
- 실제 환자 데이터, 실명, 실제 처방전 원본 또는 운영(Production) 약국 계정을 테스트에 사용하지 않습니다.
- 동일 계정에서 환자/담당자를 혼용한 완료 진입만으로 다중 계정 왕복을 `PASS`로 표기하지 않습니다.
- 실물 iPad·Windows·iPhone 미실행 결과를 `PASS`로 표기하지 않습니다.
- 사전 승인 없이 원격 마이그레이션이나 운영 DB 쓰기를 수행하지 않습니다.

## 검증 방법
- 로컬 DB: `backend/supabase/tests/` (`demo_inquiries.sql`, `demo_inquiry_idempotency.sql`, `project_inquiry_idempotency.sql`, `idempotency_cross_mode_review.sql`, `pharmacy_inventory_step1.sql`) 및 `tests/database/inquiry_delivery_test.sql`
- Flutter: `flutter test` + `integration_test/two_simulators_local_qa_test.dart`
- 웹: `npm test` + `.agents/skills/webapp-testing` 기반 실제 브라우저 다중 세션(환자↔담당자↔차단) E2E

## 완료 기준
- 12단계 시나리오의 각 단계 결과가 실제 실행 명령과 출력 근거와 함께 기록되어 있습니다.
- 격리 DB, 전체 Supabase 스택, 브라우저, 시뮬레이터, 실기기 검증 상태가 혼선 없이 분리 표기되어 있습니다.
