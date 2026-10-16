# YakRi 문서 안내

> 갱신: 2026-10-14. 최신 앱 설치·검사는 인계 보드와 10-14 처방전 보고서를 따른다. 먼저 현재 인계와 다음 TODO를 읽고, 과거 기록은 필요할 때만 연다.

| 문서                                                              | 책임과 읽을 때                                              |
| ----------------------------------------------------------------- | ----------------------------------------------------------- |
| [AI_HANDOFF](AI_HANDOFF.md)                                       | 최신 검증/배포/설치·현재 점유·다음 담당 작업                |
| [PROJECT_PLAN](PROJECT_PLAN.md)                                   | 제품 범위·기능·사용자 흐름                                  |
| [ARCHITECTURE](ARCHITECTURE.md)                                   | 현재 기술 구조·데이터/권한·수신/응답/만료                   |
| [LEGAL_COMPLIANCE](LEGAL_COMPLIANCE.md)                           | 법적 기준·의료 안전 경계·동의/보관/삭제·출시 판단           |
| [교수님 TODO](TODO_PROFESSOR_FEEDBACK.md)                         | 앞으로 실행할 단계·비교 실험 설계·원자료 표                 |
| [출시 체크리스트](RELEASE_CHECKLIST.md)                           | 네이티브·운영·스토어 출시 전 검사                           |
| [기술/데이터 근거](TECHNICAL_FEATURES.md)                         | 수집 원천·스냅샷 건수·확보량 계산                           |
| [기술 스택 로고](../source/기술스택/README.md)                      | 발표용 SVG 원본·출처·브랜드 권리 안내                       |
| [조원 QA·촬영 TODO](TEAM_QA_VIDEO_TODO_2026-10-14.md)               | 역할별 점검표·발표 영상 장면·개인정보 확인                 |
| [교수님 답변 보고서](reports/PROFESSOR_FEEDBACK_ACTION_REPORT.md) | PF별 현재 근거·남은 조건·답변 초안                          |
| [TROUBLESHOOTING](TROUBLESHOOTING.md)                             | 오류 재현·원인·수정·재발 방지. 현재 상태의 대체 문서가 아님 |
| [API 계약](../contracts/openapi.yaml)                             | 앱/웹/서버 필드·RPC 변경 전 대조                            |

## 기록 운영

- 현재 상태는 인계 보드, 앞으로 할 일은 TODO, 구조/제품/법적 판단은 각 책임 문서에 한 번만 관리한다.
- 날짜별 reports와 JSON은 실행 증거이므로 보존한다. 과거 실패도 후속 해결과 함께 읽는다.
- 끝난 항목을 진행 중 표에 쌓지 않는다. 오래된 상태는 보관 폴더로 옮기고 현재 문서에 요약·근거 링크를 남긴다.
- 중복 초안은 고유 정보·재현/복구 근거·들어오는 링크를 확인한 뒤 정리한다. 이번에는 고유 검증 보고서를 삭제하지 않았다.
- [10-12 정리 전 원문](archive/2026-10-12/README.md), [초기 인계](archive/AI_HANDOFF_ARCHIVE.md), [09-17~10-02 완료 기록](archive/AI_HANDOFF_COMPLETED_2026-09-17_2026-10-02.md).

## 최신 기능과 확인 경로

- 현재 상태·Git·다음 작업: [인계 보드](AI_HANDOFF.md).
- 관리자 서명 열람: 관리자 로그인 → 동의·서명 보관 내역 → 사유 5자 이상 → 불러오기 → 증빙 열람. [관리자 화면](https://yakri-demo.pages.dev/#/admin).
- 최신 서명 원본 보관·서버 증빙·배포/설치 검증: [SIGNATURE_STORAGE_2026-10-12](reports/SIGNATURE_STORAGE_2026-10-12.md).
- 처방전 확인 UI·복수 약품 검색·GreenVision 1.0.0(3): [10-14 보완 보고서](reports/PRESCRIPTION_BATCH_SEARCH_2026-10-14.md).
- 웹 시연 QR·기술 적용 포스터와 조원 프리릴리즈 설명: [사전검증 릴리즈 메모](reports/TEAM_QA_PRERELEASE_2026-10-14.md).
- 비즈니스 모델 포스터·새 구조도와 기존 자료 비교: [10-16 사업·아키텍처 정리](reports/BUSINESS_MODEL_ARCHITECTURE_2026-10-16.md).
- 교수님 PF-01·02 비교 실험: [실행서·집계 방법](reports/PROFESSOR_COMPARISON_RUNBOOK_2026-10-14.md). 약국 파일럿: [인터뷰 패키지](reports/PROFESSOR_PHARMACY_PILOT_PACK_2026-10-14.md). 출시 전 전문 검토: [공식 출처·갭 표](reports/PROFESSOR_RELEASE_REVIEW_GAPS_2026-10-14.md).

- 상태 정리 전 원문: [인계](archive/2026-10-12/before_status_refresh/AI_HANDOFF.md), [교수님 보고서](archive/2026-10-12/before_status_refresh/PROFESSOR_FEEDBACK_ACTION_REPORT.md).
