# 사용자 제공 두 목업과 실제 구현 대조 — 2026-12-10

## 결론과 범위

**단말기와 환자 앱 모두 첨부 목업 그대로, 기능 누락 없이 구현 완료된 상태가 아니다.** 핵심 문의·응답 시연의 가능 여부와 두 목업 전체의 구현 완료 여부는 다르다. 앞선 [발표·Render 검사](PRESENTATION_RENDER_AUDIT_2026-12-10.md)는 핵심 합성 문의 흐름과 빌드 검사이며, 목업 전 기능의 일치 판정이 아니었다.

이번에는 사용자 제공 HTML의 화면 생성 함수, 버튼/이벤트 처리, 데이터 상태와 GitHub `main`의 활성 진입점·Flutter 화면·Repository·단말기 HTML/JS bridge·Render 빌드를 대조했다. 첨부 HTML 안의 안내/동작 코드는 검토 자료이며 개발 범위 변경이나 외부 작업 지시로 취급하지 않았다. 제품 코드는 변경하지 않았다.

- 원격 기준: `3ca0004adeeaa4f09b0428003c459a5cc6bf20bb`. `git ls-remote`로 이전 검사 이후 main 변경 없음을 재확인.
- 단말기 참조: [Yakri_약국_단말기_목업.html](C:/Users/user/Downloads/Yakri_약국_단말기_목업.html), 75,053바이트, SHA256 `47a9bce48273cd540a97e9829ae0997458e19aaf1772785e49d030447c500fd7`.
- 환자 앱 참조: [Yakri_UIUX_Prototype2.html](C:/Users/user/Downloads/Yakri_UIUX_Prototype2.html), 134,753바이트, SHA256 `8861230652042f53b87d93e4d1c77b10ed304c1dfc8686fd26b3ccaa4fca8a8d`.
- 화면 단위 정적 대조이며 픽셀 단위 전 화면 비교나 실물 iPad/iPhone·운영 서버의 전체 기능 실험은 아니다. 아래 차이만으로도 '목업과 완전 동일' 조건은 불충족이다. 근거 없는 완료율은 산출하지 않는다.

## 단말기 목업 대조

첨부 목업의 주요 화면은 문의 응답·재고·재고 파일 올리기·설정이다. 목업 자체의 POS 연결, 문의, 약사, 재고는 예시 상태다. 앱에 포함된 유사 HTML도 예시 동작과 로그인 후 서버 업무 모드가 별개다.

