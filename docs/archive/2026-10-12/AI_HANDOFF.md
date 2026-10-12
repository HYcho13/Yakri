> 보관 시점: 2026-10-12 문서 정리 전 작업 사본. 당시 판단·실패·수치를 보존한 기록이며 현재 상태는 [문서 안내](../../README.md)를 따른다. 상대 링크만 새 위치에 맞게 조정했다.

# AI 협업·인계 보드

모든 AI와 팀원은 이 문서 한 곳에서 작업 점유, 결과, 질문을 공유합니다. 긴 개발 보고서를 복제하지 말고 변경된 핵심과 검증 근거만 남깁니다.

## 목차

- [공통 사용법](#공통-사용법) — 이 문서를 쓰는 규칙
- [재개 메모](#재개-메모-2026-10-05) — 새 세션 시작 시 먼저 읽을 요약
- [진행 중](#진행-중) · [최근 완료](#최근-완료) · [결정 대기](#결정-대기) — 상태별 보드
- [과거 인계 기록 (아카이브)](#과거-인계-기록-아카이브) — 담당별 과거 요청·결과 요약과 링크
- 관련 문서: [`PROJECT_PLAN.md`](../../PROJECT_PLAN.md) · [`ARCHITECTURE.md`](../../ARCHITECTURE.md) · [`LEGAL_COMPLIANCE.md`](../../LEGAL_COMPLIANCE.md) · [`TROUBLESHOOTING.md`](../../TROUBLESHOOTING.md) · [`RELEASE_CHECKLIST.md`](../../RELEASE_CHECKLIST.md) · [`TECHNICAL_FEATURES.md`](../../TECHNICAL_FEATURES.md)

## 재개 메모 (2026-10-05)

이 요약은 현재 소스와 10-02까지의 작업 기록을 대조한 결과다. 이번 문서 작업에서 원격 서비스·기기·법령을 새로 검증한 것은 아니다.

- **작업 위치:** `/Users/daoule/Desktop/YakRi`, 브랜치 `codex/feature/medicine-catalog`, 대조 시 HEAD `80d0019`. 앱·웹·백엔드에 기존 미커밋 작업이 많다. 시작 전 `AGENTS.md`와 `git status --short`를 확인하고 담당 범위를 등록한다.
- **현재 앱:** 약품명 검색·온디바이스 OCR·주변 약국 탐색·참여 약국 문의 구조를 유지한다. 홈의 세 번째 진입은 `주변 약국 빠르게 찾기`이며 약품 없이 공개 위치만 조회한다. iOS OCR은 Apple Vision, Android는 ML Kit 한국어 모델이다. 실제 처방전 촬영 품질·개인정보 제외·임시파일 삭제 QA는 남아 있다.
- **증상 검색:** 10-01 이후 잠정 중단. `main.dart`에서 Repository를 주입하지 않고 서버 진입점은 `paused.ts`다. debug/release·이전 `ENABLE_SYMPTOM_SEARCH` 플래그로 재개할 수 없다. DEC-006 및 [법 준수 기준](../../LEGAL_COMPLIANCE.md)을 따른다.
- **지도:** Kakao 네이티브 SDK 우선, 키 미설정·오류 시 OSM 대체. 10-01 기록상 iOS 번들 등록·Native 설정 완료, Android 패키지/키 해시 등록과 실제 Kakao 지도·핀 표시는 미확인. REST 장소 검색 실 API 확인과 지도 렌더링 QA를 구분한다.
- **약국:** 공개 디렉터리는 실제 앱 문의 참여와 별개다. 10-01 원격 기록상 활성 약국 멤버·승인 claim은 0이다. 실제 상담 계정 승인 전 면허·소속·전문 응답 권한과 운영 계약을 확인한다(DEC-008).
- **사진:** 공식 낱알 색인은 27,411품목의 09-26 스냅샷이며 미제공·확인 대기·로딩 실패를 구분한다. 포장 사진 공통 manifest는 현재 0품목. Worker A의 박스 2,212고유파일·포장/용기 크롭 3,608고유파일은 검토 자료이며 승인 품목 수가 아니다. 약학정보원 문의는 09-28 접수, 09-29 사용자 전달 회신상 별도 유료 계약 필요. 자료 제공·사용 허락·계약은 미확인. [대량 확보 검토](../../reports/MEDICINE_PACKAGE_PHOTO_BULK_REVIEW.md)를 따른다.
- **기기 설치:** GreenVision 최신 10-09 담당자 업무 홈 재구성 포함 release 설치sequence4060·실행PID31977·outcome success. Device Hub iPhone18Pro 동일 소스 debug 설치·실행PID87588·빈 문의함/라이트 UI 확인. 실제 문의 왕복은 [QA 보고서](../../reports/STAFF_WORKSPACE_UX_2026-10-09.md) 참조.
- **웹·약관:** 10-01 마지막 배포 기록은 Cloudflare Pages `https://22a31e47.yakri-demo.pages.dev`(운영 `https://yakri-demo.pages.dev/#/web`). 로그인·최신 필수 동의 확인 후 검색 표시. 웹 문서는 `#/legal/terms`·`#/legal/privacy`, 앱은 생성된 내부 문서를 사용한다. 원문은 `backend/supabase/functions/legal/documents.ts` 한 곳이다.
- **최신 로컬 검증(10-06):** 기존 자동 테스트400개(Flutter174/웹72/Deno18/Python133/모션3), format/analyze·typecheck/build·Deno check·iOS Simulator/Android debug 빌드 통과. 별도 임시 검사에서 웹 재동의와 문의 ViewModel dispose 후 갱신 오류2건 재현. [코드 검증 보고서](../../reports/CODE_VERIFICATION_2026-10-06.md) 참조. 원격 DB SQL·기기 OCR/지도·실제 약국 E2E·스토어 서명은 미검증.
- **다음 순서:** 기기 연결 후 최신 다크 아이콘·Kakao 지도 확인 → 양쪽 OS 실제 OCR/접근성 QA → 약국 자격·운영 정책 확정 후 계정 E2E → [출시 체크리스트](../../RELEASE_CHECKLIST.md). 포장 사진은 코드 동일성·사용 권리 확인 후에만 등록한다.

## 현재 이어서 진행할 지점 (2026-10-09)

- 교수님 피드백 관련 보완은 [누적 보완·답변 보고서](../../reports/PROFESSOR_FEEDBACK_ACTION_REPORT.md)의 PF-ID·완료 조건을 확인한 뒤 진행하고, 실제 변경·검증·남은 일을 같은 보고서에 기록한다. 녹음 기반 다음 회의 우선순위는 차별화 기능과 사용자–담당자의 빠른 문의 왕복이다.

- 같은 Flutter 앱의 회원가입·로그인에 일반 사용자/약국 담당자 선택을 추가했다. 인증 후 공식 사업자 확인 후 약국명·주소·면허 이름/번호·면허/소속 증빙·별도 수집 동의를 받는다. 서버 승인 상태로 문의함 진입을 제한하며 번호 입력만으로 승인하거나 실제 면허를 인증하지 않는다.
- 면허 이름·번호는 비노출 스키마/Vault 키로 암호화하고 파일은 비공개로 보관한다. 앱·웹의 운영자 승인/철회와 네이티브 운영 관리 UI는 구현했다. 실제 면허/소속 검토 및 최종 운영 정책은 운영자가 수행/확정한다.
- 앱 담당자 문의함과 웹 `#/pharmacy-workspace`가 같은 DB 문의에 품목별 상태로 응답한다. 사용자 화면은 활성 상태에서 5초마다 갱신하며 10분 응답 만료 시 재확인 필요로 표시한다. [아키텍처](../../ARCHITECTURE.md#같은-앱의-약국-담당자-계정과-응답-연결) 참조.
- 2026-10-09 사용자 요청으로 별도 QA 계정에 프로젝트 시연 담당자 권한을 연결했다. [계정 준비 기록](../../reports/QA_ACCOUNTS_2026-10-09.md)을 따른다. 앞선 합성 SQL 테스트의 임시 권한·문의·증빙은 rollback한 기록이며 이번 로그인용 QA 계정은 검사 종료 전까지 유지한다. Chrome에서 일반 계정에 담당자 확인 안내가 표시되고 문의함은 차단되는 것을 확인했다.
- 웹 `#/inbox`는 같은 사용자 계정의 문의 확인용, `#/pharmacy`는 기존 실제 약국 멤버용이다. 전체25,820곳 시연 참여와 실제 멤버/면허 승인은 구분한다.
- 검증: Flutter181·웹79·format/analyze/typecheck/build 통과. DB 권한·소유권·품목별 왕복·동의/암호화/마스킹·취소/만료/권한 철회 rollback 통과. iOS Simulator/Android debug 빌드 통과. iPhone18Pro Simulator 설치·실행(PID37518). GreenVision unavailable로 실기기 설치·실제 두 계정 왕복 QA 미완료.
- 배포 상세: [검증 보고서](../../reports/STAFF_ACCOUNT_BRIDGE_2026-10-06.md). 사용자 결정: 2026-10-07 두 기기로 실제 QA 예정. 준비·실행·결과 기록은 [두 기기 QA TODO](../../RELEASE_CHECKLIST.md#두-기기-문의응답-qa-todo-2026-10-07-예정)를 따른다. Codex는 담당자 이메일 확인 후 프로젝트 운영 권한 연결·최신 앱 설치를 지원한다. 실제 면허 검토 운영 절차는 별도 확정한다.
- 10-08 GreenVision 최신 사업자 확인 약국 가입 포함 릴리즈 설치(sequence3840)·실행(PID29584) 성공. 이전 언어 빌드의 잠금 실행 대기 해소. 앱1.0.0(1), Flutter217·analyze·iOS/Android 빌드 검증 통과. 사용자가 실기기 라이트/다크 아이콘 자동 전환을 확인했다. 실제 Kakao 핀치·자동 스크롤 외관 및 두 계정 왕복 QA는 대기다. 두 번째 기기 설치와 담당자 권한 지정도 아직 대기다.
- 커밋하지 않았으며 기존 미커밋 변경을 유지했다.

## 공통 사용법

1. 매 작업 시작 전에 이 문서의 재개 메모·진행 중·최근 완료를 읽고 현재 상태와 충돌 여부를 확인한 뒤 `진행 중`에 한 줄을 추가합니다.
2. 같은 경로를 다른 작업자가 수정 중이면 먼저 범위를 조정합니다.
3. 완료하면 `진행 중`에서 지우고 `최근 완료` 맨 위에 옮깁니다. 실제 수정 경로, 검증 결과, 공개 배포 여부·주소, 남은 확인 사항과 다음 담당자를 최신 상태로 기록합니다.
4. 결정이 필요한 내용은 `결정 대기`에 적고 임의로 제품 범위를 넓히지 않습니다.
5. 문제의 원인·해결·재발 방지에 대한 장기 기록은 [`TROUBLESHOOTING.md`](../../TROUBLESHOOTING.md)에 남기고 여기에는 링크와 요약만 적습니다.

### 이전 세션 요약 (2026-09-24 이전, 중복 제거)

- **소개 페이지 다크 에디토리얼 리팩터링과 Cloudflare Pages 배포는 완료**됐다. 배포 방식·주소·검증은 [`TECHNICAL_FEATURES.md`](../../TECHNICAL_FEATURES.md)의 `Cloudflare Pages를 선택한 이유와 실제 작업` 절과 아래 [최근 완료](#최근-완료) 표에 있다.
- 이전 디자인 소스와 배포 ZIP은 [`design/rollback/`](../../../design/rollback)의 날짜별 폴더에 있으며 복구 절차는 각 폴더 `README.md`를 따른다.

## 진행 중

- 2026-10-12 Codex: 문서 현재 상태 정규화·과거 기록 분리. 범위 AI_HANDOFF/ARCHITECTURE/TODO/RELEASE_CHECKLIST/TECHNICAL_FEATURES/교수님 보고서·docs/archive·문서 인덱스. LEGAL_COMPLIANCE.md는 Claude 전담으로 수정하지 않음.













아래는 후속 작업·자료·기기 확인 대기 목록이다. 수집기나 빌드가 현재 실행 중이라는 뜻은 아니다. 새 작업 시작 시 실제 점유 범위를 별도로 등록한다.


| 시작일     | 담당  | 작업                                                                                                                               | 수정 예정 경로                               | 상태             |
| ---------- | ----- | ---------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------- | ---------------- |
| 2026-10-12 | Codex | GreenVision 무선 최신 iOS 릴리즈 설치 | iOS build·docs/reports/IOS_RELEASE_2026-10-12.md | 완료. Flutter261/analyze/format·iOS33.3초/76.3MB·서명 통과. 무선 설치sequence4224, 사용자 개발자 신뢰 후 PID44611 실행. 개발 프로파일10/16 만료. 재설치/네이티브 QA 범위는 IOS_RELEASE_2026-10-12.md 참조 |
| 2026-10-11 | Codex | UI-QA-01~03·사진 로딩 보완 | web Repository/UI/test·contracts·docs | 완료. 웹166/166·타입/빌드/포맷 통과. be64e07e/main/SW44 배포. 실제 두 브라우저 저장응답 복원·패널 취소/문의함 재조회·유효시각·낱알 사진 확인. 두 QA 로그아웃. 상세 LIVE_UI_QA_FIXES_2026-10-11.md |
| 2026-10-11 | Codex | 실제 브라우저 역할별 문의 UI 검사 | docs/reports/LIVE_UI_QA_2026-10-11.md·피드백 TODO | 검사 완료. Chrome 일반 QA→Safari 담당자→사용자 응답·재로그인 확인. 응답 복원/웹 취소 부재/문의함 유효시각 보완 필요. 두 QA 로그아웃, 실제 iPhone unavailable. 상세 LIVE_UI_QA_2026-10-11.md |
| 2026-10-10 | Codex | QA 동의·모의 약국 신청 준비·DB 문의 테스트 fixture 보완 | QA 전용 신청/첨부·DB test fixture·보고서 | 완료. 사용자 지정 QA 신청1건만 Chrome 관리자 승인·필수 동의2건 등록. 실제 API 왕복24/24·동의 후 API 연동 DOM2/2·pgTAP105/105 통과. 실제 약사 권한0, 다른 신청 pending 유지. 두 기기 UI/시간 측정 남음 |
| 2026-10-09 | Codex | 관리자 가입 검토 웹·앱 UI 재구성 | 관리자 CSS/검토 컴포넌트·Flutter 검토 위젯·docs | UI 구현·웹 배포·Flutter260/웹126 검증 완료. 가입 정보 보완까지 통합. GreenVision 무선 설치는 터널 시간 초과로 대기. [결과](../../reports/PHARMACY_APPLICANT_IDENTITY_2026-10-10.md) |
| 2026-10-06 | 다울(QA)·Codex(준비 지원) | 담당자 계정 지정과 두 실기기 문의·응답 QA | `demo_pharmacy_operators`, 앱·웹 로그인, `docs/RELEASE_CHECKLIST.md` | 사용자 요청으로 2026-10-07 QA 예정. 담당자 이메일·두 기기 최신 설치 준비 필요. [QA TODO](../../RELEASE_CHECKLIST.md#두-기기-문의응답-qa-todo-2026-10-07-예정) 참조. 실제 면허 승인과 운영 권한은 별개 |
| 2026-10-02 | Codex | 점선 없는 다크 앱 아이콘 실기기 외관 QA 대기 | `apps/patient_app/tool/export_app_icon.dart`, 아이콘 에셋·설정, `docs/` | 라이트와 같은 production capsule painter의 다크1024px 생성·iOS/Android 야간 에셋 반영 완료. Simulator 업데이트 설치 완료. GreenVision release61.6MB 빌드 성공, 설치2회 오류4016 및 unavailable로 미설치. 10-07 최신 릴리즈 설치(sequence3720)·실행 성공으로 설치 대기 해소. 10-07 사용자 실기기 라이트/다크 아이콘 자동 전환 확인 완료. |
| 2026-10-01 | Codex | 조혜연 iPhone 최신 팀 검증용 앱 설치 | `apps/patient_app/build/`, `docs/AI_HANDOFF.md` | Xcode Apple 계정 로그인 확인 후 대상 기기 자동 등록·서명 갱신 빌드 성공. DerivedData Release-iphoneos/Runner.app 설치 완료(databaseSequenceNumber 1872). 첫 실행은 개발자 앱 미신뢰 보안 오류로 거절됨. 사용자 기기 설정→일반→VPN 및 기기 관리→개발자 앱 신뢰 후 실행 재확인 대기. 다른 진행 중 법률 검토·증상 검색 코드는 수정하지 않음. |
| 2026-09-30 | Codex | Kakao 네이티브 지도 기기 실표시 QA | `apps/patient_app/`, `docs/AI_HANDOFF.md` | 10/01 기존 Native 키를 Git 제외 `.env.auth.json`에 저장(값 비기록), Kakao Developers Yakri 앱의 iOS bundle `kr.ac.daelim.yakri.yakriPatient` 등록·저장·재조회 확인. Native 설정 포함 Simulator debug 빌드·설치·실행 PID 74737, 홈 확인. Device Hub 자동화 시간 초과로 사용자에게 지도 화면 이동 요청. Release 62.1MB 빌드 성공. 당시 GreenVision 설치 오류4000/3002는 과거 기록이며 10-02 후속 release 설치·실행은 성공했다. 실제 지도 화면 QA는 여전히 미확인이다. Android 패키지/키해시는 미등록. 지도 로드·핀·공급자 실표시 전에는 완료로 간주하지 않음. |
| 2026-09-30 | Codex | 주변 약국 0곳에서 시연 가능한 정직한 문의 흐름 설계 | `apps/patient_app/lib/ui/features/search/`, `apps/patient_app/test/ui/features/search/`, `docs/PROJECT_PLAN.md`, `docs/AI_HANDOFF.md` | 09-30 당시 사용자 결정: 별도 시연모드 없이 팀이 운영하는 명시적 테스트 약국 계정을 연결한다. 10-06 전체 등록 약국을 시연 대상으로 사용하는 후속 결정으로 대체됨. 실제 미참여 약국의 앱 응답은 위조하지 않는다. 테스트 계정 가입·연결 전이라 현재 0곳 표시는 정상이며 연결 후 E2E 확인 예정. |
| 2026-09-30 | Codex | `시흥대야역` 주소 검색 실패 원인 확인·시뮬레이터 재검증 | `apps/patient_app/test/ui/features/search/views/inquiry_setup_screen_test.dart`, `docs/AI_HANDOFF.md` | 원격 `place-search`는 `시흥대야역 서해선`을 첫 후보로 HTTP 200 반환. 기존 오류 문구는 과거 기기 지오코딩 경로와 일치. iPhone 18 Pro 시뮬레이터에 Supabase 설정 포함 새 Flutter 빌드 설치·실행 및 초기화 확인. 역 후보 선택 위젯 테스트 추가, 전체 170개·analyze 통과. Device Hub 화면 자동화가 시간 초과되어 다울의 화면 재검색 확인 대기. |
| 2026-09-27 | Codex | 전체 약품 상품 포장 사진 95% 확보 | `scripts/medicine_photos/package_audit/`, `docs/reports/` | 사용자 피드백으로 개별 크롤링 중단. 대량 제공처 검토·DB 22,045코드 대조 완료. 식별 합집합20,198품목·미연결5,912행. 약학정보원 09-28 문의 접수·09-29 사용자 전달 회신 반영(별도 유료 계약 필요). 코드별 보유 목록·사용 범위·가격 미확인, 자료 제공·계약·공개 등록0건 |
| 2026-09-28 | Codex A | 홀수 제조사 공식 포장 사진 연속 수집·검토: 서로 다른 약품 약 18,000개 연결 목표 | `scripts/medicine_photos/package_audit/worker_a/` | 정상 이미지 7,208참조 전수 시각 분류. 박스가 보이는 고유 원본 2,212파일, 병·튜브 등 포함 크롭 3,608고유파일(품목 승인 수 아님). 수집 후보 파일 5,030개에는 병·혼합·보류 후보가 포함된다. 서비스 연결 크롭 후보 1,921 MFDS/1,987코드. 한국휴텍스314·이연 추가127참조 검토; 낱알·화학구조 그림·품목 불명 제외/보류. 동일성·권리 승인 0, 앱·웹 공개 0으로 18,000품목/95% 목표 미달성. 졸업 프로젝트용 약학정보원 콘텐츠 제휴 문의를 09-28 접수, 사이트 관리자 전달 알림 확인. 09-29 사용자 전달 회신상 별도 유료 계약 필요. 자료 제공·사용 허락·계약은 미확인. 테스트44 통과. 다음: 대량 사진 제공처의 코드별 보유 목록과 이용조건 확보, 제품명·함량·수량 대조. Worker B·공통 manifest 미수정; summary.json·BATCH_REPORT.md·review_crop_manifest.json 근거 |
| 2026-09-22 | Codex | 실기기 OCR·접근성, 실제 약국 계정 E2E, 법적 정보·스토어 서명 준비 | `docs/RELEASE_CHECKLIST.md` | 팀 실기기 개발자 서명·설치 이력 있음. 공개 운영자 고지·스토어 배포 서명·실제 OCR/접근성/약국 계정 E2E 미완료 |
| 2026-09-18 | Codex | `Medicine.pen`과 현재 Flutter 화면을 대조해 환자 앱 화면 IA·상태·이동 흐름을 설계. Claude 전담인 UI 구현·모션 코드는 수정하지 않음 | `docs/PROJECT_PLAN.md`, `docs/AI_HANDOFF.md` | `PROJECT_PLAN.md` 8절에 설계 기록 완료. 원본 `.pen` 파일은 현재 작업 폴더에서 찾지 못해 직접 재대조는 보류 |

## 최근 완료

- **2026-10-10 실제 QA 계정 점검:** HTTP26항목 중25 기대 동작 정상·1 실제 문의 준비 미충족(필수 동의0·승인 프로젝트 약국 연결0). 실제 계정 API 연동 격리 DOM2개·원격 합성 SQL4종(왕복/반려·재제출/약사 검토/담당자 수신 권한) 통과·rollback. 검사 후 QA 문의/동의/승인 연결 및 합성 사용자 잔존0. 실제 신청·동의·승인 변경 없음, 모든 검사 로그인 세션 로그아웃 요청 성공. 실제 Chrome/Safari/실기기 전체 왕복과 효과 측정은 아직 대기. 로컬Docker 미실행으로 기존pgTAP 재검사 불가. [결과](../../reports/LIVE_ACCOUNT_QA_2026-10-10.md), 교수님 보고서/TODO 갱신. 제품 코드/스키마/배포 변경 없음.


- **2026-10-10 소개 텍스트 등장 +300ms:** intro.css의 제목/메타 opacity·transform·clip-path850→1150ms, 문단/목록 항목 opacity·transform700→1000ms. 위치/순서/제목100ms 지연·reduced-motion 유지. web.scrollRevealMotion 토큰 기록. 웹155·TypeScript·build·diff 통과. 배포 https://57080059.yakri-demo.pages.dev · 운영 SW v43 확인. 체감 속도·모바일/Safari 외관은 사용자 확인. 커밋 안 함.


- **2026-10-10 심볼 헤더·THE PROBLEM 정렬:** 사용자 결정으로 헤더 약리/YakRi 워드마크 제거·심볼40px/모바일34px·최소44px 클릭 영역·작은 화면의 span 숨김 규칙 수정. 계정별 홈 링크/접근성 이름 유지. 문제 섹션 원인은9/25 deb2be6부터 있던 아래 정렬+최대220px 상단 여백으로 확인. grid 시작선·상단48~96px·제목48~96px·최소높이640px·tablet 간격 보완. 웹155·TypeScript·build·Prettier/diff 통과. 배포 https://7590601e.yakri-demo.pages.dev · SW v42. Chrome 외관 확인은 사용자 동시조작으로 중단, 최신 실화면/모바일/Safari QA 추가 확인. 구조/근거는 ARCHITECTURE/TROUBLESHOOTING. 승인/계정/문의 API 변경 없음. 커밋 안 함.


- **2026-10-10 미커밋 변경 영역별 커밋(Claude):** 9/27 이후 미커밋 변경을 K1~K9 영역별 커밋으로 정리(빌드·의존성/DB 3개/서버 함수/웹/앱/스크립트·디자인/문서). 각 커밋을 깨끗한 worktree에서 검증했으며 결과는 [커밋 계획·검증 기록](../../reports/COMMIT_PLAN_2026-10-10.md) 참조. 기존 결함: `inquiry_delivery_test.sql`이 검증 약품 필수 마이그레이션(`20261007115710`) 이후 실패. 포장 사진 원본·다운로드 자료·시안 영상은 `.gitignore`로 제외. 문서 2곳의 관리자 개인 이메일은 비공개 표기로 대체. 원격 DB 미변경, push는 사용자 승인 대기.
- **2026-10-10 웹 브랜드 표시 언어:** 내 정보→설정에 브랜드 표시 언어 한국어/English 선택. 기본 약리·영어 YakRi, 헤더 이름/로고 alt/홈 링크 접근성/하단 이름/제목의 브랜드 연동. localStorage 저장·복원·탭 동기화·저장 실패 fallback. 웹155·TypeScript·build·Prettier/diff 통과. 배포 https://fa058bbb.yakri-demo.pages.dev · SW v40. 운영 도메인은 배포 직후 이전 SW 응답을 반환했으나 캐시 우회 재확인에서 v40 일치 확인. 본문 전체 번역과 앱/웹 계정 언어 동기화는 이번 범위 밖. 기존 테마·계정별 홈·권한·데이터 로직 유지. 실제 모바일/Safari 외관 후속, 커밋 안 함.


- **2026-10-10 로고 계정별 홈/사용자 주변 약국:** RoleHomeLink에서 기존 서버 역할 확인으로 비로그인 소개·사용자 #/nearby·승인 담당자 #/pharmacy-workspace·관리자 #/admin 이동. 클릭 시 재조회·계정 변경 후 이전 결과 폐기·역할 오류 재시도. PatientWebPage nearbyOnly로 약품 선택 없이 지역/GPS 버튼 기반 조회 UI 재사용, 기존 동의/로그인·검색 유지. 웹149·TypeScript·build·Prettier/diff 통과(역할별/클릭 시 역할 변경/로그아웃 경합/오류 재시도·약품 없이 지역 검색·비로그인 차단). 배포 https://b25077ab.yakri-demo.pages.dev · 운영 SW v39 확인. 신규 권한·서버 API·동의 기록 변경 없음. 실제 두 계정 문의 왕복 QA는 별도이며 커밋 안 함.


- **2026-10-10 내 정보 아이콘·그룹형/오른쪽 배치:** 사용자 선택으로 계정 식별 영역·내 활동/약국 업무/웹 환경 그룹·아이콘·분리한 로그아웃, 테마 선택 아이콘 적용. 내 문의 다음 내 정보를 헤더 마지막으로 이동. 설정 내부 화이트/다크/기기 설정 유지. 웹140·TypeScript·build·Prettier/diff 통과. Chrome 로컬 방문자 메뉴의 그룹·설정 구조 확인. 배포 https://3db4fbb8.yakri-demo.pages.dev · 운영 SW v38 확인. 실제 역할별 링크는 기존 서버 역할 조회를 사용하며 승인/로그아웃 API 변경 없음. 모바일/Safari 외관 후속. 커밋 안 함.


- **2026-10-10 웹 테마 설정 메뉴로 이동:** 헤더 select 제거, 내 정보→설정→웹 화면 설정에 화이트/다크/기기 설정 버튼 배치. 비로그인도 내 정보에서 로그인/담당자 링크와 설정 접근 가능. 저장/복원 로직 유지·선택 상태/제목 초점/내 정보 복귀/Escape 닫기 추가. 웹140·TypeScript·build·Prettier/diff 통과. Chrome 로컬에서 방문자 내 정보→설정→3가지 테마 버튼 노출 확인. SW v36. 기존 계정/역할/로그아웃·데이터 접근 로직 보존. 모바일/Safari 외관 QA 후속, 커밋 안 함.


- **2026-10-10 웹 화이트 기본·테마 선택·브랜드 자간:** root data-theme 기반 화이트/다크/기기 설정, 선택 저장·복원·탭 동기화·저장 불가 fallback, 로고/파비콘/브라우저 색 동기화. 음수 브랜드 자간을 공통 .015em 토큰으로 변경. 웹139·TypeScript·build·Prettier/diff 통과. Chrome 로컬 화이트 화면 및 브랜드 외관 확인, 다크/기기 추종/복원은 자동 테스트 확인. 배포 https://110d71fc.yakri-demo.pages.dev (운영 yakri-demo.pages.dev, SW v35). 모바일/Safari 실제 외관 및 로그인한 관리자 카드 외관은 추가 QA. 계정·가입·승인·문의 데이터와 권한 로직은 유지. 기존 JS chunk 500KB 경고 유지. 로컬 미리보기 127.0.0.1:4173 실행. 구조·원인은 ARCHITECTURE/TROUBLESHOOTING에 기록, 커밋 안 함.


- **2026-10-10 전체 페이지·Codex 1 감사 보완:** JSON 보고서 AUD-01~05 수정·재현 회귀 보존, 생성 파일 format 0 changes. portalState 충돌 분리·문의/로딩/신청 비율 정리, 로그인 헤더 계정/로그아웃, 연락처/사업자 하이픈·파일 버튼, 반려 사유/기존 자료 수정·동일ID 재제출/검토 버전 검사. 웹133/build·Flutter261/format/analyze·원격 합성 재제출 SQL rollback 통과. 웹bfde2cb9/main/SW34·Device Hub 설치/실행37967. 실제 신청 결정/GreenVision 최신 무선 설치/두 기기 QA 미실행. 이력 버전3건 차이는 내용 차이 미확인으로 별도 대조 필요. [수정·검증 보고서](../../reports/PROJECT_AUDIT_FIXES_2026-10-10.md).

- **2026-10-10 승인 버튼 비활성 이유 안내:** 다울약국 proof_complete=false·pending 서버 재확인. 관리자 CTA 옆에 필수 자료 미제출/상세 미열람/검토 체크 미완료별 이유와 신청자 약국포털 보완 링크 추가. 웹126/build 통과·cdf12558/main/SW33 배포. 승인 차단 조건 유지, 실제 신청/승인 데이터 미변경.

- **2026-10-10 신청자/자격 정보 보완(10-09 시작):** 프로젝트 웹 신청의 이름·연락처·사업자/면허번호·2증빙 필수, 생년월일 선택·별도 동의. 앱/웹 정식 약사 등록 연락처·선택 생년월일 추가. private 암호화/관리자 상세·열람 이력·자료 미비 승인 차단·이전 미검증 제출 차단. Flutter260/analyze·웹126/build·원격 합성 개인정보/권한/증빙/문의 SQL rollback 통과. 웹88737dd8/main/SW32·legal 배포, iOS/Android 빌드 통과. 실제 신청 승인/실자료 제출 없음. GreenVision 최종 앱 무선 설치는 터널 시간 초과로 미완료(사용자 무선 선호 유지). [전체 기록](../../reports/PHARMACY_APPLICANT_IDENTITY_2026-10-10.md).

- **2026-10-09 웹 신청 관리자 목록·권한 대기 수정:** 앱 관리자 약국 가입 검토에 웹 claim 조회/수동 승인 추가, 홈 pending 집계 포함. 웹 인증 클라이언트 공유·15초 대기 상한/재시도·동일 계정 이벤트 중복 초기화 방지·문의함 링크/안내. Flutter257/analyze·웹124/build·합성 대기 집계 SQL rollback 통과. 웹2f51c234/main/SW30, GreenVision 설치4076·실행PID33052 success. Chrome 다울약국 pending 카드·체크0·승인 disabled 실제 확인, Device Hub 설치/실행10733. 실제 신청 승인/두 계정 왕복 미실행. [변경·검증](../../reports/ADMIN_WEB_CLAIM_VISIBILITY_2026-10-09.md).

- **2026-10-09 GreenVision 재서명·재설치·실행:** iOS release31.2초/75.9MB, codesign 및 프로비저닝 권한 일치 확인, 설치sequence4068 success. 사용자가 개발자 앱 신뢰·잠금 해제 후 실행 outcome success, PID33007. 프로비저닝 유효기간10/16 18:24 KST. 모의 약국 관리자 승인 상태는 변경하지 않음. 실제 화면/문의 왕복 QA는 별도.

- **2026-10-09 임의 모의 약국 관리자 승인·문의 연결:** 웹/앱 공식 약품→연결된 프로젝트 약국→담당자 수신/품목 응답 연동 구현. 모의 약국도 관리자 검토 체크·명시적 승인 후 활성화. 기존 다울약국 선연결은 사용자 정정 즉시 해제했고 최종 pending·활성 연결0·문의0. Flutter255/analyze·웹119/build·승인 전 차단/승인 후 왕복/철회/접수 중지 SQL rollback 통과. 웹 a7c964d8/main 배포, iOS/Android/Simulator 빌드 통과. GreenVision 새 설치4016 실패·실제 두 기기 왕복 미검증. [전체 기록](../../reports/PROJECT_PHARMACY_DEMO_2026-10-09.md). 관리자 대신 승인하지 않음·커밋 없음.

- **2026-10-09 QA 두 역할 계정 준비:** 사용자 요청으로 일반 사용자 `qa-user-1009-58ea@example.com`, 약사 역할 프로젝트 시연 담당자 `qa-pharmacist-1009-58ea@example.com` 생성. 후자만 demo_pharmacy_operators 연결. 비밀번호 로그인·context/업무 RPC에서 일반 false/403, 시연 true/200, 관리자 false 확인. 실제 약사 소속 권한/증빙/약관 동의 생성 없음. 자격정보는 프로젝트 밖 `.yakri` 폴더 파일600에 보관(비밀번호/키 로그 없음). 테스트 세션 로그아웃 완료. 실제 앱/브라우저 동일 문의 왕복은 다음 단계. [계정 준비 기록](../../reports/QA_ACCOUNTS_2026-10-09.md), [TODO](../../TODO_PROFESSOR_FEEDBACK.md). 검사 후 시연 권한 철회 필요.


- **2026-10-09 피드백 단계별 TODO·1단계 완료:** [TODO_PROFESSOR_FEEDBACK.md](../../TODO_PROFESSOR_FEEDBACK.md)에 8단계·완료 기준·실험 설계/빈 기록표 작성. PROJECT_PLAN에 정상·다품목·무응답/만료와 핵심2기능(품목별 방문 전 확인/지연 복구)·지도/전화 비교 가설 반영. 교수님 보고서 PF-01 계획→진행 중·실제 효과 미측정 유지. 2단계 설계는 준비, 다음은 실제 역할/계정 준비 후 문의 왕복 검사→동일 조건 비교 측정. 이번 문서 작업에서 새 앱/웹/서버 검사·실측·실제 약국 연락·권한 부여 없음. 문서 검사만 수행.


- **2026-10-09 회원가입 브랜드 전환 완료(10-08 시작):** `auth_screen.dart`·공통 `YakriBrandLockup`에서 실제 본문 로고 위치에 따라 기존 상단 중앙에 240ms 슬라이드/페이드, 역스크롤 숨김·임계점 깜빡임 방지·동작 줄이기 반영. 본문/상단 로고·가입/로그인 이름 문구는 `AppLocalizations.appName` 사용(한국어 약리/영어 YakRi). Flutter231·analyze/format·iOS release/Android debug 빌드 통과. GreenVision 설치sequence3856 성공. 실제 기기에서의 스크롤 애니메이션 외관 QA는 사용자 확인 대기. 가입/인증/담당자 권한 로직 유지. 회귀 근거 `test/ui/features/auth/views/auth_brand_scroll_test.dart` 5개(한영·중앙 정렬·전환 중간 프레임·역스크롤·320px/2배 글자/양 테마·동작 줄이기). 원인·구조는 TROUBLESHOOTING/ARCHITECTURE에 기록. 커밋 안 함.


- **2026-10-08 PF-02·03·04 보완 완료:** 담당자 문의 조회·수신·응답은 로그인한 서버 승인 계정만 제공. 일반 사용자의 기존 수신 확인 버튼/API 실행 권한 제거. 계정 변경·로그아웃·권한 철회 시 문의/작성 내용 제거 및 이전 조회 폐기. 대기 우선 필터·품목별 상태 버튼, 사용자 공개 전화 확인·다른 약국 선택·만료 안내 추가. Flutter226·웹111·analyze/typecheck/build 통과. 원격 합성 SQL 권한 테스트 rollback 통과. 웹 `https://6bea18dd.yakri-demo.pages.dev` 배포·운영 HTTP200/sw v25 확인. iOS release/Android debug 빌드·GreenVision 설치(sequence3848)·실행 성공. 실제 두 계정 왕복/전화 앱 외관/응답 시간·효익 QA는 대기. [누적 교수님 보고서](../../reports/PROFESSOR_FEEDBACK_ACTION_REPORT.md#63-2026-10-08--pf-02pf-03pf-04-담당자-전용-접근과-빠른-응답대기-복구), [검증 결과](../../reports/PF_STAFF_ACCESS_VERIFICATION_2026-10-08.json). NTS·면허 검토 작업의 기존 변경과 진행 항목은 유지했다.


| 완료일 | 작업 | 검증·적용 범위 | 남은 확인 |
| --- | --- | --- | --- |
| 2026-10-09 | 웹 계정 연결신청/약품 문의 혼동 진단·안내 | 기존 pharmacy_claim_requests에 신청 pending 저장 확인, 약품 문의0으로 담당자 빈 화면 정상. 웹 제목/설명에서 계정 연결신청과 약품 문의를 구분. 웹116·build·diff 통과 및 배포. [기록](../../TROUBLESHOOTING.md#약국-계정-연결신청을-약품-문의-전송으로-오해함-2026-10-09) | 다울: 앱에서 실제 약품/약국 선택→문의 보내기→문의ID로 두 계정 QA. 웹 실제 전송·legacy claim/새 면허 심사 통합 후속. 데이터/권한·커밋 변경 없음 |
| 2026-10-09 | 약국 담당자 업무 홈·문의 카드 가독성 | 역할/약국 배너·응답 현황·선택/필터·카드/빈 상태, 상단 업무 메뉴. 기존 전송/권한/만료/5초 갱신 유지. Flutter253·analyze/format·iOS32.1초/75.9MB·서명·Android8.9초 통과. GreenVision4060/PID31977·Simulator18.5초/PID87588 설치/실행 및 Device Hub 실제 빈 화면/라이트 외관 확인. [보고서](../../reports/STAFF_WORKSPACE_UX_2026-10-09.md) | 다울: 실제 두 계정 수신·응답·다크/긴 품목·취소/만료/업무 메뉴 QA. 서버/API/계정 변경·커밋 안 함 |
| 2026-10-09 | Device Hub iPhone18Pro 최신 운영자 관리 빌드 | Simulator debug22.2초·Supabase 설정 포함. 기존 앱 유지 업데이트·설치·실행PID83347·설치 아티팩트 해시 일치 확인. 약사 가입 검토/운영 대시보드/문의·약국·CS 관리 포함 | 시뮬레이터와 실기기 로그인 세션은 별도. 실제 계정 역할·왕복 QA는 다울 담당 |
| 2026-10-09 | 운영자 대시보드·문의/약국/고객 CS 관리 | 역할 배너·실제 현황·네이티브5업무. 문의 조회/사유 취소·약국 접수/응답 제한/재개·암호화 CS 접수/답변 이력·운영 감사. DB 강제/권한/본인 격리/충돌 SQL rollback·Flutter251·analyze/format·Deno법적2·iOS22초/75.9MB·서명·Android10.6초 통과. GreenVision 설치4052·실행PID31832 성공. [보고서](../../reports/ADMIN_OPERATIONS_2026-10-09.md) | 다울: 실제 테스트 약국 중지→환자/담당자 차단/재개·고객 접수→관리자 답변/이력·두 계정 QA. 실제 약국 임의 중지·커밋 안 함 |
| 2026-10-09 | 앱 내부 관리자 신청 검토 UI | 웹 이동 대신 네이티브 목록/필터/상세/사진·PDF 확대/승인·보완·철회. 기존 팔레트·라우트·같은 서버 RPC, ViewModel·비공개 메모리 열람55초/앱 이탈 숨김. Flutter247·analyze/format·실제 PDF 메모리 렌더·원격 권한SQLrollback·iOS26.6초/75.7MB·서명·Android60초 통과. 사용자 재연결 후 GreenVision 설치4036·실행PID30895 성공. [보고서](../../reports/PHARMACIST_MANUAL_REVIEW_2026-10-09.md#앱-내부-관리자-검토-ui-2026-10-09-pf-04) | 다울: 실제 증빙 사진/PDF 외관·55초 숨김·승인→약사/환자 두 기기 왕복 QA. 실제 면허 진위는 운영자 판단. 서버 권한 변경·커밋 안 함 |
| 2026-10-09 | 관리자 기본 홈 우선·설정에서 일반 모드 전환 | 앱 직접 일반 전환을 설정으로 이동, 웹 일반/담당자 로그인도 서버 역할별 기본 홈으로 이동. 계정별 브라우저 세션의 명시적 일반 모드만 예외·재로그인 시 초기화. Flutter237·웹116·analyze/TypeScript/format·iOS20.3초/62.5MB·서명·Android7.3초 통과. 웹2fc68359 배포, GreenVision3952·실행PID30549 성공. [기록](../../reports/PHARMACIST_MANUAL_REVIEW_2026-10-09.md#관리자-로그인-기본-홈과-설정-전환-2026-10-09) | 실제 관리자 로그인→설정 일반 전환→재로그인 관리자 기본 복원은 다울 QA. 서버 권한 변경·커밋 안 함 |
| 2026-10-09 | 로그인 유지 중 운영자/약국 업무 재진입 | 내 계정 역할별 진입 버튼·서버 권한 재확인·철회 차단. Flutter236·analyze·iOS23.9초/62.5MB·서명·Android7.2초 통과. GreenVision 무선 설치3896·실행PID30450 성공. [검증](../../reports/PHARMACIST_MANUAL_REVIEW_2026-10-09.md#로그인-유지-중-업무-화면-재진입-보완-2026-10-09) | 다울: 실제 일반 화면 전환→내 계정→운영자/약국 업무 확인. 앱·웹 세션은 별도. 권한 변경·커밋 안 함 |
| 2026-10-09 | PF-04 약사 수동 검토·웹 관리자·앱 역할 홈/내 계정 | 이름·면허/소속 비공개 증빙·공식 사업자 티켓·서버 관리자/세션·약국별 승인/반려/철회·감사이력. 첫 관리자 재가입 계정 연결. 웹111·Flutter234·analyze·Deno6·원격 합성 SQL rollback·iOS release20초/62.5MB·서명·Android7.6초 통과. 웹67595102·서버배포. GreenVision 무선 설치3872·실행30425 성공. [보고서](../../reports/PHARMACIST_MANUAL_REVIEW_2026-10-09.md) | 실제 증빙·공식 진위/본인/소속 검토·두 계정/두 기기 QA는 다울 담당. 일반 행정 담당자 초대·자동 면허API 후속. 커밋 안 함 |
| 2026-10-08 | 약국 가입 전 국세청 사업자 확인·서버 증빙 게이트 | 국세청키 서버secret, 실제HTTP200/invalid02·배포Edge422/business_mismatch. 조회 전 staff signup 잠금·정보수정/만료 무효화·서버 이메일/약국/번호 일치·1회티켓·암호화/마스킹/삭제. Flutter217·Deno10·analyze/format·remote rollback/기존 staff SQL·iOS release20.5초/62.4MB·서명 통과. [기록](../../TROUBLESHOOTING.md#약국-담당자-가입이-번호-입력만으로-진행됨-2026-10-08) | GreenVision 재연결 후 설치sequence3840·실행PID29584 성공. 실제 정상 약국 정보 QA·면허/소속 검토/관리UI·웹조회UI 후속. 번호만으로 권한 자동 승인 없음. 커밋 안 함 |
| 2026-10-08 | 교수님 녹음 피드백 정정·누적 보완 및 답변 보고서 | [보고서](../../reports/PROFESSOR_FEEDBACK_ACTION_REPORT.md)에 정정 회의록·PF-01~09 현황·계획·완료 조건·답변 9개·검증 기준·누적 기록 양식 작성. AGENTS·기존 교수님 메모·인계에 향후 갱신 규칙 연결. 원본 음성 해시·문서 링크·Prettier·diff 검사 확인 | 기능 보완·실제 문의 왕복·사용자 효익 검증은 관련 PF 상태에 따라 진행. 별도 진행 중인 국세청 작업은 변경하지 않음. 다음 작업 시 같은 보고서 6절에 결과 누적 |
| 2026-10-08 | 웹 인증 복구·테마 로고·담당자 가입·인증 완료 UX | Auth Site URL/정확한 일반·담당자callback수정·모바일URI보존. 웹 103개·TypeScript·Vite build·신규 파일 Prettier·diff 검사 통과. 운영 배포 `fb6361d5.yakri-demo.pages.dev`. 원격무효토큰복귀·등록RPC/RLS읽기대조, Chrome만료/가입화면진입확인. [기록](../../TROUBLESHOOTING.md#웹-가입-인증의-localhost-복귀와-완료-화면-누락-2026-10-08) | 새실제메일클릭성공·증빙접수·실제승인과두계정왕복은사용자QA. 가입은pending이며권한자동부여없음. 일반화면점검은인증제보로우선순위변경. 커밋안함 |
| 2026-10-08 | 인증 화면 테마별 브랜드 아이콘 | 고정 구형 이미지 대신 승인 light/dark 에셋·DPR 디코딩. Flutter214·analyze/format·iOS release21.8초/62.3MB·서명·Android debug8.3초 통과. GreenVision 설치sequence3832·실행PID27558. [기록](../../TROUBLESHOOTING.md#라이트-로그인-화면에서도-구형-다크-브랜드-이미지-표시-2026-10-08) | 실제 라이트/다크 로그인·가입 외관 사용자 확인. 원본 이미지 수정·커밋 안 함 |
| 2026-10-08 | 로그인/가입 전환 모션·공유 입력 보존 | AuthScreen 제목 fade/slide·추가 필드/헤더 공간 보간·공유 폼 Element 유지. Flutter213·format/analyze·iOS release21.2초/62.1MB·서명·Android debug7.7초 통과. GreenVision 설치sequence3824·실행PID27493. [기록](../../TROUBLESHOOTING.md#로그인회원가입-모드-전환이-즉시-바뀜-2026-10-08) | 실제 모션·키보드/반복 전환 사용자 QA. 인증/API/계정 데이터 미변경. 커밋 안 함 |
| 2026-10-08 | 설정 앱 언어·기기 추종·스플래시 약리/YakRi | Repository/Controller/Scope/ARB·루트locale·언어 설정·홈/설정 기본 문구. Flutter210·format/analyze·iOS release22.8초/62.1MB·서명·Android debug21.8초 빌드 통과. GreenVision 설치sequence3816, 실행은 기기 잠금10002/Locked로 대기. [기록](../../TROUBLESHOOTING.md#앱-내부-언어-선택과-스플래시-언어-복원-2026-10-08) | 실기기 언어 전환·재실행 QA. 기본 화면 영어 적용이며 검색/문의/인증 등 추가 번역은 [범위](../../PROJECT_PLAN.md#앱-언어-선택-2026-10-08) 참조. 전체 번역 완료 아님, 커밋 안 함 |
| 2026-10-07 | 약품 검색 키보드 위 문의 버튼 상승 수정 | 키보드 표시 중 하단 액션 숨김·닫힘 후 복귀. `medicine_search_screen.dart` 및 위젯 테스트 변경. 관련7개·전체Flutter203·analyze·format 통과, iOS release23.1초/61.7MB·서명 검증. GreenVision 설치sequence3776·실행PID25420. [원인·검사](../../TROUBLESHOOTING.md#약품-검색-중-문의-버튼이-키보드-위로-올라옴-2026-10-07) | 다음 담당: 다울 실기기 키보드 전환 외관 QA. 자동 검사와 설치·실행 성공을 구분. 커밋 안 함 |
| 2026-10-07 | 긴 약품명 줄바꿈·선택 카드 가독성 | 주 제품명/등록명 세부정보 분리·선택 후 카드·다시 검색·원본 이름/코드 보존. Flutter202·analyze/format·iOS release20초/61.7MB·서명 통과. GreenVision 무선 설치sequence3768·실행PID25370. [기록](../../TROUBLESHOOTING.md#긴-등록명이-한-줄-입력창에-들어가-가독성이-낮음-2026-10-07) | 실기기 외관 사용자 QA 대기. 서버/API/원본 데이터 변경 없음. 커밋 안 함 |
| 2026-10-07 | 약국 선택 스크롤 끝 이동 후 되돌아옴 수정 | 추정 maxScrollExtent 대신 실제 문의 버튼 렌더 위치까지 이동. 유한 화면 전체 배치·좁은 반경 표시 Wrap. Flutter198·analyze/format·iOS release20.5초/61.7MB·서명 통과. GreenVision 무선 설치sequence3760·실행PID25304. [기록](../../TROUBLESHOOTING.md#약국-선택-자동-스크롤이-최하단으로-갔다가-되돌아옴-2026-10-07) | 실기기 모션 외관 사용자 확인 대기. 390/430px·320px 글자2배/모션 줄이기 프레임 단조 이동·1초 위치 유지 검증. 커밋 안 함 |
| 2026-10-07 | 오타·미확인 약품 문의 우회 차단 | 검색 결과 명시적 선택·제품 코드 전달·수정 시 해제·OCR 품목 선택·서버 활성 코드/이름 일치 강제. Flutter196·analyze/format·원격 rollback 신규5차단/정상저장 및 기존 demo/staff SQL 통과. iOS release19.7초/61.7MB·서명 통과. [기록](../../TROUBLESHOOTING.md#오타미확인-약품명이-확인-완료로-표시되어-문의-가능-2026-10-07) | GreenVision 무선(localNetwork/paired/connected) 설치sequence3752·실행PID25255 성공. 실기기 오타 재현 확인 대기. 현재 심평원 카탈로그 활성 일치 확인이며 최신 식약처 허가/취소 실시간 보증 아님. 커밋 안 함 |
| 2026-10-07 | 문의 접수 성공 체크 모션·완료 햅틱 | 공통 receipt hero·DemoInquiryScreen·관련 테스트. Flutter193·format/analyze·iOS release23.2초/61.6MB·서명 통과. GreenVision 설치sequence3744·실행PID24629 성공. [기록](../../TROUBLESHOOTING.md#문의-접수-완료-피드백이-텍스트에만-의존함-2026-10-07) | 실제 완료 모션 외관·햅틱 촉감 사용자 QA 대기. 서버 저장 완료와 약국 수신/재고 확인을 구분. 커밋 안 함 |
| 2026-10-07 | Claude 전체 검사·로컬 DB 테스트 환경 구성 | 코드 변경 없음. Flutter format0변경·analyze0·test190, 포털 typecheck·vitest79, Edge Function deno18 통과. OrbStack·Supabase CLI2.120.0 설치, 로컬 PG17에 마이그레이션22개 적용, pgTAP5파일105개 PASS, 관리자 SQL2개는 로컬 합성 픽스처 후 PASS. 원격 연결·push 없음. [기록](../../TROUBLESHOOTING.md#로컬-db-테스트-환경-구성과-sql-검증-스크립트의-데이터-전제-2026-10-07) | 웹 `vite build` 미실행(Codex 작업 중). 관리자 SQL2개 픽스처 자동화 여부 검토 |
| 2026-10-07 | Claude 검증 전달 사항 대조·현재 준비 상태 정정 | git248변경·기능 브랜치 확인. scratch JWT ignore 확인, 원문 출력 없이 exp 기준09-18 만료 확인. HANDOFF/RELEASE_CHECKLIST에 GreenVision 최신 설치3736·실행24534·사용자 아이콘 자동 전환 확인 반영 | 기능별 커밋은 미실행. JWT 파일 삭제 안 함. 두 번째 기기·담당자 계정·실제 문의 왕복 QA 대기 |
| 2026-10-07 | 약국 선택 후 문의 버튼 자동 이동·지도 축소/전체 보기 | 반경 UI ScrollController·공통 지도 컨트롤·Kakao zoom/pan 설정·선택 햅틱. Flutter190·format/analyze·iOS release20.1초/61.6MB·서명 검증 통과. [기록](../../TROUBLESHOOTING.md#약국-선택-뒤-문의-버튼-도달과-지도-축소-조작-2026-10-07) | GreenVision 재연결 후 설치sequence3736·실행PID24534 성공. 실제 Kakao 핀치·자동 스크롤 외관·햅틱 QA는 사용자 확인 대기 |
| 2026-10-07 | 지도 약국 선택→문의 전달·위치 권한 진입·접수 UI 개선 | patient_app 위치 Repository·search views/widgets·위젯 테스트 수정. Flutter188·format/analyze·iOS release·서명 통과, GreenVision 설치sequence3728·실행 성공. [원인/해결 기록](../../TROUBLESHOOTING.md#지도에서-선택한-약국이-문의-화면으로-전달되지-않음-2026-10-07) | OS 실제 권한·Kakao 네이티브 선택 표시·실제 두 계정 왕복 기기 QA. 웹/DB 변경 없음, 커밋 안 함 |
| 2026-10-07 | 유선 GreenVision 최신 릴리즈 업데이트 | 현재 소스·`.env.auth.json`으로 iOS release 빌드 35.7초/61.6MB·서명 검증 통과. GreenVision 설치 sequence3720·실행 PID21559 성공. 앱1.0.0(1), 담당자 기능·최신 아이콘 포함 | 실제 화면/두 계정 왕복 QA, 담당자 계정 이메일·운영 권한 연결 대기. 설치·실행 성공과 기능 QA를 구분 |
| 2026-10-06 | 같은 앱의 담당자 등록·문의 응답 연결 | 앱 계정 분기·증빙 암호화 접수·앱/웹 문의함·품목별 응답·환자 자동 갱신. Flutter181·웹79·서버 rollback 검증·iOS/Android 빌드·Simulator 설치 통과 | 담당자 이메일/영구 운영 권한 연결, 실제 두 계정 왕복·GreenVision QA, 실제 면허 검토 운영 절차 미완료 |
| 2026-10-06 | 전체 등록 약국 문의 시연과 일반 문의 UI | DB25,820곳 별도 시연 참여 플래그, 약국 한 곳 선택·저장·취소·웹 수신 확인. 실제 가입/승인 미변경. 소유자 RLS·입력/반경 SQL 검증 rollback 통과. Flutter177·웹75·analyze/typecheck/build 통과. 웹 `https://605525ec.yakri-demo.pages.dev/#/inbox` 배포·Simulator 빌드/설치 완료 | GreenVision 연결/설치, 실제 화면·브라우저 계정 E2E 미검증. 운영 빌드는 YAKRI_DEMO_MODE=false 명시 |
| 2026-10-06 | 전체 코드 구현 점검·자체 검증 | 기존 테스트400개·Flutter analyze/format·웹 typecheck/build·Deno check·iOS Simulator/Android debug 빌드 통과. [검증 보고서](../../reports/CODE_VERIFICATION_2026-10-06.md). 코드·키·원격·기기 설치 미변경 | 웹 재동의/문의 dispose 오류2건 임시 재현, 서버 동의 버전/빠른 웹 왕복 등 후속 확인. 실제 계정·OCR·지도·RLS E2E 미실행 |
| 2026-10-05 | Markdown 전체 검토·최신화 | 문서 71개 검토·26개 최신화, 상세 이력 보존·로컬 링크/앵커 검사 통과. [검토 보고서](../../reports/DOCUMENTATION_AUDIT_2026-10-05.md) | 원격·실기기·법령의 새 검증은 별도 |
| 2026-10-02 | 점선 없는 다크 아이콘 생성·Simulator 적용 | 같은 캡슐 painter, iOS any/dark·Android night 에셋, 렌더 2개/analyze·Simulator 빌드/설치 | GreenVision 후속 빌드 설치 실패; 실기기 외관 대기 |
| 2026-10-02 | GreenVision 라이트 아이콘 빌드 설치·실행 | Apple 개발자 계정 로그인 후 서명 갱신, sequence3460 | 설치 성공과 실제 화면·지도 QA는 별개 |
| 2026-10-01 | 주변 약국 바로 찾기·OCR 주소 오검출 보강 | Flutter 174개/analyze·Simulator 홈 확인 | 실제 촬영 OCR와 지도 화면 대기 |
| 2026-10-01 | 증상 검색 잠정 중단 | 앱 진입점 제거·운영 API v10 503 기록, Deno 10개·Flutter 172개 | DEC-006 법률 검토 후 별도 재개 결정 |
| 2026-10-01 | 웹 계정·약관·필수 동의 흐름 | 내부 JSON 문서 화면, 서버 버전 동의·검색 진입 제한, 최종 웹 72개·Pages 배포 기록 | 실제 동의 제출·Safari/모바일 확인 대기 |

날짜별 수정 경로·명령·실패·배포 URL은 [완료 상세 아카이브](../AI_HANDOFF_COMPLETED_2026-09-17_2026-10-02.md)에 원문으로 보존한다. 과거 테스트 건수와 설치 결과를 최신 실행 결과로 간주하지 않는다.

## 결정 대기

### DEC-006 — 공식 효능 검색의 공개 출시 검토

- 현재 상태(2026-10-01): 사용자 위험 축소 요청으로 앱 실제 진입점과 운영 API 잠정 중단. 약사법·의료법 [전 조문 대조 보고서](../../reports/2026-10-01-law-audit/README.md) 참조. 과거 활성화 빌드/공개 API 검증 기록은 당시 이력이며 재개 승인 아님.
- 검토 범위: 약사법 제2조제12호·제24조 복약지도, 제68조 정보 제공/광고·금지 품목·허가 상태 및 의료법 제27조 의료행위 여부. 전체 화면·증상→제품→약국 문의 흐름과 마케팅을 함께 검토.
- 키 설정·원천 E2E는 과거 완료했지만 법률 승인과 같지 않음. debug/release/ENABLE_SYMPTOM_SEARCH만으로 재개 불가. 출시 판단 책임 다울, 약사·법률 자문 후 별도 변경으로 재개.

### DEC-008 — 실제 약국 응답자의 자격·전문 권한 및 운영 계약

- owner/staff 소속은 면허 확인 아님. 실제 약국 개설등록·면허/소속 증빙과 검토 이력, 단순 보유 응답/전문 후보 상담 권한 분리 및 서버 강제 확인 전 실제 상담 계정 임의 승인 금지.
- 약사법 제24조의2·제61조의2 및 의료법 제23조의5·제27조 관련 제휴 대가·불법 판매 신고/자료 협조 절차 확정. 현재 실제 계약·승인 증빙·운영 사건은 미검토.
- 담당: 다울·약사·법률 자문(판단), Codex(확정된 정책 구현). 개인정보 포함 면허 증빙의 접근/보관/삭제부터 설계.

| ID      | 주제                      | 선택지                               | 필요한 근거                                                                                                                         | 결정자    |
| ------- | ------------------------- | ------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------- | --------- |
| DEC-001 | Kakao 지도 개발 선택 완료·공개 출시 조건 미확정 | Kakao 기본 / OSM 대체                        | iOS 등록 이력 있음. Android 등록·실표시 QA·공개 공급자 조건/고지/비용 미확인                                                                                              | 다울      |
| DEC-002 | OCR 엔진 선택·구현 완료, 품질 QA 대기 | iOS Apple Vision / Android ML Kit | 실제 처방전 촬영·후보 확인·개인정보 제외·임시파일 삭제·양쪽 기기 품질                                                                                             | 다울·형우 |
| DEC-003 | 공공데이터 연결 완료·갱신/출시 조건 검토 | HIRA·식약처·약국 기본정보   | 기존 2026-09 원천 적재·사진 연결은 완료. 최신성·운영 승인·이용조건·호출 제한 별도 확인 (초기 조사 근거: [Gemini 공식 조사 결과](../AI_HANDOFF_ARCHIVE.md#gemini-결과-2026-09-18-dec-003-공식-공공데이터-조사) 참조) | 정원·형우 |
| DEC-005 | 복용약 건강정보 서버 동기화의 출시 법무 검토 | 사용자 명시적 동의 뒤 본인 소유 데이터만 저장·동기화 | 수집 목적·보관 기간·삭제·처리 위탁/국외 이전·민감정보 별도 동의 문구와 철회 시 삭제 범위를 법률 자문으로 확정. 구현 책임 Codex, 출시 판단 책임 다울 | 다울·법률 자문 |
| DEC-007 | Kakao Local 검색어 전송·공개 검색 출시 검토 | 검색어 전송 고지 후 사용 / 공급자 변경 | 정확한 주소 입력 가능성, 개인정보처리방침·제3자 제공 또는 처리위탁 해당 여부, Kakao 이용조건·쿼터·공개 엔드포인트 남용 방지 검토. 검색은 사용자가 누를 때만 시작하며 좌표·약품명은 Kakao에 보내지 않음 | 다울·형우·법률 자문 |

## 과거 인계 기록 (아카이브)

담당 AI(Claude·Codex·Gemini)의 **과거 요청·결과 상세 기록**은 별도 파일로 옮겼습니다.
발표·회고 근거로 보존하며, 현재 작업 상태는 위의 [진행 중](#진행-중)·[최근 완료](#최근-완료)·[결정 대기](#결정-대기) 보드를 봅니다.

- 초기 담당별 기록: [`archive/AI_HANDOFF_ARCHIVE.md`](../AI_HANDOFF_ARCHIVE.md) (2026-09-18 ~ 09-23, 담당별 17개 절)
  - Claude — 앱 라우트·약품 검색 QA, 카탈로그 ETL 설계, Splash·온보딩·인증 QA, 1차 흐름 로직 감사
  - Gemini — 전환 모션·검색 UX 리뷰, DEC-003 공공데이터 조사·팩트 정정, 1차 흐름 UX·카피 리뷰
  - Codex — Splash QA 재검증, iOS 실기기 release 서명 요청
- 완료 상세 및 이전 재개 메모: [2026-09-17 ~ 10-02 아카이브](../AI_HANDOFF_COMPLETED_2026-09-17_2026-10-02.md).
- 재발 방지·문제 해결 사례는 [`TROUBLESHOOTING.md`](../../TROUBLESHOOTING.md)에 정리돼 있습니다.

## 모든 작업자

- 실제 비밀키와 처방전 샘플 개인정보를 저장소에 넣지 마세요.
- 작업 완료를 주장할 때 실행한 검사와 확인하지 못한 부분을 분리해 기록하세요.

> 마지막 갱신: 2026-10-06 | 작성자: Codex·Claude·Gemini

- **2026-10-10 QA 준비 해결:** 사용자 명시적 승인 후 QA 모의 약국1건·필수 동의2건만 등록. API24/24, 로컬 pgTAP105/105. 수정은 DB 테스트 카탈로그 fixture와 검증 문서이며 생산 코드/스키마/새 배포 없음. [기록](../../reports/LIVE_ACCOUNT_QA_2026-10-10.md#사용자-승인-후-후속-검사--2026-10-10). 다음 담당자는 두 역할 실제 UI 왕복·만료/취소 및 비교 시간 측정을 진행한다.

- **2026-10-11 UI QA 보완 배포:** 담당자 저장 응답 읽기 전용·수신 전 웹 취소·문의함 유효시각·사진10초 제한/재시도. 웹166/타입/빌드/포맷 PASS, be64e07e/main/SW44. 실제 브라우저 재검사·QA 로그아웃 완료. [보완 결과](../../reports/LIVE_UI_QA_FIXES_2026-10-11.md). 네이티브/효익 측정은 별도.

- **2026-10-12 GreenVision 무선 릴리즈:** 최신 iOS release1.0.0(1), 테스트261/분석/포맷/서명 PASS. 설치4224·사용자 개발자 신뢰 후 실행PID44611 성공. 서명10/16까지. [설치·실행·재설치 경과](../../reports/IOS_RELEASE_2026-10-12.md). 앱↔담당자 실제 왕복 QA는 별도.
