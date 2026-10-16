# 조원 QA: 응답은 도착하지만 문의 기록이 비어 있는 문제

## 원인

2026-10-16 조혜연 QA 제보: 문의 화면에 담당자 응답이 도착하지만 홈의 문의 기록에서는 ‘아직 문의 기록이 없어요’ 표시.

앱이 사용하는 SupabaseDemoInquiryRepository는 SupabaseInquiryRepository를 상속하지만 부모의 historyLoader를 연결하지 않았다. 부모 fetchOwnInquiryHistory는 loader가 없으면 빈 목록을 반환한다. 실제 문의는 demo_inquiries에 저장되어 있으며 기록 저장 실패나 응답 유실로 단정할 상황이 아니었다.

## 수정

- 시연 저장소에 본인 demo_inquiries 조회 loader 연결. 현재 로그인 UUID 필터·서버 소유자 RLS·최신50건 조회. 실제 문의용 저장소와 테이블은 유지하며 서로 혼합하지 않음.
- 조회 시작과 완료 사이 계정이 바뀌면 늦은 결과 폐기, 반환 행 소유자도 재검사. 로그아웃 시 요청 없이 빈 결과.
- queued/received→응답 대기, responded→완료, cancelled→취소, 만료된 미응답→기간 종료. 오래된 응답 내용은 가져오지 않되 문의 이력은 유지.
- 약품명·함량·공식 제품 코드·약국명·전송일 표시. 기존 문의 재전송 없이 저장 이력 조회.
- 약품 검색·처방전·기록 화면에서 홈으로 복귀하면 목록 새로고침. 계정별 홈 배너 키 분리·로그아웃 목록 초기화.
- 빈 기록 화면에서도 상단 새로고침 제공. 회귀 검사에서 발견한 기존 _retry의 setState 콜백 Future 반환 오류를 함께 수정.

## 검증

- Flutter 전체 **313개 통과**, 전체 정적 분석 문제 없음, 변경 Dart 포맷·git diff --check 통과.
- 추가6개 회귀: 응답 만료 후 이력 유지, 상태별 매핑, 미로그인/계정 변경 폐기, 소유자 필터/정렬, 연결 오류를 빈 목록으로 숨기지 않음, 빈 화면 새로고침 후 이력 표시.
- 운영 QA 일반 계정으로 동일 컬럼·본인 필터 조회: HTTP200·본인16건·모든 행 소유자 일치. 다른 QA 소유자로 필터하면 HTTP200·빈 목록. 검사 세션은 종료.
- 테스트 계정·토큰·약품/문의 원문은 로그에 출력하지 않음. 혜연 개인 계정 기록을 직접 조회한 것은 아님.
- iOS release **1.0.0(9)** 빌드 통과(Xcode27.4초·86.3MB). 이번 수정 앱은 기기에 **미설치**. 실제 QA 기기의 기록 표시·홈 복귀는 새 빌드 설치 후 재확인 필요.
- 서버 스키마·RLS·운영 함수·기존 문의 데이터 변경 없음. Git 커밋/push 없음.

## 변경 경로

- `apps/patient_app/lib/data/repositories/demo_inquiry_repository.dart`
- `apps/patient_app/lib/data/services/demo_inquiry_history_loader.dart`
- `apps/patient_app/lib/domain/models/inquiry.dart`
- `apps/patient_app/lib/ui/features/home/views/home_screen.dart`
- `apps/patient_app/lib/ui/features/history/views/inquiry_history_screen.dart`
- `apps/patient_app/test/data/services/demo_inquiry_history_loader_test.dart`
- `apps/patient_app/test/ui/features/history/views/inquiry_history_screen_test.dart`

## 기기 재검증

1. 1.0.0(9) 설치→기존 사용자 계정 로그인→문의 기록에서 과거 전송 건과 답변 완료 상태 확인.
2. 새 문의→담당자 답변→홈 복귀→문의 기록 재진입. 두 품목이면 약품명/외1개·약국 확인.
3. 취소/미응답 만료·새로고침·네트워크 실패 복구 확인.
4. 로그아웃→다른 계정 로그인 시 이전 기록이 보이지 않는지 확인.