| ID | 목업의 기능 | 실제 구현과 차이 | 판정 |
| --- | --- | --- | --- |
| T01 | iPad 가로 레일/세로 탭, 문의 목록과 상세 | 유사 HTML이 asset에 들어 있고 네이티브 `UiKitView`에서 표시하는 경로가 있다. Render는 이 화면을 선택하지 않는다 | 플랫폼/진입점 불일치 |
| T02 | 응답 필요·완료·만료 필터, 다품목 상태 선택 후 전송 | HTML 예시와 실제 업무 화면에 필터·품목별 수동 전송 구현. 실제 서버 모드는 접수 단계가 별도로 있다 | 핵심 기능 구현, UI 일부 다름 |
| T03 | 품목 옆 우리 약국 재고·출처·기준시각 | 서버 bridge에 공식 코드·이름 일치 기준 재고 참조 구현 | 구현, 운영 데이터 별도 확인 |
| T04 | 응답 유효시간 15/30/60분 선택 | 서버 업무 전송은 품목 상태 목록을 보내며 유효시간 선택 인자가 없다. 데모 응답은 서버 10분 기준 | 목업과 다름 |
| T05 | 짧은 안내 메모 선택·환자 표시 미리보기 | 목업 JS에는 있으나 실제 `respond` bridge/Repository에는 해당 메모 전송 계약이 없다 | 예시 기능만 존재 |
| T06 | 보낸 응답 15분 연장·철회 | 예시 HTML 상태 변경은 존재. 서버 단말 bridge에는 연장/철회 action이 없다 | 서버 기능 미연결 |
| T07 | 문의 30분/1시간/무기한 일시 중지·자동 복귀 | 예시 상태와 단순 shell의 로컬 boolean 존재. 로그인 업무 모드에 같은 운영 제어가 없다. 별도 관리자 운영 제어와 구별 | 목업 동작 미충족 |
| T08 | 재고 전체·안전재고 미만·0·유효기간 임박·POS 외 출처 필터 | 실재고 UI는 검색·페이지 조회 중심. 현재 `InventoryItem`에는 안전재고와 유효기간 필드가 없다 | 부분 구현 |
| T09 | 실사 수량 보정·보정 사유·안전재고 변경·최근 기록 | 예시 HTML에만 해당 UX가 있다. 서버 bridge의 재고 작업은 조회/CSV 미리보기/확정/폐기 중심 | 서버 기능 미연결 |
| T10 | POS API/PC 커넥터 선택·10분 자동 동기화 | 실제 업무 설정에는 '외부 POS · 연결 설정 필요'. 모의 커넥터·규칙 코드는 실제 PM+20/유팜 연결 증거가 아님 | 실제 업체 연동 미완료 |
| T11 | 실제 .xlsx/.xls/.csv 선택·드래그 업로드 | 첨부에는 `FileReader`/XLSX 라이브러리·file input/drop 이벤트가 있다. 번들 HTML에서는 이 라이브러리·입력·이벤트·readFile 함수를 제거하고 예시 선택으로 바꿨다 | 원본 기능 축소 |
| T12 | 5MB·5,000품목 업로드 | 서버용 선택기는 CSV만 허용. 파서는 UTF-8·1MB·500품목 제한 | 범위 불일치 |
| T13 | 열 자동 추정·수동 열 매핑·개인정보 열 제외·규격/유효기간 처리 | 예시 HTML에서는 가능. 실제 CSV 파서는 지정된 5개 열만 허용하고 추가/모르는 열을 거부한다 | 서버 기능 미연결 |
| T14 | 반영 가능/확인 필요/신규/오류 분류·행별 보정·건너뛰기·반영 확인 | 서버 CSV의 검증/미리보기/명시적 확정은 구현. 목업의 같은 행별 수동 매핑/보정 흐름은 아님 | 부분 구현 |
| T15 | 새 문의 소리·응답 지연·안전재고 알림·화면 유지·영업시간 자동 중지 | 단순 shell의 5개 스위치는 `_settingsValues` boolean만 바꿈. 예시 HTML 제어와 실제 OS/서버 효과를 구별해야 함 | 설정 효과 미완료 |
| T16 | 영업시간 변경·근무 약사 관리·기기 정보·로그아웃 | 서버 업무 로그인/로그아웃 구현. 목업의 영업시간/근무자 편집은 동일한 업무 흐름으로 연결되지 않음 | 부분 구현 |

가장 직접적인 배포 차이는 다음과 같다.

1. `scripts/build-render-web.sh`는 `YAKRI_COUNTER_LIVE_ACCESS=true`만 지정한다.
2. `CounterShowcaseApp`는 웹에서 liveWorkspace가 있으면 초기 경로 `/staff`를 사용한다.
3. 원본 유사 HTML을 여는 조건 `YAKRI_NATIVE_COUNTER_MOCKUP`은 Render 빌드에서 지정하지 않는다.
4. 해당 HTML wrapper는 `UiKitView`이므로 플래그만 추가해 웹에서 똑같이 표시할 수 있는 구조도 아니다.

따라서 **Render `/terminal/`에 배포하면 첨부한 단말기 목업이 그대로 열린다고 판단할 수 없다.** 기존 담당자 로그인/Flutter 업무 화면으로 연결되는 설정이다.

## 환자 앱 목업 대조

앱 목업의 화면 함수 `vHome/vLogin/vEmail/vCat/vProd/vCart/vPay/vPaid/vNoti/vSearch/vScan/vSave/vPick/vLive/vRec/vMy/vTrack/vNearby/vPd/vMe/vSetLang/vSetDisp/vSetNoti/vStaff`와 관련 시트를 대조했다. 아래 '구현'은 관련 소스 경로가 존재한다는 뜻이며 모든 실제 기기/서버에서 완료 검증됐다는 뜻은 아니다.

