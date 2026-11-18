# 약사 업무 화면 - 태블릿·응답 선택 UX 개선

작업: 2026-11-17. 사용자 보완 항목2·4, PF12-04/06. 새 패드 OS를 만드는 대신 기존 Flutter 앱에서 가용 공간에 맞춘 업무 화면을 구현했다. 배포·기기 설치는 부모 담당이며 이 작업에서는 수행하지 않았다.

## 바뀐 동작

- 가용 폭1000px 이상이고 글자가 크게 확대되지 않은 경우 업무 요약/통계/업무 약국을 왼쪽에, 문의 필터·목록·응답 카드를 오른쪽에 배치한다. 각 영역을 독립 스크롤할 수 있어 문의 응답 중 약국과 대기 건수의 맥락을 유지한다.
- 좁은 창·모바일·글자2배에서는 익숙한 한 열 화면으로 돌아간다. 기기명이나 방향을 검사하지 않고 LayoutBuilder의 실제 가용 폭과 글자 배율을 사용한다. 레이아웃 전환으로 선택한 응답이나 업무 약국을 초기화하지 않는다.
- 문의 목록은 builder로 지연 생성한다. 카드 상태는 문의 ID와 기존 draft map을 사용한다.
- 품목별 응답은 ‘보유 확인/미보유/상담 가능/확인 필요’와 짧은 설명을 가진 큰 버튼으로 제공한다. 선택한 상태에는 체크 아이콘·강조 배경·굵은 테두리와 접근성 selected 상태를 함께 적용한다.
- 응답 선택 버튼의 최소 높이는64, 전송 버튼은56이다. 큰 글자는 선택 버튼도 한 열로 바뀌며 높이를 늘려 내용을 표시한다. 버튼 글꼴은 현재 앱 TextTheme를 사용한다.
- 현재 품목 인덱스마다 지원되는 상태가 명시적으로 선택되어야 전송 버튼이 열린다. 잘못된 draft 인덱스가 있다는 이유만으로 개수가 맞아 전송 가능해지지 않도록 보완했다.
- 선택 자체는 전송이 아니다. 전체 품목 선택 → 별도 ‘사용자에게 응답 보내기’를 눌러야 기존 권한 재검사와 전송이 실행된다. 자동 전송·전체 품목 자동 선택·재고 추론·자동 답변은 추가하지 않았다.
- 갱신 중 안내는 일정한 문구를 유지하고 아이콘으로만 확인 중 상태를 구분한다. 주기적인 긴 문구 교체로 위쪽 높이가 흔들리는 것을 줄였다.
- 태블릿의 작업 오류는 문의 영역 하단에 표시해 요약 영역 아래로 숨지 않도록 했다.

## 보존한 동작

화면 build 이전의 권한 판단·5초 polling·_action 본문은 작업 전과 같은 것을 비교했다. 부모 검토 요청으로 재고 소속 조회의 finally 가드만 별도로 보완했다: 조회 도중 업무 약국 변경으로 generation이 달라져도 현재 repository가 같으면 checking을 해제하고, 캐시 시각은 null로 두어 다음 poll에서 재검사한다. 오래된 repository 응답은 새 repository의 checking을 덮지 않는다. _inventoryAllowed와 승인된 소속 게이트, 갱신 중 편집/약국 선택 유지, 오래된 조회 무시, 권한 철회 시 자료 제거, 전송 전 권한 재확인을 보존했다. 서버 API·DB·약국 승인·운영 자동 응답 설정·재고 코드·웹·main.dart는 변경하지 않았다.

## 변경 파일

- apps/patient_app/lib/ui/features/pharmacy/views/staff_workspace_screen.dart
- apps/patient_app/lib/ui/features/pharmacy/widgets/staff_inquiry_card.dart
- apps/patient_app/lib/ui/features/pharmacy/widgets/staff_response_choices.dart (신규)
- apps/patient_app/test/staff_tablet_ux_test.dart (신규)
- 이 보고서. AI_HANDOFF에는 진행 범위 한 줄만 추가했고 상세 이력 통합은 부모가 수행한다.

## 검사 결과

최종 관련 **26개 위젯/회귀 테스트 통과**:

```
flutter test test/staff_tablet_ux_test.dart test/staff_workspace_design_test.dart \
  test/staff_workspace_refresh_test.dart test/staff_account_test.dart \
  test/staff_inventory_access_test.dart
```

신규5개는 실제 hit-test 가능한 버튼을 탭하고 다음을 검사한다.

1. 넓은 화면의 두 영역,48 이상 터치 영역, 일부 선택 시 전송 차단, 전체 선택 후에만 명시적 전송.
2. 조회가 지연되는5초 polling 중 선택/업무 약국 폼 사용 가능, 태블릿→모바일 리사이즈 후 선택 유지.
3. 320px와1180px·글자2배·밝은/어두운 테마에서 오버플로 없이 선택·전송 버튼까지 접근.
4. 현재 품목과 맞지 않는 draft 인덱스로 완료 조건을 통과하지 못함.
5. 지연된 재고 소속 조회 중 업무 약국을 변경한 뒤 오래된 결과는 무시하고 다음 poll의 재검사가 정상 수행됨.

소유 Dart3개와 신규 테스트의 개별 dart analyze는 모두 통과했다. 전체 analyze 중 다른 작업자가 수정하던 inquiry_setup_screen.dart의 스타일 info는 해당 작업자/부모에게 전달했으며 여기서 수정하지 않았다. 신규 테스트의 deprecated hasFlag 사용은 현재 SDK의 flagsCollection으로 변경 후 테스트·분석을 재실행했다.

기존 staff_account_test.dart:273의 가입 화면 테스트에서 화면 밖 탭 warning가 출력되었다. 해당 가입 코드는 이 작업에서 수정하지 않았고, 신규 UX 검사는 hitTestable을 확인한 뒤 실제 탭한다. 통합 전체 검사와 이 경고 검토는 부모 담당이다.

## 시각 확인과 한계

별도 임시 위젯 렌더링에서 Pretendard/MaterialIcons를 로드하고1180x900 밝은/어두운 화면의 한글·선택 강조·두 영역을 직접 확인했다. PNG는 /private/tmp/yakri-pharmacist-tablet-light.png 및 /private/tmp/yakri-pharmacist-tablet-dark.png다. 임시 생성 테스트는 제거했으며 앱 코드나 영구 테스트에 렌더링용 파일 쓰기를 남기지 않았다.

이것은 오프스크린 위젯 렌더링이다. 실제 iPad/iPhone·Android 설치, 실제 계정/서버 왕복, 실무 약사 관찰·처리 시간·방해 횟수의 개선 효과는 미검증이다. PF12-06 실제 약사 사용 과제는 완료 처리하지 않는다. 부모의 통합 검사·배포 후 실제 약사에게 태블릿/모바일 양쪽을 보여주고 전후 처리 시간·오입력·알림 방해를 수집해야 한다.

## 설계 참고

- [Apple HIG Layout](https://developer.apple.com/design/human-interface-guidelines/layout.md): 실제 가용 공간과 글자 크기에 맞춘 배치, 일관된 기능·정보 우선순위.
- [Apple HIG Buttons](https://developer.apple.com/design/human-interface-guidelines/buttons.md): 의미가 분명한 버튼과 상태 구분. Flutter의 공통 테마·접근성·버튼 컨트롤에 맞춰 적용했다.

문서 근거는 UI 설계 방향이며 실제 사용성 개선의 실측 근거가 아니다.
