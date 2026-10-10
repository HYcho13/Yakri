# Markdown 검토·최신화 — 2026-10-05

## 범위와 확인 방법

- 대상: `rg --files -g '*.md'`에 잡힌 YakRi 저장소 Markdown 71개. 의존성·빌드 결과·Git 제외 로컬 키/샘플 파일 및 별도 GWDC 저장소는 대상에 포함하지 않았다.
- 전체 문서의 본문·제목·날짜·상대 링크·앵커를 읽어 구조와 상태 표현을 점검했다. 주요 owner 문서·README·배치 보고서는 코드와 대조했고, 긴 과거 인계 기록과 법률 적용표는 전체 텍스트 구조/반복 행 검사와 현재 관련 상태 중심으로 검토했다.
- 현재 소스와 기존 작업 기록·로컬 JSON을 기준으로 최신화했다. 이번에 원격 DB/API·배포 사이트·실기기·법령을 새로 확인하거나 앱 테스트/빌드를 실행한 것은 아니다. 법률 적용표의 결론·검토일을 새 법률 자문처럼 갱신하지 않았다.
- 대조 HEAD `80d0019`, 작업 브랜치 `codex/feature/medicine-catalog`. 기존 앱·웹·백엔드 미커밋 변경을 유지했다.

## 바로잡은 내용

| 항목 | 수정 | 근거 |
| --- | --- | --- |
| 인계 보드 | 재개일·HEAD·실제 최신 상태, 완료 상세 아카이브 분리 | 현재 Git·10-02까지의 완료 기록 |
| 증상 검색 | 과거 활성화 플래그 안내 제거, debug/release 잠정 중단 표시 | `main.dart`, `symptom-search/index.ts`·`paused.ts` |
| OCR | 현재 iOS Apple Vision/Android ML Kit, 과거 Simulator 제약과 품질 QA 구분 | 플랫폼 채널·09-21 교체 및 설치 기록 |
| 지도 | Kakao 기본/OSM 대체·iOS 등록 이력·Android/실표시 대기 구분 | `main.dart`·Kakao availability·10-01 기록 |
| 약관 | `documents.ts` 원문, 웹 내부 JSON 문서·앱 생성 경로 | `sync_legal_documents.dart`·웹 legal repository |
| 복용약 | secure storage와 명시적 동기화/레거시 가져오기 구분 | saved medicine repositories |
| 배포/서명 | 개발자 서명 설치와 스토어 배포 구분, 성공한 라이트/실패한 다크 후속 설치 구분 | 10-02 sequence3460 및 후속 오류 기록 |
| 사진 | 낱알/포장 구분, 약학정보원 접수 및 유료 계약 회신 반영 | 공통 포장 manifest 0·Worker A/B JSON·09-29 회신 기록 |
| 기기 테스트 범위 | Fake Repository UI 통합과 실제 서버/약국 E2E 구분 | `patient_core_flow_test.dart` |
| 법적 결정 참조 | 가격 금지를 복용약 DEC-005 승인과 혼동한 문장 정정 | 법 준수 기준 3.2·인계 결정 표 |
| 초기 자료 | Claude 메모·Splash 브리프·포털 초기 감사·배치 next 안내에 과거 기록 표시 | 후속 코드·owner 문서 |

## 보존과 검증

- 이전 재개 메모와 완료 상세는 [완료 아카이브](../archive/AI_HANDOFF_COMPLETED_2026-09-17_2026-10-02.md)에 보존했다. 이동 시 상대 링크만 한 단계 보정했고 이를 역변환해 원문 블록이 그대로 포함됨을 검사했다.
- 최초 [담당별 아카이브](../archive/AI_HANDOFF_ARCHIVE.md), 발표 원고·교수 피드백·법률 조문 감사·날짜별 수집 기록의 근거를 보존했다.
- 문서 전체 상대 링크·내부 앵커 검사와 변경 문서 공백 검사를 실행한다. 검증 완료 결과는 아래에 기록한다.
- 이번 작업은 문서만 변경하며 네트워크 수집·문의 발송·계약·결제·원격 변경·기기 설치·배포·커밋을 수행하지 않았다.

## 남은 실제 작업

1. GreenVision 후속 다크 아이콘 업데이트와 Kakao 지도 실표시 확인, 팀 기기의 개발자 신뢰 후 실행.
2. Android 플랫폼 등록·실기기 OCR/권한/접근성, 실제 처방전 품질·개인정보 제외·임시파일 삭제 확인.
3. 약국 자격/전문 응답 권한·운영 계약 확정 후 실제 계정 E2E.
4. 포장 사진 코드별 동일성·사용 범위 확정 후 등록. 후보 파일 수를 95% 확보율로 발표하지 않기.
5. 공개 운영자 고지·민감정보/위치 고지·법률 검토·스토어 배포 조건 완료. 상세는 [출시 체크리스트](../RELEASE_CHECKLIST.md).