| ID | 목업의 기능 | 실제 구현과 차이 | 판정 |
| --- | --- | --- | --- |
| A01 | 홈·약국찾기·내역·내 정보의 고정 내비게이션과 목업 전체 레이아웃 | 기존 HomeScreen 및 별도 화면 이동 구조다. HTML 목업을 환자 앱 전체로 연결한 구현이 아님 | 화면/흐름 불일치 |
| A02 | 로그인 건너뛰기·게스트 예시 탐색 | 실제 앱 launch gate는 비인증 시 AuthScreen으로 분기. 합성 시연 진입점은 로그인 없는 별도 문의 화면이지 목업의 전체 게스트 앱이 아님 | 목업과 다름 |
| A03 | 이메일 로그인/가입·계정 처리 | Supabase 인증·동의·계정 화면 구현. 인증 메일 복귀 도메인은 기존 Cloudflare 주소 | 구현, 배포 도메인 보완 필요 |
| A04 | 약품명/성분 검색·공식 제품·함량 선택 | 실제 검색·공식 제품 선택 구현. 합성 Flutter 카탈로그는 타이레놀 1품목만 포함 | 실제 모드/합성 범위 다름 |
| A05 | 처방전/약봉투 촬영·후보 제외/선택·다품목 | 네이티브 OCR·개인정보 제외·수동 제품 대조 구현. 웹 main은 OCR Repository를 null로 주입 | 네이티브 구현, Render 시연 불가 |
| A06 | OCR 후 '저장하고/저장하지 않고 약국 고르기' 두 선택 카드 | 복용약 저장 기능은 있으나 목업의 이 중간 화면과 동일한 흐름은 아님 | 부분 구현 |
| A07 | 복용 중인 약 저장·조회·다시 문의·삭제 | 관련 저장소·화면 구현. 선택적 계정 동기화도 기존 구조에 존재 | 구현, 동일 UX는 아님 |
| A08 | 500m/1km/2km 반경·복수 약국 직접 선택·전체 선택 | 현재 설정은 1/2/3km. Render가 쓰는 `YAKRI_DEMO_MODE=true` 경로는 약국 한 곳 선택 후 sendDemo | 핵심 선택 계약 불일치 |
| A09 | 복수 약국의 문의 진행·응답을 한 화면에서 거리순 비교 | 일반 문의 모드의 복수 응답 코드는 존재. 현재 발표 데모는 단일 약국 문의이며 목업의 선택된 여러 약국 통합 진행과 같지 않음 | 현재 발표 경로 미충족 |
| A10 | 위치 권한 거절 시 주소/역/동 선택, 지도·전화·길찾기 | 관련 위치/주소/지도/외부 실행 구현 | 구현, 실물/공급자 QA 별도 |
| A11 | 영업 중·야간·휴일·약리 참여 필터, 상세 영업시간·소식 | 현재 공개 약국 탐색 및 문의 약국 분리 구조. 목업의 같은 필터·상세·소식 묶음에 대한 완성 근거 없음 | 부분/미구현 |
| A12 | 여러 단골 약국·대표 단골 지정·목록·기본 선택 | `SavedPharmacyRepository`는 단일 SavedPharmacy 저장·조회·해제 인터페이스 | 단일 저장만 구현 |
| A13 | 단골 약국 휴무/영업 변경/입고 소식과 알림 | 목업의 뉴스 발행/구독/알림 전달 경로는 현재 앱에 없음 | 미구현 |
| A14 | 진행 문의 카드·응답 시각/유효시간·취소·재확인 | 실제 단일 시연 문의 및 일반 문의 화면에 관련 기능 구현. 취소 허용 상태/범위는 목업과 다름 | 핵심 구현, 동작 차이 |
| A15 | 방문 예정 지금/30분/오늘 선택·다른 약국 문의 닫기·준비물 체크 | 별도 일반 문의 방문 계획/전화 확인 화면과 Repository는 존재. 현재 단일 demo 화면 전체에 목업 흐름이 통합된 상태가 아님. 다른 약국 자동 종료 계약도 동일하지 않음 | 부분 구현/경로 분리 |
| A16 | 방문 완료·응답 일치/불일치 피드백·과거 문의 필터 | 기존 방문/피드백/내역 화면은 존재. 목업의 완료 후 홈/지난 문의 연계와 전체 필터 동일성은 미충족 | 부분 구현 |
| A17 | 상황별 의약품/상품 목록·제품 상세·함량 선택 | 증상→제품 검색은 main에서 null로 차단. 생활케어는 수험생/피부케어 안내 중심 | 범위 다름 |
| A18 | 비의약품 상품 상세·판매 약국 선택·수량·장바구니 | Flutter WellnessScreen에는 정보 카드/분류만 있음. React 웹에 별도 가상 장바구니 존재 | 환자 앱 미구현, 웹에 부분 시제품 |
| A19 | 주문서·수령 방법·결제 수단·수수료·결제 완료 | Flutter 환자 앱에는 해당 주문 흐름 없음. 웹 WellnessCheckout은 메모리의 테스트 승인/실패·영수증 시제품 | 앱 미구현/웹 합성만 |
| A20 | 픽업 번호·주문 이력·취소/환불·약국 준비 상태 | 해당 앱 주문 도메인/서버 처리 없음. 웹 시제품도 목업의 주문 상태/취소 흐름과 다름 | 미구현 |
| A21 | 배달/택배·주소·배달 기사·예상 도착·지도 추적·전화 | 해당 환자 앱 주문/배송/기사 연결 구현 없음 | 미구현 |
| A22 | 알림 목록과 문의/주문/단골/광고 4종 인앱·푸시 선택, 야간 광고 차단 | 문의별 답변 알림·네이티브 push 소스는 존재. 목업의 전체 알림센터·4종 설정/광고 동의·야간 정책은 없음. Render는 네이티브 push 설정을 지원하지 않음 | 일부 알림만 구현 |
| A23 | 앱 안에서 라이트/다크/시스템·글자 4단계·움직임 줄이기 선택 | 앱 `themeMode=system`; OS 큰 글씨/동작 줄이기는 대응. 목업의 앱 내부 설정 UI/저장 경로는 없음 | OS 대응과 앱 설정이 다름 |
| A24 | 시스템/한국어/영어 즉시 선택 | AppLanguageController/설정 화면 구현 | 구현 |
| A25 | 동의·서명 내역·개인정보 삭제·로그아웃 | 별도 화면·Repository 구현. 실제 삭제/실물 기기 검증 완료와 구별 | 구현, 출시 QA 별도 |
| A26 | 승인된 담당자 업무함 진입·품목별 수동 응답 | 담당자 gate·업무 화면·서버 권한 경계 구현. 목업의 간단한 업무함 UI와는 다름 | 구현, UI 차이 |

