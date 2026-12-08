---
name: yakri-assistant-safety
description: "YakRi 사용자 도우미(약리 길잡이) 및 약국 업무 도우미(StaffOperationsAssistant)의 규칙 기반 안전성·권한 격리·개인정보 보호 검증 스킬. 도우미 UI, 분류 규칙, 재고/문의 요약 로직 수정 시 활성화한다."
---

# YakRi Assistant Safety (`yakri-assistant-safety`)

## 적용 조건 및 활성화 대상
- 사용자 도우미(`apps/pharmacy_portal/src/features/help/ServiceHelpPanel.tsx`, `serviceHelpIntent.ts`, `serviceHelpContent.ts`, `apps/patient_app/lib/ui/features/help/views/service_help_screen.dart`) 및 약국 업무 도우미(`apps/pharmacy_portal/src/features/help/StaffOperationsAssistant.tsx`, `scanInventory.ts`)를 수정·검증할 때 활성화합니다.

## 필수 참조 문서 (SSOT)
- 자연어 안내 안전 경계: [`docs/LEGAL_COMPLIANCE.md`](../../../docs/LEGAL_COMPLIANCE.md#2026-11-17-서비스-안내-자연어-입력-범위)
- 결정 대기(`DEC-010`): [`docs/AI_HANDOFF.md`](../../../docs/AI_HANDOFF.md#결정-대기)
- 구현 근거: [`apps/pharmacy_portal/src/features/help/ServiceHelpPanel.tsx`](../../../apps/pharmacy_portal/src/features/help/ServiceHelpPanel.tsx), [`apps/pharmacy_portal/src/features/help/StaffOperationsAssistant.tsx`](../../../apps/pharmacy_portal/src/features/help/StaffOperationsAssistant.tsx)

## 업무 절차
1. **두 도우미의 역할 분리 검증:**
   - **사용자 도우미(약리 길잡이):** 서비스 사용 안내(고정 검토 FAQ), 본인 문의 내역 화면 이동(로그인 확인 경유), 주변 약국 찾기 경로만 제공합니다.
   - **약국 업무 도우미:** 승인된 소속 약국의 문의 대기 건수 요약 및 재고 기록 읽기/전체 페이지 점검(`scanInventory`)만 제공합니다.
2. **규칙 기반·원문 비전송 확인:** 사용자 자유 문장 입력이 기기/브라우저 내 규칙(`classifyServiceHelp`)으로만 분류되고 네트워크 요청, 서버 로그, 영구 저장소로 전송되지 않으며 입력 직후 초기화·패널 종료 시 소거되는지 확인합니다.
3. **재고 점검 정확성 확인:** 약국 업무 도우미가 기록 수량 `0` 품목과 기준시각 경과(`is_stale`) 품목을 명확히 구분하여 집계하고, "기록 수량은 현재 실제 재고와 다를 수 있음" 고지를 유지하는지 확인합니다.
4. **비동기 경합·읽기 전용 확인:** 요청 세대 번호(`request.current`)로 약국 전환·패널 닫기 시 이전 응답을 폐기하며, 도우미 동작 중 문의 응답·재고 쓰기 RPC가 일절 호출되지 않음을 확인합니다.

## 프로젝트별 불변 조건
- 두 도우미는 **규칙 기반** 구현이며 학습 모델이나 외부 LLM을 사용한 것처럼 설명하지 않습니다.
- 약국 업무 도우미는 승인된 소속 약국 외 다른 약국이나 일반 사용자에게 데이터를 노출하지 않습니다.
- 복약 지도, 복용량, 효능/부작용 판단, 대체조제 확정, 실시간 재고 보증 답변을 생성하지 않습니다.
- 질문 입력만으로 자동 약품 조회나 자동 문의 전송을 실행하지 않습니다.

## 금지 사항
- 별도 승인(`DEC-010`) 없이 외부 LLM API를 연결하거나 사용자/처방/약품 원문을 외부로 전송하지 않습니다.
- 도우미에서 환자에게 자동 회신을 보내거나 약국 재고 수량을 수정하지 않습니다.
- 민감정보 감지 경고를 완전한 개인정보 탐지 보장으로 표시하지 않습니다.

## 검증 방법
- 웹: `ServiceHelpPanel.test.tsx`, `StaffOperationsAssistant.test.tsx`, `scanInventory.test.ts`
- 앱: `apps/patient_app/test/ui/features/help/service_help_test.dart`
- 접근성·모션: 포커스 트랩, `Escape` 닫기, `aria-live="polite"`, `prefers-reduced-motion` 확인

## 완료 기준
- 두 도우미의 단위·컴포넌트 테스트가 모두 `PASS`하고, 외부 AI 호출·원문 저장·쓰기 RPC 호출이 0건임을 확인했습니다.
