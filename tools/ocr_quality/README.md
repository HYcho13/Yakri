# 처방전 OCR 오차 평가·로지스틱 회귀 학습 도구

현재 실제 정답 데이터 **0건**, 실측 인식률 **미측정**, 앱에 활성화된 품질 모델 **없음**.
이 도구는 Python 표준 라이브러리만 사용한다. 기존 Apple Vision/ML Kit OCR 엔진을 재학습하는 도구가 아니다.

## 무엇을 측정하나

- 처방전 단위 정확 일치: 정답 약품명 목록과 OCR 후보 목록을 중복 개수까지 대조. NFC/공백만 정규화하며 함량·제형·대소문자·기호를 지우지 않는다.
- `prescription_exact_accuracy`: 권한/인식 실패까지 포함한 전체 처리 성공률. 순수 OCR 품질과 혼동하지 않는다.
- `recognition_completed_exact_accuracy`: OCR이 예외 없이 완료된 경우의 후보 정확 일치율. 후보 0개도 완료 후 실패로 계산한다.
- 약품명 precision/recall: 잘못 추가된 후보와 누락 후보 구분.
- CER: 정답 약품 영역 텍스트와 OCR 결과의 Levenshtein 편집거리 / 정답 문자 수. 삽입이 많으면 1보다 클 수 있다. 전체 처방전 개인정보 원문은 입력하지 않는다.
- `group_exact_wilson_95`: 같은 처방전의 반복 촬영을 하나의 group으로 묶어 **그룹 내 모든 촬영 성공률**의 Wilson 95% 구간을 계산한다. 사진별 정확도와 지표가 다르다. 독립적·대표적인 처방전 그룹이라는 가정이 필요하며, 일반 사용자 전체의 오차 범위를 보증하지 않는다.
- 예외 건수: timeout/permission/이미지 읽기/인식 실패 등을 별도 집계. 사용자 촬영 취소는 평가 시도에서 제외.
- iOS/Android를 따로 집계. 기기·조명·폰트·촬영 각도별 조건도 수집 계획에서 균형을 맞춘다.

데이터가 비어 있으면 `no_data`와 null을 반환한다. 0% 또는 100%로 표시하지 않는다.

## 데이터 만들기

실제 원본·정답 파일은 저장소 밖의 비공개 폴더에 보관한다(예: `~/.yakri/ocr_quality/`). 업로드나 Git 커밋을 자동 수행하지 않는다. 이용 목적·동의·삭제 기간을 먼저 정하고, 개인정보를 제거한 약품 영역 또는 합성 처방전부터 시작한다.

한 줄 한 JSON인 JSONL을 준비한다. 아래는 **형식 설명용 가상 데이터**이며 실제 정확도 근거가 아니다.

```json
{"sample_id":"anon-001-a","group_id":"rx-001","platform":"ios","status":"ok","truth_names":["가상약정 10mg"],"predicted_names":["가상약정 100mg"],"truth_text":"가상약정 10mg","predicted_text":"가상약정 100mg","features":{"blur_score":45,"contrast":30,"skew_degrees":5,"text_height_px":18,"candidate_count":1}}
```

- `sample_id`: 사진별 익명 식별자. 이름·연락처·원본 경로를 넣지 않는다.
- `group_id`: 동일 처방전의 반복/증강 사진은 반드시 같은 값. 동일 원본 양식의 거의 동일한 복제본도 같은 그룹으로 묶어 누수를 줄인다.
- `truth_names`: 사람이 공식 제품명·함량·제형을 대조해 확정한 OCR 정답. 사용자 검색 선택 결과를 자동 정답으로 쓰지 않는다.
- `predicted_names`: 수정 전 sanitizer의 후보. 실패한 시도는 빈 배열.
- `status`: ok, recognition_error, timeout, permission, unavailable, image_read, invalid_result, cleanup, unexpected.
- 두 text 필드는 CER용 선택 항목이며 동시에 제공한다. 일부만 있으면 CER의 표본 수를 따로 보고한다.
- `features`는 학습 때 필수. **현재 앱에서 자동 추출/수집하지 않는다.** 아래 정의를 고정한 로컬 측정 단계와 데이터가 필요하다.

