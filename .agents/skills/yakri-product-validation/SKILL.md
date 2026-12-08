---
name: yakri-product-validation
description: "YakRi 교수님 피드백 핵심 2축(환자가 전화 대신 약리를 쓸 이유, 약사가 자발적으로 응답할 이유·업무 효익) 검증 및 실험 집계 스킬. 비교 실험 설계, 역할극/약사 파일럿 기록, 교수님 피드백 원장 갱신 시 활성화한다."
---

# YakRi Product Validation (`yakri-product-validation`)

## 적용 조건 및 활성화 대상
- 전화 vs 약리 비교 실험 준비·집계, 현직 약사 인터뷰·파일럿 설계, 교수님 피드백 원장([`PROFESSOR_FEEDBACK_ACTION_REPORT.md`](../../../docs/reports/PROFESSOR_FEEDBACK_ACTION_REPORT.md)) 및 [`TODO_PROFESSOR_FEEDBACK.md`](../../../docs/TODO_PROFESSOR_FEEDBACK.md) 갱신 시 활성화합니다.

## 필수 참조 문서 (SSOT)
- 비교 실험 실행서: [`docs/reports/PROFESSOR_COMPARISON_RUNBOOK_2026-10-14.md`](../../../docs/reports/PROFESSOR_COMPARISON_RUNBOOK_2026-10-14.md)
- 근본 문제 실행 계획·15분 약사 질문: [`docs/reports/PROFESSOR_ROOT_PROBLEM_ACTION_2026-11-24.md`](../../../docs/reports/PROFESSOR_ROOT_PROBLEM_ACTION_2026-11-24.md)
- 약국 파일럿 팩: [`docs/reports/PROFESSOR_PHARMACY_PILOT_PACK_2026-10-14.md`](../../../docs/reports/PROFESSOR_PHARMACY_PILOT_PACK_2026-10-14.md)
- 피드백 원장: [`docs/reports/PROFESSOR_FEEDBACK_ACTION_REPORT.md`](../../../docs/reports/PROFESSOR_FEEDBACK_ACTION_REPORT.md)
- 익명 CSV 집계 도구: [`scripts/professor_feedback/analyze_comparison.py`](../../../scripts/professor_feedback/analyze_comparison.py)

## 업무 절차
1. **PF-ID 및 완료 조건 선행 확인:** 작업 전 `PROFESSOR_FEEDBACK_ACTION_REPORT.md`의 관련 `PF-ID` / `PF12-ID`와 남은 완료 조건을 확인합니다.
2. **교차 비교 실험 설계 및 지표 수집 (전화 vs 약리):**
   - **환자 지표:** 직접 문의 시도 횟수, 직접 사용 시간(초), 답변 대기 시간(초), 방문 전 확인 성공 여부, 무응답 비율, 전화 전환 비율.
   - **약국 지표:** 문의당 직접 응대 시간(초), 추가 품목 확인(되묻기) 횟수, 화면 전환·클릭 횟수, 문의 처리율, 미응답·지연 건수, 업무 중단 정도.
   - 공정 조건: 동일 가상 품목(1품목/3품목), 방식 순서 교차(`first`/`second`), 동일 응답 제한 시간, 연습 1회 제외, 실제 약국에 무허가 전화 금지.
3. **익명 원자료 집계:** 환자 이름·전화번호·위치·실제 처방전 없이 익명 CSV를 `analyze_comparison.py`로 집계합니다. 실패(`failure`), 무응답(`no_response`), 중단(`aborted`), 전화 전환 건을 삭제하지 않고 별도 비율로 함께 보고합니다.
4. **역할극 vs 현장 파일럿 구분:** 학생/팀 역할극(절차 비교) 결과와 현직 약사 실사용 파일럿 결과를 절대 혼동하지 않습니다.
5. **원장 갱신 및 개선 연계:** 실측 결과와 약사 피드백에서 실제로 확인된 병목만 Phase E 제품 개선 대상으로 선정합니다.

## 프로젝트별 불변 조건
- 기능 구현·자동 테스트 통과·발표 리허설 완료를 **실제 사용자 효익/약사 업무 경감 완료**로 표기하지 않습니다.
- 실측 원자료가 0건인 지표(시간 절감률, 만족도, OCR 96%, 재방문·매출 증가, 지불 의사)를 확정 수치로 인용하지 않습니다.
- 단골 약국 지정, 약국 수신 동의, 문의 응답, 실제 방문을 각각 별도 사건으로 구분합니다.

## 금지 사항
- 실패·무응답·중단 행을 제외하고 성공 사례만으로 우위를 과장하지 않습니다.
- 허가 없이 실제 약국에 시험 전화를 걸거나 실제 환자·약사의 개인정보를 CSV/보고서에 기록하지 않습니다.
- 검증되지 않은 가설(예: "단골이 매출을 높인다", "15~30초 자동 매크로")을 기검증 사실로 작성하지 않습니다.

## 검증 방법
- 익명 비교 집계기 단위 테스트: `python3 -m unittest discover -s scripts/professor_feedback` (또는 해당 테스트 파일 실행)
- 원자료 CSV 스키마 검사 및 결측·실패·무응답 행 보존 확인

## 완료 기준
- PF-ID별 실제 검증 결과·근거·잔여 작업이 원장에 구분 기록되었으며, 실측 전/후 상태가 정확히 분리되어 있습니다.
