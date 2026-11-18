# 두 시뮬레이터 문의·수동 응답 QA

작업일: 2026-11-17. 요청 범위 3번의 로컬 시뮬레이터 검증이다. 운영 서버나 실제 약국 자료를 사용하지 않았다.

## 검증 환경

- 새로 만든 QA 전용 iPhone 17 Pro와 iPad Pro 11 M5, iOS 27.0. 기존 D2와 계정/앱 데이터는 유지했다.
- 로컬 Supabase GoTrue·PostgREST 및 이 작업에서 임시로 적용한 `create_demo_inquiry_v2` 스냅샷. 현재 migration의 이후 변경분에 대해서는 별도 DB 재검증이 필요하다.
- 계정 두 개, 약국 소속, 약국, 약품과 문의는 모두 로컬 합성 fixture다. 로컬 자동 시연 응답이 꺼져 있음을 조회했고 설정을 바꾸지 않았다. 운영 자동응답·데이터·서버는 변경하지 않았다.
- 앱 테스트는 실 DB에 연결된 `SupabaseDemoInquiryRepository`·`SupabaseStaffAccountRepository`와 실제 앱 화면 위젯을 사용한다. 테스트 코드가 실제 로컬 Auth 로그인 세션을 만들고, 합성 좌표·품목과 화면 진입을 직접 주입한다.

## 확인한 결과

1. **iPhone 환자 화면:** 공식 코드가 있는 합성 품목으로 지도/약국 목록을 열고 가상 약국 선택 → 최종 확인 시트 → 문의 전송 → 접수 화면까지 실제 로컬 서버로 실행. 통과.
2. **iPad 담당자 화면:** 새 문의를 찾아 `상담 가능` 선택 → `사용자에게 응답 보내기` → `응답을 저장했어요` 안내. 통과.
3. **iPhone 환자 응답 화면:** 최신 환자 문의를 로컬 API에서 재조회해 `response_origin=staff_manual`을 검사하고 실제 `DemoInquiryScreen`에 `담당자의 응답이 도착했어요` 표시. 통과.
4. 별도 로컬 API 사전 검사: 실제 GoTrue에 환자/담당자로 로그인, 같은 요청을 두 번 보내 같은 문의 ID 확인, 담당자 목록·수동 응답 및 환자 응답 재조회. 시뮬레이터 화면 검증과 별도다.

세 단계는 **순차 실행**했다. 환자 확인 단계에서는 테스트가 API에서 최신 문의를 다시 읽어 결과 화면에 전달했다. 따라서 두 화면이 동시에 켜진 상태의 실시간 갱신, 문의 기록 탭 이동, 로그인 화면 입력, 위치 권한 팝업, GPS·핀치, 앱 재시작, 응답 유실 재시도, 물리 기기나 운영 서버 왕복이 검증됐다는 뜻은 아니다. 알림이나 현직 약사의 업무 효율도 검증하지 않았다.

최초 iPad 테스트는 `scrollUntilVisible`이 태블릿의 두 스크롤 영역을 단일 영역으로 가정해 실패했다. 다음 실행은 수동 응답이 DB에 저장됐으나 테스트가 현재 필터에서 사라지는 잘못된 완료 문구를 기대해 실패했다. 이후 대상 버튼의 실제 조상 스크롤을 사용하고 현재 성공 안내를 확인하도록 테스트를 고친 뒤 **새 문의로 세 단계 모두 통과**했다.

- 검증 코드: `apps/patient_app/integration_test/two_simulators_local_qa_test.dart`
- 합성 fixture 생성·정리: `scripts/qa_two_simulators_local.py` (localhost만 허용, 비밀값은 권한600 임시파일만 사용)
- 결과·로그 SHA-256: [익명화된 결과](../../output/qa/two_simulator_ui_20261117.json)
- Flutter phase 로그: `/private/tmp/yakri-two-sim-send3.log`, `/private/tmp/yakri-two-sim-reply3.log`, `/private/tmp/yakri-two-sim-verify.log` (임시 경로)

## 정리와 남은 작업

합성 계정·약국·약품·문의, 로컬 임시 V2 함수/빈 키 테이블, 생성한 QA 전용 시뮬레이터 두 대 및 임시 자격정보/빌드 설정을 정리했다. D2는 그대로 유지했다. Flutter integration_test 소스와 합성 fixture 스크립트, 비식별 결과만 프로젝트에 남겼다.

최종 migration 스냅샷의 동시성/권한/재시도 검증, 전체 앱의 로그인→검색→문의 기록 경로와 OS 위치 권한·지도 제스처, 동시 두 화면·네트워크 단절·실제 iOS/Android 기기·배경 푸시 알림은 별도다.
