---
name: yakri-medication-integrity
description: "YakRi 의약품 OCR, 약품명 검색, 심평원(HIRA) 공식 기준정보 대조, 제품명·함량·제형 검증 및 공식 외부 링크 정책 준수 스킬. OCR 파이프라인, 약품 검색 RPC, 카탈로그 갱신, 문의 품목 검증 로직 작업 시 활성화한다."
---

# YakRi Medication Integrity (`yakri-medication-integrity`)

## 적용 조건 및 활성화 대상
- 처방전·약봉투 온디바이스 OCR(`apps/patient_app`), 약품명 직접 검색(`patientRepository.ts`, `search_medicines`), 다품목 공식 제품 선택, HIRA 카탈로그 ETL(`scripts/medicine_catalog/`) 및 문의 품목 서버 검증(`verified_inquiry_medicines`)을 수정·검증할 때 활성화합니다.

## 필수 참조 문서 (SSOT)
- 의약품 신원 확인 경계: [`docs/PROJECT_PLAN.md`](../../../docs/PROJECT_PLAN.md#약품-신원-확인-경계-2026-10-07-수정)
- 공공데이터·약품 사진·공식 정보 정책: [`docs/LEGAL_COMPLIANCE.md`](../../../docs/LEGAL_COMPLIANCE.md#53-공공데이터) (5.3~5.4절)
- HIRA 컬럼 매핑 및 14일 수동 갱신: [`docs/HIRA_MEDICINE_COLUMN_MAPPING.md`](../../../docs/HIRA_MEDICINE_COLUMN_MAPPING.md), [`scripts/medicine_catalog/README.md`](../../../scripts/medicine_catalog/README.md)
- 검증 SQL: [`backend/supabase/tests/verified_inquiry_medicines.sql`](../../../backend/supabase/tests/verified_inquiry_medicines.sql)

## 업무 절차
1. **OCR 입력 처리:** 온디바이스 OCR(iOS Apple Vision / Android ML Kit)로 텍스트 후보를 추출하고, 이름·연락처·주민번호·병원·의사·복용 안내 등 민감·행정 줄을 제외합니다. 촬영 원본은 분석 및 `12x16` 전체 가림 미리보기 생성 직후 삭제합니다.
2. **공식 기준정보 대조:** OCR 텍스트와 직접 입력값은 **검색어**로만 취급합니다. 활성 기준정보(`medicines`)에서 제품코드·제품명·함량·제형·성분코드를 조회하고 사용자가 직접 선택해야만 확인 상태로 전환합니다.
3. **수정·실패 시 상태 해제:** 사용자가 검색어를 수정하거나 결과가 0건이거나 통신에 실패하면 이전 확인 상태를 즉시 해제합니다.
4. **서버 강제 검증:** 문의 생성 RPC에서 활성 기준정보의 `product_code`와 `display_name` 일치를 검증하여 미등록·불일치·비활성 품목의 저장을 차단합니다.
5. **공식 정보 외부 참조:** 낱알/포장 사진 직접 번들링 대신 사용자가 선택한 식약처 의약품안전나라(`https://nedrug.mfds.go.kr/searchDrug`) 외부 링크로 연결하며, 링크 쿼리에 약품명·처방전 정보·사용자 식별자를 넣지 않습니다.

## 프로젝트별 불변 조건
- OCR 결과는 절대 공식 의약품 확정 정보가 아닙니다.
- 검색 0건은 의약품 미존재나 전문/일반의약품 분류를 의미하지 않으며, 제품명·함량 재확인 및 약사 문의로 안내합니다.
- `전문의약품` 표시는 공식 기준정보에서 분류가 확인된 경우에만 사용합니다.
- 서로 다른 공공 원천은 명시적 공식 식별자가 일치할 때만 연결하며, 이름 유사도만으로 의료 데이터 관계를 확정하지 않습니다.
- 카탈로그 수동 갱신 시 5% 이상 급감(누락) 안전장치를 우회하지 않습니다.

## 금지 사항
- 처방전·약봉투 원본 이미지 또는 OCR 전체 원문을 서버에 전송·보관하거나 외부 AI에 전달하지 않습니다.
- 약품 사진 색인이나 인라인 낱알·포장 이미지를 출시 앱·웹 번들에 다시 포함하지 않습니다(`LEGAL_COMPLIANCE.md` 5.4절).
- 중단된 증상 기반 제품 검색(`symptom-search`) 진입점을 승인(DEC-006) 없이 재개하지 않습니다.
- 약품 사진이나 공식 코드를 근거로 복용 적합성·대체 가능성·실재고를 판정하지 않습니다.

## 검증 방법
- DB: `backend/supabase/tests/database/medicine_catalog_test.sql`, `backend/supabase/tests/verified_inquiry_medicines.sql`
- Python ETL/OCR 평가: `scripts/medicine_catalog/` 단위 테스트 및 `tools/ocr_quality/` 테스트
- Flutter/Web: OCR 후보 필터·다품목 선택·0건 안내·번들 사진 색인 제외 검증 테스트

## 완료 기준
- 미확인 텍스트·불일치 코드·비활성 품목으로 문의 생성이 서버에서 거부됨을 확인했습니다.
- 출시 번들에 약품 사진 색인이 포함되지 않고, OCR 원본 삭제·민감정보 제외 회귀 테스트가 `PASS`했습니다.