## 특징 측정 규격

일관된 전처리와 단위를 사용해야 한다. 의미가 다른 점수를 섞으면 학습 결과를 사용할 수 없다.

| 특징 | 예정 측정 규격 | 허용 범위 |
| --- | --- | --- |
| blur_score | 동일 크기의 회색조 약품 영역에서 Laplacian 분산. 클수록 선명한 방향 | 0~1,000,000 |
| contrast | 같은 영역 8비트 회색조 표준편차 | 0~255 |
| skew_degrees | 텍스트 수평선의 회전 각도 | -90~90 |
| text_height_px | 같은 크기 이미지의 OCR 줄 높이 중앙값 | 0~8192 |
| candidate_count | 수정 전 추출 후보 수 | 0~20 |

현재 네이티브 OCR은 줄 문자열을 반환한다. 사진 특징·줄 높이를 내보내는 구현과 수집 UI는 아직 없다. 기기별 confidence 값도 서로 비교할 수 있다고 가정하지 않는다.

## 실행

저장소 루트에서:

```sh
python3 tools/ocr_quality/ocr_quality.py evaluate ~/.yakri/ocr_quality/evaluation.jsonl /private/tmp/yakri-ocr-evaluation.json
python3 tools/ocr_quality/ocr_quality.py train ~/.yakri/ocr_quality/ios-training.jsonl /private/tmp/yakri-ocr-model-draft.json
python3 -m unittest discover -s tools/ocr_quality -v
```

## 회귀 학습 방식과 활성화 조건

- 목표: 약품명을 새로 생성하는 대신 **인식 결과에 수동 확인이 필요한지** 예측.
- 로지스틱 회귀: `p = sigmoid(b + Σ w_i × standardized_feature_i)`.
- L2 정규화·훈련 데이터 기준 표준화. 동일 처방전 group을 훈련/평가에 나눠 넣지 않는다.
- iOS/Android 혼합 학습을 거절한다. 최소 20그룹 및 훈련/평가 각각 성공·오류 두 종류가 필요하다. 이는 도구 실행 최소 조건일 뿐 검증에 충분한 표본 수를 뜻하지 않는다.
- 고정된 그룹 해시로 약 80/20 분할. 평가 데이터로 threshold나 특징을 조정하지 않는다. 향후 튜닝은 별도 검증 세트/그룹 교차검증에서 하고 최종 테스트는 한 번만 사용한다.
- holdout Brier score·log loss·상수 baseline과 오류 탐지 recall(참고 임계값0.5)을 기록. Brier 점수만으로 확률 보정 완료라고 주장하지 않는다.
- 출력 상태는 항상 `offline_draft_not_for_app`. 실제 독립 테스트·확률 보정·플랫폼별 비교·승인 뒤에만 앱 추론 연결을 별도 구현한다.
- 권한 거부·플러그인 미지원 같은 실행 예외는 회귀모델로 고치지 않는다. 명시적 예외 처리로 대응한다.
- Apple Vision/ML Kit 엔진 자체 학습, 약품 자동 교정, 사용자 데이터 자동 수집, 앱 모델 로딩은 이번 범위에 포함되지 않는다.

## 참고

- [로지스틱 회귀](https://scikit-learn.org/stable/modules/linear_model.html#logistic-regression)
- [그룹을 보존하는 평가](https://scikit-learn.org/stable/modules/cross_validation.html#group-k-fold)
- [확률 보정과 평가 한계](https://scikit-learn.org/stable/modules/calibration.html)

합성 테스트는 계산·학습·거절 로직의 회귀 검사이며 실제 처방전 인식률 증거가 아니다.
