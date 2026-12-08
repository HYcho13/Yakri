---
name: yakri-pharmacy-workflow
description: "YakRi 약국 담당자 업무 워크플로 스킬. 약국 웹 포털(StaffWorkspacePage), 앱 담당자 화면, iPad 카운터 단말(tool/counter_showcase), Windows POS 시제품(apps/pharmacy_pos) 및 약국 초기 설정 초안(pharmacy_setup_draft) 작업 시 활성화한다."
---

# YakRi Pharmacy Workflow (`yakri-pharmacy-workflow`)

## 적용 조건 및 활성화 대상
- 약국 담당자의 문의 접수·품목별 수동 응답·필터/갱신·약국 초기 설정 초안·재고 조회 화면(`apps/pharmacy_portal/src/pages/StaffWorkspacePage.tsx`, `apps/pharmacy_portal/src/features/pharmacy/`, `apps/patient_app/lib/ui/features/pharmacy/`, `apps/patient_app/tool/counter_showcase/`, `apps/pharmacy_pos/`)을 수정하거나 UX·업무 부담을 검증할 때 활성화합니다.

## 필수 참조 문서 (SSOT)
- 교수님 피드백·단말 대조표: [`docs/reports/PROFESSOR_FEEDBACK_ACTION_REPORT.md`](../../../docs/reports/PROFESSOR_FEEDBACK_ACTION_REPORT.md) (PF-02, PF12-03~06)
- 약국 초기 설정 계약·마이그레이션: [`contracts/openapi.yaml`](../../../contracts/openapi.yaml#L9-L39), [`backend/supabase/migrations/20261208025800_pharmacy_setup_drafts.sql`](../../../backend/supabase/migrations/20261208025800_pharmacy_setup_drafts.sql)
- POS 시제품: [`apps/pharmacy_pos/README.md`](../../../apps/pharmacy_pos/README.md), [`apps/pharmacy_pos/lib/demo_stock_ledger.dart`](../../../apps/pharmacy_pos/lib/demo_stock_ledger.dart)

## 업무 절차
1. **승인 권한·약국 범위 확인:** 로그인 직후 서버 승인 상태와 소속 약국 목록을 확인하고, 권한 변경/철회 응답을 받으면 즉시 화면의 문의·재고·초안 자료를 비웁니다.
2. **문의 처리 UX 보존:**
   - 새 문의가 있으면 `응답 필요` 필터를 우선 표시하고, 공식 품목명·규격과 문의 상태를 먼저 보여줍니다.
   - 5초 전경 자동 갱신 중에도 현재 선택한 문의와 작성 중인 품목별 응답 초안을 유지합니다(숨김 탭·백그라운드에서는 조회 중지).
   - 다품목 문의에서 모든 품목을 수동 선택하기 전까지 전송 버튼을 잠그고 미선택 품목 이동을 제공합니다.
   - iPad 단말 숫자 키(`1/2/3`)는 다음 미선택 품목 상태 지정만 수행하며 전송 버튼을 대신 누르지 않습니다.
3. **약국 초기 설정 공동 초안:** 운영자 대리 준비와 승인 담당자 검토가 `expected_version` 낙관적 잠금(`SQLSTATE 40001`)으로 충돌을 안전하게 감지하며, 초안 저장이 공개 약국 디렉터리·재고·자동 회신을 변경하지 않음을 유지합니다.
4. **POS 시제품 경계 유지:** `apps/pharmacy_pos`의 `demo_stock_ledger.dart` 가상 입출고·실사 원장과 실제 서버 읽기(`live_workspace.dart`) 및 실제 업체 POS 연동을 명확히 분리합니다.

## 프로젝트별 불변 조건
- 완료된 문의는 서버 `response_items`에서 읽기 전용으로 복원하며 로컬 초안을 저장된 답변처럼 보이지 않게 합니다.
- 참고 재고 표시는 코드와 전체 품목명이 일치할 때만 보여주며 담당자 응답을 미리 선택하지 않습니다.
- 약국 담당자의 직접 접수 중지 권한, OS 푸시 실운영, 실제 결제 승인, 외부 POS 업체 연동은 구현·검증 완료로 표시하지 않습니다.

## 금지 사항
- 담당자 수동 응답을 임의로 자동 회신(예: 3초/15~30초 미응답 매크로)으로 전환하지 않습니다.
- Windows 실기기·실물 iPad에서 미실행한 빌드나 현장 약사 미관찰 상태를 업무 부담 감소 완료로 표기하지 않습니다.
- iPad 카운터 가상 결제를 실제 상품 주문·실결제·재고 예약에 연결하지 않습니다.

## 검증 방법
- 웹: `StaffWorkspacePage.test.tsx`, `PharmacySetupEditor.test.tsx`, Chrome 1440/820/390px 반응형 확인
- 앱/단말: `staff_tablet_ux_test.dart`, `staff_workspace_refresh_test.dart`, `counter_live_session_test.dart`
- POS: `apps/pharmacy_pos` `flutter analyze`, `flutter test` (`widget_test.dart`, `live_workspace_test.dart`, `demo_stock_ledger_test.dart`)

## 완료 기준
- 전 품목 수동 선택 잠금, 갱신 중 초안 유지, 권한 변화 시 자료 숨김, 버전 충돌 감지 회귀 테스트가 모두 `PASS`했습니다.