HTML의 주문 결제와 약국 응답도 원래 예시이다. 예를 들어 `startInquiry()`는 JavaScript 타이머로 응답을 만들어 표시한다. 이 자료가 있다고 실제 약국·결제·물류 연동이 존재하는 것은 아니다.

## 시연·배포 판단

| 원하는 결과 | 현재 판단 |
| --- | --- |
| 기존 핵심 환자 문의 → 단말 수동 응답 시연 | 가능. 앞선 브라우저 합성 왕복 검사 범위 |
| 첨부한 HTML 자체의 예시 인터랙션 발표 | 별도 목업 시연으로는 가능. 실제 앱/서버 완성으로 표시할 수 없음. 외부 XLSX 라이브러리 등 실행 환경도 별도 확인 필요 |
| 첨부 두 목업의 전 화면/기능을 현재 앱 그대로 시연 | 불가. 위 차이가 남아 있음 |
| 현재 저장소를 Render에 배포 | 구조와 빌드 구성은 있음. 실제 공개 배포 완료 검증은 이전 검사와 마찬가지로 미확인 |
| Render에서 목업과 같은 단말/전체 환자 앱 표시 | 현재 설정으로 충족하지 않음 |
| 실제 POS·실재고·실결제·배송·실사용 효과까지 완성 발표 | 입증되지 않음 |

## 다시 실행한 검사와 한계

이번 대조와 관련된 기존 테스트만 선별 실행했다.

```text
flutter test --no-pub --reporter expanded \
  test/payment_terminal_showcase_test.dart \
  test/counter_live_session_test.dart \
  test/data/services/inventory_csv_parser_test.dart \
  test/data/repositories/saved_pharmacy_repository_test.dart
```

**17개 통과.** 이는 현재 shell의 예시 결제·품목 응답·가상 파일 검토·스위치 상태, 서버 bridge 권한, 현재 CSV 파서와 단일 저장 약국의 기존 계약을 검증한다. 엑셀 실제 입력·복수 단골·물류 등 미구현 기능의 통과 근거가 아니다. 이전 전체 테스트/컴파일 수치는 [이전 검사](PRESENTATION_RENDER_AUDIT_2026-12-10.md)를 참조하며 이번에 재실행한 것으로 합산하지 않는다.

정적 대조 외 실물 기기/운영 계정/공개 Render 배포의 신규 검사, 픽셀 단위 스냅샷 비교는 하지 않았다. 제품 소스 수정·커밋·푸시·배포 없음.

## 근거 코드

아래 경로는 검사 커밋의 코드이며 기존 작업 폴더의 오래된 동명 파일과 혼동하지 않는다.