## 최초 검토 대상 71개

아래의 `최신화`는 이번 세션에서 본문/현재 상태 안내를 변경한 문서다. `보존`은 구조·관련 상태를 검토한 뒤 기존 근거/안내를 유지한 문서다. 새 보고서와 새 아카이브 2개는 최초 71개에 포함하지 않는다.

| 문서 | 처리 |
| --- | --- |
| [AGENTS.md](../../AGENTS.md) | 보존 |
| [CLAUDE_SESSION_NOTES.md](../../CLAUDE_SESSION_NOTES.md) | 최신화 |
| [README.md](../../README.md) | 최신화 |
| [YakRi_SPLASH_MOTION_BRIEF.md](../../YakRi_SPLASH_MOTION_BRIEF.md) | 최신화 |
| [YakRi_STEP5_2분발표.md](../../YakRi_STEP5_2%EB%B6%84%EB%B0%9C%ED%91%9C.md) | 보존 |
| [apps/patient_app/README.md](../../apps/patient_app/README.md) | 최신화 |
| [apps/patient_app/ios/Runner/Assets.xcassets/LaunchImage.imageset/README.md](../../apps/patient_app/ios/Runner/Assets.xcassets/LaunchImage.imageset/README.md) | 보존 |
| [apps/pharmacy_portal/README.md](../../apps/pharmacy_portal/README.md) | 최신화 |
| [backend/supabase/README.md](../../backend/supabase/README.md) | 최신화 |
| [backend/supabase/functions/symptom-search/README.md](../../backend/supabase/functions/symptom-search/README.md) | 보존 |
| [design/rollback/2026-09-22-web-before-motion/README.md](../../design/rollback/2026-09-22-web-before-motion/README.md) | 보존 |
| [design/rollback/2026-09-22-web-before-scroll-motion/README.md](../../design/rollback/2026-09-22-web-before-scroll-motion/README.md) | 보존 |
| [design/rollback/2026-09-23-web-hero3d-v1/README.md](../../design/rollback/2026-09-23-web-hero3d-v1/README.md) | 보존 |
| [design/rollback/2026-09-24-web-editorial-v1/README.md](../../design/rollback/2026-09-24-web-editorial-v1/README.md) | 보존 |
| [design/rollback/2026-10-01-before-light-app-icon/README.md](../../design/rollback/2026-10-01-before-light-app-icon/README.md) | 최신화 |
| [docs/AI_HANDOFF.md](../../docs/AI_HANDOFF.md) | 최신화 |
| [docs/ARCHITECTURE.md](../../docs/ARCHITECTURE.md) | 최신화 |
| [docs/HIRA_MEDICINE_COLUMN_MAPPING.md](../../docs/HIRA_MEDICINE_COLUMN_MAPPING.md) | 보존 |
| [docs/LEGAL_COMPLIANCE.md](../../docs/LEGAL_COMPLIANCE.md) | 최신화 |
| [docs/LEGAL_GUARDRAILS.md](../../docs/LEGAL_GUARDRAILS.md) | 보존 |
| [docs/PHARMACY_PORTAL_UX_AUDIT.md](../../docs/PHARMACY_PORTAL_UX_AUDIT.md) | 최신화 |
| [docs/PRESENTATION_REFERENCE_PROFESSOR_FEEDBACK.md](../../docs/PRESENTATION_REFERENCE_PROFESSOR_FEEDBACK.md) | 보존 |
| [docs/PROJECT_PLAN.md](../../docs/PROJECT_PLAN.md) | 최신화 |
| [docs/RELEASE_CHECKLIST.md](../../docs/RELEASE_CHECKLIST.md) | 최신화 |
| [docs/TECHNICAL_FEATURES.md](../../docs/TECHNICAL_FEATURES.md) | 최신화 |
| [docs/TROUBLESHOOTING.md](../../docs/TROUBLESHOOTING.md) | 최신화 |
| [docs/archive/AI_HANDOFF_ARCHIVE.md](../../docs/archive/AI_HANDOFF_ARCHIVE.md) | 보존 |
| [docs/design-web-search-reference.md](../../docs/design-web-search-reference.md) | 보존 |
| [docs/reports/2026-09-27-grouped-symptom-search.md](../../docs/reports/2026-09-27-grouped-symptom-search.md) | 최신화 |
| [docs/reports/2026-10-01-law-audit/README.md](../../docs/reports/2026-10-01-law-audit/README.md) | 보존 |
| [docs/reports/2026-10-01-law-audit/law-coverage.md](../../docs/reports/2026-10-01-law-audit/law-coverage.md) | 보존 |
| [docs/reports/2026-10-01-law-audit/medical-coverage.md](../../docs/reports/2026-10-01-law-audit/medical-coverage.md) | 보존 |
| [docs/reports/MEDICINE_PACKAGE_PHOTOS_2026-09-26.md](../../docs/reports/MEDICINE_PACKAGE_PHOTOS_2026-09-26.md) | 최신화 |
| [docs/reports/MEDICINE_PACKAGE_PHOTO_ACQUISITION_PLAN.md](../../docs/reports/MEDICINE_PACKAGE_PHOTO_ACQUISITION_PLAN.md) | 보존 |
| [docs/reports/MEDICINE_PACKAGE_PHOTO_BULK_REVIEW.md](../../docs/reports/MEDICINE_PACKAGE_PHOTO_BULK_REVIEW.md) | 최신화 |
| [docs/reports/MEDICINE_PACKAGE_PHOTO_PERMISSION_REQUEST.md](../../docs/reports/MEDICINE_PACKAGE_PHOTO_PERMISSION_REQUEST.md) | 최신화 |
| [docs/reports/MEDICINE_PHOTO_AUDIT_2026-09-26.md](../../docs/reports/MEDICINE_PHOTO_AUDIT_2026-09-26.md) | 최신화 |
| [postman/README.md](../../postman/README.md) | 보존 |
| [scripts/medicine_catalog/README.md](../../scripts/medicine_catalog/README.md) | 보존 |
| [scripts/medicine_photos/README.md](../../scripts/medicine_photos/README.md) | 보존 |
| [scripts/medicine_photos/package_audit/README.md](../../scripts/medicine_photos/package_audit/README.md) | 최신화 |
| [scripts/medicine_photos/package_audit/worker_a/ACADEMIC_INQUIRY_DRAFT.md](../../scripts/medicine_photos/package_audit/worker_a/ACADEMIC_INQUIRY_DRAFT.md) | 최신화 |
| [scripts/medicine_photos/package_audit/worker_a/BATCH_REPORT.md](../../scripts/medicine_photos/package_audit/worker_a/BATCH_REPORT.md) | 최신화 |
| [scripts/medicine_photos/package_audit/worker_a/README.md](../../scripts/medicine_photos/package_audit/worker_a/README.md) | 최신화 |
| [scripts/medicine_photos/package_audit/worker_b/APP_PHOTO_READINESS_REPORT.md](../../scripts/medicine_photos/package_audit/worker_b/APP_PHOTO_READINESS_REPORT.md) | 보존 |
| [scripts/medicine_photos/package_audit/worker_b/BATCH10_REPORT.md](../../scripts/medicine_photos/package_audit/worker_b/BATCH10_REPORT.md) | 보존 |
| [scripts/medicine_photos/package_audit/worker_b/BATCH2_REPORT.md](../../scripts/medicine_photos/package_audit/worker_b/BATCH2_REPORT.md) | 보존 |
| [scripts/medicine_photos/package_audit/worker_b/BATCH5_REPORT.md](../../scripts/medicine_photos/package_audit/worker_b/BATCH5_REPORT.md) | 보존 |
| [scripts/medicine_photos/package_audit/worker_b/BATCH6_REPORT.md](../../scripts/medicine_photos/package_audit/worker_b/BATCH6_REPORT.md) | 보존 |
| [scripts/medicine_photos/package_audit/worker_b/BATCH7_REPORT.md](../../scripts/medicine_photos/package_audit/worker_b/BATCH7_REPORT.md) | 보존 |
| [scripts/medicine_photos/package_audit/worker_b/BATCH8_REPORT.md](../../scripts/medicine_photos/package_audit/worker_b/BATCH8_REPORT.md) | 보존 |
| [scripts/medicine_photos/package_audit/worker_b/BATCH9_REPORT.md](../../scripts/medicine_photos/package_audit/worker_b/BATCH9_REPORT.md) | 보존 |
| [scripts/medicine_photos/package_audit/worker_b/CONTINUOUS_REPORT.md](../../scripts/medicine_photos/package_audit/worker_b/CONTINUOUS_REPORT.md) | 보존 |
| [scripts/medicine_photos/package_audit/worker_b/COOPERATION_REQUIREMENTS.md](../../scripts/medicine_photos/package_audit/worker_b/COOPERATION_REQUIREMENTS.md) | 보존 |
| [scripts/medicine_photos/package_audit/worker_b/DOMAIN_DISCOVERY_REPORT.md](../../scripts/medicine_photos/package_audit/worker_b/DOMAIN_DISCOVERY_REPORT.md) | 보존 |
| [scripts/medicine_photos/package_audit/worker_b/FEASIBILITY_REPORT.md](../../scripts/medicine_photos/package_audit/worker_b/FEASIBILITY_REPORT.md) | 보존 |
| [scripts/medicine_photos/package_audit/worker_b/NEXT_BATCH.md](../../scripts/medicine_photos/package_audit/worker_b/NEXT_BATCH.md) | 최신화 |
| [scripts/medicine_photos/package_audit/worker_b/REPORT.md](../../scripts/medicine_photos/package_audit/worker_b/REPORT.md) | 보존 |
| [scripts/medicine_photos/package_audit/worker_b/permission_requests/01_draft.md](../../scripts/medicine_photos/package_audit/worker_b/permission_requests/01_draft.md) | 보존 |
| [scripts/medicine_photos/package_audit/worker_b/permission_requests/02_draft.md](../../scripts/medicine_photos/package_audit/worker_b/permission_requests/02_draft.md) | 보존 |
| [scripts/medicine_photos/package_audit/worker_b/permission_requests/03_draft.md](../../scripts/medicine_photos/package_audit/worker_b/permission_requests/03_draft.md) | 보존 |
| [scripts/medicine_photos/package_audit/worker_b/permission_requests/04_draft.md](../../scripts/medicine_photos/package_audit/worker_b/permission_requests/04_draft.md) | 보존 |
| [scripts/medicine_photos/package_audit/worker_b/permission_requests/05_draft.md](../../scripts/medicine_photos/package_audit/worker_b/permission_requests/05_draft.md) | 보존 |
| [scripts/medicine_photos/package_audit/worker_b/permission_requests/06_draft.md](../../scripts/medicine_photos/package_audit/worker_b/permission_requests/06_draft.md) | 보존 |
| [scripts/medicine_photos/package_audit/worker_b/permission_requests/07_draft.md](../../scripts/medicine_photos/package_audit/worker_b/permission_requests/07_draft.md) | 보존 |
| [scripts/medicine_photos/package_audit/worker_b/permission_requests/08_draft.md](../../scripts/medicine_photos/package_audit/worker_b/permission_requests/08_draft.md) | 보존 |
| [scripts/medicine_photos/package_audit/worker_b/permission_requests/09_draft.md](../../scripts/medicine_photos/package_audit/worker_b/permission_requests/09_draft.md) | 보존 |
| [scripts/medicine_photos/package_audit/worker_b/permission_requests/10_draft.md](../../scripts/medicine_photos/package_audit/worker_b/permission_requests/10_draft.md) | 보존 |
| [scripts/medicine_photos/package_audit/worker_b/permission_requests/11_draft.md](../../scripts/medicine_photos/package_audit/worker_b/permission_requests/11_draft.md) | 보존 |
| [scripts/medicine_photos/package_audit/worker_b/permission_requests/12_draft.md](../../scripts/medicine_photos/package_audit/worker_b/permission_requests/12_draft.md) | 보존 |
| [source/기술스택/README.md](../../source/%E1%84%80%E1%85%B5%E1%84%89%E1%85%AE%E1%86%AF%E1%84%89%E1%85%B3%E1%84%90%E1%85%A2%E1%86%A8/README.md) | 최신화 |

## 검증 결과

- 최초 71개 중 26개 문서 최신화, 새 아카이브·검토 보고서 2개 생성. 최종 Markdown 73개.
- 로컬 상대 링크·내부 앵커 246개 검사: 깨진 경로/앵커 0개. 외부 사이트 링크의 현재 응답은 이번에 요청하지 않았다.
- 이동한 이전 재개 메모·완료 상세의 원문 보존 검사: 두 블록 모두 통과(상대 링크 역변환 후 대조).
- `git diff --check` 통과. 기존 Markdown의 공백 규칙을 유지했다.
- 문서 외 기존 tracked diff의 SHA-256 전후 일치. 이번 작업의 변경 경로는 Markdown에 한정했다.
- 원격 서비스·실기기·법령·앱 테스트 재실행은 하지 않았다. 위 과거 성공 건수는 기록의 출처 날짜대로만 인용한다.
