# Step 1 앱 재고표 OCR 통합 검증

2026-11-17. 부모 통합 담당자의 요청으로 현재 작업 트리 전체를 재검증했다. 기존 약사 태블릿·사용자 동선·앱 서비스 도움말 변경도 포함한다. Git 커밋·푸시는 수행하지 않았다.

## 구현·저장 경계

- 사진 선택/촬영 → 기존 Apple Vision(iOS)/ML Kit(Android) 온디바이스 채널 → 정규화한 셀 좌표로 같은 기준선의 행을 구성하고 명확한 행만 초안 추출 → 원본 확대와 수정 → 약사 대조 확인 → 기존 CSV 서버 검증 → 별도 최종 반영.
- 코드·이름·정수 수량·단위가 명확히 한 행에 있는 경우만 제안한다. 잘린 코드·단위·기준시각을 추정하거나 표의 입출고 수량으로 현재고를 계산하지 않는다. 원자료 기준시각은 사용자가 시간대와 함께 명시한다. 촬영 당시 약국 ID를 검증 시 다시 대조해, 초안 확인 중 소속·선택이 바뀌면 다른 약국에 반영하지 않고 재인식을 요청한다.
- 원본 이미지는 기기 내 일시 메모리에서만 표시하며, 초안 종료 시 이미지 캐시를 제거한다. 카메라 캐시와 소유한 OCR 복사본은 정리하고 갤러리 원본은 보존한다. 이미지·OCR 원문은 서버에 전송하지 않는다.
- 검증에 보내는 것은 확인한5개 재고 필드뿐이다. 현재 저장 출처는 기존 `csv` 계약이며 OCR 확정 초안을 CSV로 변환한 것이다. 별도 OCR 신뢰도나 실제 약국 재고 인증을 의미하지 않는다.

## 실제 실행 결과

| 검사 | 결과 | 근거 |
|---|---|---|
| OCR 관련·기존 재고 검사 | 35개 통과(좌표 채널·기존 처방전 sanitizer 포함) | `/private/tmp/yakri-step1-native-geometry-tests.log` |
| 최종 전체 Flutter 검사 | 389개 통과 | `/private/tmp/yakri-step1-final-flutter-tests.log` |
| 최종 Flutter 정적 분석 | 문제 없음 | `/private/tmp/yakri-step1-final-flutter-analyze.log` |
| 포맷 | 수정 Dart 파일 포맷 완료 | `dart format` |
| iOS simulator debug 빌드 | 인증 설정 포함 build24 성공 | `/private/tmp/yakri-step1-final-ios-build.log` |
| D2 설치·실행 | 설치 앱 Info.plist 버전24, PID11770 및 로그인 화면 확인 | [실행 화면](../../output/qa/INVENTORY_APP_OCR_D2_BUILD24_20261117.png) |

D2는 iPhone18 Pro / iOS27.0 **시뮬레이터** `90702C37-ABCF-4D77-B4DF-65E1AE024B0A`다. 번들은 `kr.ac.daelim.yakri.yakriPatient`. 실행 명령은 `flutter build ios --simulator --debug --build-number=24 --dart-define-from-file=.env.auth.json`; 인증 설정 내용은 출력·문서화하지 않았다. 실물 iPhone·스토어 배포가 아니다. 빌드에서 기존 CocoaPods→Swift Package Manager 전환 안내가 나왔지만 빌드는 통과했으며 플랫폼 설정은 변경하지 않았다.

새 검사는 원본 보존/카메라 캐시·임시 복사본 정리, 원본 확대와 닫기 후 이미지 캐시 제거, 수정 시 대조 체크 해제, 불완전한 초안 차단, 취소 시 서버 미호출, 미리보기/최종 반영 분리, 320px·확대 글자와 문서 선택기 일시정지/복귀, 초안 검토 중 약국 변경 시 서버 미호출을 포함한다. 주입한 OCR 결과와 로컬 임시파일을 사용한 테스트이며 실제 카메라 OCR 인식률 시험은 아니다.

## 공개 인쇄 예시의 macOS Vision 보조 검사

