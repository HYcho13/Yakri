---
name: yakri-inventory-integrity
description: "YakRi 약국 재고 CSV 검증·미리보기·명시적 확정 반영, 인쇄 재고표 로컬 OCR, 기준시각(as_of) 및 중복 no-op 무결성 스킬. 재고 업로드, inventory_prepare/commit/list RPC, inventory-source Edge Function 또는 재고 UI 작업 시 활성화한다."
---

# YakRi Inventory Integrity (`yakri-inventory-integrity`)

## 적용 조건 및 활성화 대상
- 약국 재고 CSV 파싱·검증·미리보기·확정(`inventory_prepare`, `inventory_commit`, `inventory_list`, `inventory_access`, `inventory_pharmacies`), 인쇄 재고표 로컬 OCR(`apps/pharmacy_portal/scripts/`, `apps/patient_app`), 로컬 MySQL 데모 커넥터(`backend/inventory_connector`, `inventory-source`) 작업 시 활성화합니다.

## 필수 참조 문서 (SSOT)
- 재고 RPC 계약: [`contracts/openapi.yaml`](../../../contracts/openapi.yaml#L77-L205)
- 스키마·RPC 마이그레이션: [`backend/supabase/migrations/20261117064746_pharmacy_inventory_step1.sql`](../../../backend/supabase/migrations/20261117064746_pharmacy_inventory_step1.sql)
- SQL 회귀 테스트: [`backend/supabase/tests/pharmacy_inventory_step1.sql`](../../../backend/supabase/tests/pharmacy_inventory_step1.sql)
- 흐름·검증 경계: [`docs/reports/INVENTORY_CSV_FLOW_2026-11-17.md`](../../../docs/reports/INVENTORY_CSV_FLOW_2026-11-17.md), [`docs/reports/INVENTORY_STEP1_OCR_CHATBOT_2026-11-17.md`](../../../docs/reports/INVENTORY_STEP1_OCR_CHATBOT_2026-11-17.md)

## 업무 절차
1. **입력 제약 확인:** UTF-8 CSV 5열(`product_code`, `display_name`, `quantity`, `unit`, `as_of`), 1~500행, 1MB 이하, 허용 단위(`정, 캡슐, 병, 상자, 포, 개, 앰플, 바이알, 튜브, 팩, mL, g`), 정수 수량(`0..1,000,000,000`), 타임존 명시 `as_of`(미래 시각·기존보다 오래된 덮어쓰기 금지)를 검증합니다.
2. **인쇄 재고표 OCR 경계:** 이미지와 원시 OCR 텍스트는 기기/브라우저 로컬에만 머무르며 서버 API로 전송하지 않습니다. 담당자가 5개 정규 필드를 직접 대조·수정한 뒤 기존 `source_kind = csv` 흐름으로 전달합니다.
3. **2단계 반영(미리보기 → 명시적 확정):** `inventory_prepare`는 검증과 20분 유효 `batch_id` 생성만 수행하며 재고를 변경하지 않습니다. 오류가 0건이고 담당자가 명시적으로 확정한 경우에만 `inventory_commit`을 호출합니다.
4. **멱등성·부분 갱신·경합 처리:** 동일 내용 지문(fingerprint) 재확정은 `already_applied = true` no-op으로 구분하여 표시하고, 누락 품목을 0으로 덮어쓰지 않으며(partial upsert), 동시/구버전 충돌 시 거절 후 재조회를 안내합니다.
5. **표시 경계 유지:** 모든 재고 목록과 도우미 요약에 `as_of` 기준시각, `is_stale` 여부, "기록 수량은 실제 실시간 재고·조제 가능과 다를 수 있음" 안내를 유지합니다.

## 프로젝트별 불변 조건
- 재고 기록은 특정 기준시각의 스냅샷이며 실시간 보유·조제 가능 확정이 아닙니다.
- 문서 기준시각, 제품 식별자, 단위, 누락 품목의 0 수량을 임의로 추정·자동 보완하지 않습니다.
- CSV 반영이나 `inventory-source` 조회가 환자 문의 응답을 자동 생성하지 않습니다.
- `mysql_demo`는 합성 데모 출처이며 실제 국내 약국 POS 업체 연동으로 표시하지 않습니다.
- 초안 작업 중 선택 약국 변경 시 이전 약국의 미리보기/초안을 즉시 폐기합니다.

## 금지 사항
- 원본 CSV 파일이나 인쇄 재고표 이미지를 서버에 무단 보관하지 않습니다.
- 검증 오류가 남아 있는 배치를 부분 강제 커밋하지 않습니다.
- 실제 확보되지 않은 국내 3사 POS 엑셀 양식이나 허가 없는 외부 업체 API 연결을 구현 완료로 표기하지 않습니다.

## 검증 방법
- DB: `backend/supabase/tests/pharmacy_inventory_step1.sql`
- 로컬 통합: `scripts/qa_inventory_local.py`, `backend/inventory_connector/verify_local.py`
- 웹/앱: `scanInventory.test.ts`, 재고 OCR/CSV 파서·미리보기·확정·no-op·타약국 403 테스트

## 완료 기준
- CSV 검증·미리보기 → 명시적 확정 → 재로그인/서버 재조회 → 동일 파일 no-op → 타 약국 403 차단 회귀가 모두 `PASS`했습니다.