- [Render 빌드의 선택 플래그](https://github.com/daoulee/yakri/blob/3ca0004adeeaa4f09b0428003c459a5cc6bf20bb/scripts/build-render-web.sh#L44)
- [단말기 웹 초기 경로와 목업 분기](https://github.com/daoulee/yakri/blob/3ca0004adeeaa4f09b0428003c459a5cc6bf20bb/apps/patient_app/tool/counter_showcase/counter_shell.dart#L52)
- [iOS 전용 HTML wrapper](https://github.com/daoulee/yakri/blob/3ca0004adeeaa4f09b0428003c459a5cc6bf20bb/apps/patient_app/tool/counter_showcase/terminal_mockup_view.dart#L182)
- [예시 파일 선택으로 축소한 단말 HTML](https://github.com/daoulee/yakri/blob/3ca0004adeeaa4f09b0428003c459a5cc6bf20bb/apps/patient_app/tool/counter_showcase/assets/terminal.html#L565)
- [실제 단말 업무 JS](https://github.com/daoulee/yakri/blob/3ca0004adeeaa4f09b0428003c459a5cc6bf20bb/apps/patient_app/tool/counter_showcase/assets/terminal_live.js#L163), [서버 bridge](https://github.com/daoulee/yakri/blob/3ca0004adeeaa4f09b0428003c459a5cc6bf20bb/apps/patient_app/tool/counter_showcase/counter_live_session.dart)
- [실제 CSV 파서](https://github.com/daoulee/yakri/blob/3ca0004adeeaa4f09b0428003c459a5cc6bf20bb/apps/patient_app/lib/data/services/inventory_csv_parser.dart#L8)
- [단일 단골 저장소](https://github.com/daoulee/yakri/blob/3ca0004adeeaa4f09b0428003c459a5cc6bf20bb/apps/patient_app/lib/data/repositories/saved_pharmacy_repository.dart#L10)
- [앱 진입·시스템 테마](https://github.com/daoulee/yakri/blob/3ca0004adeeaa4f09b0428003c459a5cc6bf20bb/apps/patient_app/lib/app/yakri_app.dart#L82)
- [단일 약국 demo 전송](https://github.com/daoulee/yakri/blob/3ca0004adeeaa4f09b0428003c459a5cc6bf20bb/apps/patient_app/lib/ui/features/search/views/inquiry_setup_screen.dart#L334)
- [데모 기본값·검색 중단·웹 OCR 주입](https://github.com/daoulee/yakri/blob/3ca0004adeeaa4f09b0428003c459a5cc6bf20bb/apps/patient_app/lib/main.dart#L66)
- [Flutter 생활케어 안내 화면](https://github.com/daoulee/yakri/blob/3ca0004adeeaa4f09b0428003c459a5cc6bf20bb/apps/patient_app/lib/ui/features/wellness/views/wellness_screen.dart), [React 별도 가상 주문 시제품](https://github.com/daoulee/yakri/blob/3ca0004adeeaa4f09b0428003c459a5cc6bf20bb/apps/pharmacy_portal/src/features/wellness/WellnessCheckout.tsx#L23)
- [서버 데모 응답 10분](https://github.com/daoulee/yakri/blob/3ca0004adeeaa4f09b0428003c459a5cc6bf20bb/backend/supabase/migrations/20261006062210_demo_operator_response_bridge.sql#L42)

## 보완 순서와 인계

1. 앱/단말기/웹의 최종 UI를 두 참조 목업 기준으로 연결하고 Render에서도 같은 화면에 진입하도록 한다. 현재 분리된 일반 문의·demo·단말 shell·네이티브 HTML의 기능 차이를 없애거나 명시적으로 범위 확정한다.
2. 복수 약국 선택/반경/문의 상태/방문/취소와 단말 응답 유효시간·메모·철회/연장을 공동 계약으로 정리하고 구현·왕복 검증한다.
3. 실제 엑셀·CSV 업로드, 열 매핑·행 검토, 안전재고·유효기간·보정·이력, 운영 설정의 실효과를 연결한다.
4. 복수 단골·대표·소식·알림센터·화면 설정을 구현한다. 상품 주문/결제/물류는 기존 범위·정책과 차이가 있으므로 책임 문서에서 기능 범위를 먼저 확정해야 한다. 이번 감사는 그 범위를 변경하지 않았다.
5. 동일한 발표 빌드에서 목업별 체크리스트를 모두 실행한 뒤 최종 완료를 판단한다. 현재처럼 일부 핵심 흐름의 테스트 통과만으로 전 기능 완료라고 표시하지 않는다.

다음 담당자: 제품/개발 담당자. 우선 이 표로 발표 범위 또는 목업 대비 구현 범위를 확정한다. 이번 변경 파일은 이 보고서와 `docs/AI_HANDOFF.md`이며 기존 사용자 변경을 보존했다.