부모가 [Inventorily 공개 예시](https://www.inventorily.net/pharmacy-inventory-template)의 표 값을 바꾸지 않고 로컬 인쇄 이미지로 렌더링한 자료와, 별도의 합성 대조 이미지를 사용했다. 실제 국내 약국 출력물·원본 업체 내보내기 파일이 아니다. 출처와 결측 필드는 [source manifest](../../data/samples/printed_inventory_20261117/source_manifest.json)에 기록되어 있다.

한국어/영어·accurate·revision3 설정의 macOS Apple Vision 실행 도구를 실제 실행했다. 최초 보조 검사는 언어 보정을 켠 상태이며, 아래 후속 재고 전용 검사에서는 코드 오인 보정을 줄이기 위해 언어 보정을 끈다. 기존 처방전 인식의 설정과 동작은 변경하지 않았다. 최초 제한 환경의 Vision 오류와 달리 권한을 허용한 실행은 성공했다.

| 이미지 | Vision 텍스트 영역 | 기대 셀 문자열 존재 검사 | 관찰 |
|---|---:|---:|---|
| 공개 예시 인쇄 이미지 | 26개 | 16/18 | `PH-OTC-001`을 `PH-OTG-001`로 읽음. `Aisle OTC-1`도 일치하지 않음 |
| 합성 재고 대조 이미지 | 14개 | 7/8 | `QA-PRINT-002`를 `QA PRINT-002`로 읽음 |

이는 **두 렌더링 이미지의 기대 문자열 존재 검사**다. 표 행 매칭 정확도·실제 약국 OCR 정확도·학습 결과·iOS 기기 성능으로 해석하지 않는다. Vision은 셀들을 따로 반환했으며 이 결과를 행·수량에 임의로 재조합하지 않았다. 공개 예시에는 원단위·재고기준시각·국내 기준정보 코드가 없으므로 검토 없이 반영할 수 없다. 이 오류가 수정·서버 검증·최종 반영을 분리해야 하는 근거다.

근거: [public Vision 출력](../../data/samples/printed_inventory_20261117/vision_public_template.json), [합성 Vision 출력](../../data/samples/printed_inventory_20261117/vision_synthetic_stock.json), [요약 지표](../../data/samples/printed_inventory_20261117/vision_metrics.json), 실행 도구 `scripts/inventory/recognize_stock_vision.swift`. 웹 Tesseract 검사는 별도 엔진 결과이며 합산하지 않는다.

## 남은 검증

- 실물 iOS/Android의 사진 선택·카메라 권한·촬영 이미지 왜곡·native OCR 인식 결과와 약사의 실제 수정 작업.
- 승인 담당자가 전체 앱 진입 경로에서 OCR 초안→운영 서버 검증→최종 반영·재조회를 수행하는 E2E.
- 실제 국내 프로그램의 허가된 현재고 자료, 공식 코드·단위 대응과 실물 대조, 업체 계약에 따른 읽기 전용 API.
- 실제 약사의 처리 시간·작업 부담. 구현·자동 테스트·로그인 화면 확인만으로 효과 검증 완료라 하지 않는다.


## 실제 셀 좌표로 행 복원 보완

최초 Vision 결과가 셀을 열별로 반환해 단순 줄 파서로는 입력 보조가 되지 않는 문제를 확인하고, 재고 전용 `recognizeInventoryBlocks` native 메서드를 추가했다. 원래 `recognizeLines` 처방전 경로는 그대로 유지한다.

- iOS: Vision 셀 경계의 좌하단 원점을 좌상단 원점으로 바꿔 정규화 좌표를 반환. 재고 경로만 language correction을 끈다.
- Android: ML Kit의 line bounding box를 회전된 이미지 크기에 맞춰 정규화한다. 실제 Android 네이티브 컴파일/기기 실행은 아래 제한 참고.
- Dart: `{text,left,top,width,height}`를 최대2000개·원문10만 자로 제한하고 범위 밖 좌표를 거부. 같은 기준선·수직 겹침이 충분한 셀만 좌→우로 조합한다. 둘 이상의 행에 걸치거나 수평으로 겹친 셀은 안전하게 제외한다. 인접 행을 연결하는 연쇄 군집화나 열 의미 추정은 하지 않는다.
- 구형 native 채널은 기존 문자열 메서드로 폴백한다. 새로운 native 기능이 설치되지 않아도 추정에 의한 표 재구성은 하지 않는다.

재고 전용 설정으로 **실제 macOS Vision 재실행 → 실제 좌표 → 배포 소스와 같은 Dart 조합·파서**를 실행했다.

| 자료 | 기대 문자열 존재 | 안전하게 구성한 초안 | 결과 |
|---|---:|---:|---|
| 공개 예시 | 17/18 | 0행 | 여전히 `PH-OTC-001` 코드 오인이 있으며, 단위·기준시각·국내 코드가 없어 자동 입력·반영하지 않음 |
| 합성 표 | 8/8 | 2행 | `QA-PRINT-001 / Synthetic stock item A / 12 / tablets`, `QA-PRINT-002 / Synthetic stock item B / 0 / capsules` 정확히 구성. 기준시각은 빈 값 유지 |

합성2행의 조합 성공은 공개 표의 국내 약품 매핑·실제 재고 정확도를 뜻하지 않는다. 영어 단위를 원자료 그대로 보존한 초안이며, 운영 서버의 허용 단위·제품 코드 검증을 통과했다고 주장하지 않는다.

근거: [최종 native 조합 결과](../../data/samples/printed_inventory_20261117/native_geometry_metrics.json), [공개 좌표](../../data/samples/printed_inventory_20261117/vision_public_template_geometry.json), [합성 좌표](../../data/samples/printed_inventory_20261117/vision_synthetic_stock_geometry.json). 재현: `scripts/inventory/recognize_stock_vision.swift`, `scripts/inventory/evaluate_native_stock_geometry.dart`. 회귀: `inventory_ocr_geometry_test.dart`가 실제 저장된 합성 좌표를 사용한다.

Android `assembleDebug`는 최초 실행에서2분 이상 추가 출력 없이 대기해 해당 빌드 클라이언트만 종료했다. 컴파일 실패 원인을 단정하지 않으며 **Android native 빌드·실기기 검증은 미확인**이다. iOS simulator는 이후 약국 ID 경계 보완까지 포함해 build24를 다시 빌드·설치했다. 같은 번호의 초기 설치본을 최종 native 경계 검증 근거로 쓰지 않는다.
