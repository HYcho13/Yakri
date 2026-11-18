# Step 1 인쇄 재고표 OCR·서비스 안내 보완

2026-11-17. PF12-03/NEXT-26 후속. 기존 CSV 가져오기·서버 제품 검증·명시적 확정
흐름에 인쇄 재고표 초안을 연결했다. 실제 약국 재고 접근 및 업체 계약 완료를
뜻하지 않는다.

## 구현한 동작

- 승인된 소속 약국의 재고 관리에서 JPG·PNG 재고표 선택 → 브라우저 OCR → 수정
  가능한 초안 → 원본 대조 확인 → 기존 CSV 서버 검증 → 별도 ‘확인한 재고
  반영’으로 저장한다.
- 약품코드·전체 품명·수량·단위·기준시각의 5개 열만 기존 서버로 전송한다.
  이미지·OCR 전체 원문은 업로드하지 않는다. 서버의 정확 제품코드/품명 대조·소속
  권한·중복 확정 방지 등은 유지한다. 저장 출처는 **OCR 초안을 사람이 확인해
  변환한 CSV 기록**이다.
- 기준시각·누락 단위·코드 매핑·포장 환산·입고로부터 현재 잔량을 추정하지 않는다.
  불명확한 표는 직접 입력으로 보완한다. 확인한 뒤 수정하면 확인 체크가 풀리며
  기존 미리보기도 무효화된다.
- 원본 사진을 object URL로 임시 표시해 대조할 수 있다. 교체·초안 삭제·취소·화면
  숨김·언마운트 시 URL 및 OCR 작업을 정리한다. 인식 진행률·취소·오류·재선택·직접
  행 추가/삭제를 제공한다.
- JPG/PNG 최대10MB, 디코딩 후 100px 이상·2천만 화소 이하 검사. OCR 90초 제한.
  PDF 직접 입력은 미지원이며 페이지를 이미지로 변환한 뒤 이용한다.
- Tesseract.js/core7.0.0, 공식 사전 학습 kor+eng best_int 모델을 사용한다. 추가
  학습은 하지 않았다. worker·WASM·모델은 같은 YakRi 출처에서 필요 시 내려받으며
  외부 OCR API나 CDN에 이미지를 보내지 않는다. 생성 자산 약54MB 중 사용자 환경에
  맞는 core 하나와 두 언어 모델만 요청한다. 라이선스/출처 고지는
  `public/ocr/NOTICE.txt`와 LICENSE 파일에 있다.
- 웹 도움말은 기기 내 규칙으로 서비스 이용 질문을 FAQ에 연결한다.
  개인·의료·실시간 상태 질문은 제한 안내로 돌리고 원문을 대화에 남기지 않는다.
  LLM·현재 재고 조회·개인 문의 조회를 제공하지 않는다. 재고 FAQ에 OCR 수정·검증
  및 누락 필드 직접 입력 안내를 추가했다. 닫힐 때 포커스/스크롤 복원을 layout
  effect에서 수행해 DOM 제거 직후의 복원 경합도 보완했다.

## 인터넷 예시의 출처와 평가 자료

[Inventorily 공개 약국 재고 예시](https://www.inventorily.net/pharmacy-inventory-template)의
표3행을 **값을 바꾸지 않고 로컬 인쇄용 PDF/PNG로 다시 렌더링**했다. 업체의 원본
출력 PDF·국내 약국 반출 자료가 아니다. 포장용 봉투·기기 등도 포함되어 있으며
실제 약국 재고를 뜻하지 않는다. 원문 URL·조회일·HTML 해시·누락 필드는
[출처 manifest](../../data/samples/printed_inventory_20261117/source_manifest.json)에
기록했다.

- 공개 예시:
  [인쇄 이미지](../../data/samples/printed_inventory_20261117/public_template_print.png),
  [읽은 텍스트](../../data/samples/printed_inventory_20261117/public_template_print.ocr.txt).
- 별도 합성 양성 대조군:
  [인쇄 이미지](../../data/samples/printed_inventory_20261117/synthetic_stock_print.png),
  [읽은 텍스트](../../data/samples/printed_inventory_20261117/synthetic_stock_print.ocr.txt).
  `QA-PRINT-001/002`, 합성 품명·수량12/0·단위tablets/capsules를 명시했다. 실제
  의약품·실재고 코드가 아니다.

## 실제 실행 결과

동일한 사전 학습 모델과 `PSM.AUTO`/공백 보존 설정으로 Node worker를 실행하고,
별도 임시 프로필의 Chrome157 headless에서도 **실제 브라우저 Worker·WASM·로컬
언어 모델 로드·이미지 인식**을 수행했다. 브라우저는 동일 출처의 엔진/모델과
공개·합성 PNG만 요청했다. 로그인 앱 UI나 운영 서버 재고 확정 검사가 아니다.

| 자료           | 기대 셀 문자열 포함 |                          파서 초안 | 검토 없이 반영 가능 여부                 |
| -------------- | ------------------: | ---------------------------------: | ---------------------------------------- |
| 공개 표3행     |               18/18 |                                0행 | 불가: 단위·기준시각·국내 제품코드가 없음 |
| 합성 대조군2행 |                 8/8 | 2행, 코드·품명·수량·단위 정확 일치 | 불가: 기준시각은 빈칸 유지               |

‘18/18’은 정해진 셀 문자열이 인식 텍스트에 포함되었는지 검사한 값이다. CER/WER,
표 구조 정확도, 실제 촬영 인식률, 국내 약품 매핑 성능 또는 학습 결과 수치가
아니다. 깨끗하게 렌더링한 2개 예시의 제한된 검증이며 번짐·조명·기울기·손글씨
검증을 대체하지 않는다.

근거 및 재현:

- [Node 실행 지표](../../data/samples/printed_inventory_20261117/web_ocr_metrics.json)
- [실제 브라우저 Worker 출력·요청 자산](../../data/samples/printed_inventory_20261117/browser_ocr_runtime.json)
- `node apps/pharmacy_portal/scripts/verify-printed-inventory-ocr.mjs` (현재
  Node26; TypeScript stripping API 사용)
- `node apps/pharmacy_portal/scripts/verify-printed-inventory-browser.mjs`
  (macOS 설치 Chrome, 격리 임시 프로필/로컬 HTTP 서버; 사용자 브라우저와 계정
  사용 안 함)

## 확인한 OCR 초안의 로컬 서버 왕복

[별도 로컬 Auth/PostgREST 검증 결과](../../output/qa/inventory_ocr_rpc_20261117.json)에서
원본 OCR·누락 기준시각 자료의 거부, 검토한 합성2행의 미리보기 시 재고0건 유지,
명시적 확정 후2품목 조회, 동일 자료 재확정 시0품목/버전 불변, 타약국403 및
fixture 정리를 확인했다. 검토자가 합성 코드를 로컬 fixture 제품으로 명시적으로
대조하고 tablets/capsules를 정/캡슐로 입력했으며 기준시각도 직접 제공했다. 자동
제품 동일성 추론·운영 실재고·앱/브라우저 전체 E2E 검사가 아니다. 원문 OCR은
변경하지 않았다.

## 자동 검사 및 배포

- 공유 트리 기준 웹 전체 **247개/40파일** 테스트 통과. OCR
  관련15개(파서7/UI5/엔진3)와 실제 OCR 출력 회귀를 포함한다.
- TypeScript 포함 프로덕션 빌드, Deno 포맷 및 변경 파일 diff 검사 통과. 별도
  lint 스크립트는 현재 package.json에 없다.
- 운영 루트 HTML이 새 JS를 가리키는지 확인했고 JS·SW60·OCR Worker·선택 core
  JS/WASM·kor/eng 모델7개 경로를 실제 GET하여 로컬 빌드와 SHA-256 일치를
  확인했다. JS/WASM MIME도 각각 application/javascript·application/wasm으로
  확인하여 SPA HTML 대체 응답이 아님을 검증했다.
  [배포 자산 검증](../../output/qa/inventory_step1_web_deploy_20261117.json).
- `VITE_ENABLE_INVENTORY_MYSQL_DEMO=false`로 빌드하여 기존 Cloudflare 프로젝트에
  배포: [b5a980f3](https://b5a980f3.yakri-demo.pages.dev),
  [운영 주소](https://yakri-demo.pages.dev), SW60. Git 커밋·푸시는 하지 않았다.

## 완료 경계 및 남은 조건

CSV·OCR 초안·검토·서버 검증·확정이라는 **Step 1 소프트웨어 흐름**을 구현했다.
실제 국내 약국 프로그램의 허가된 현재고 CSV20~50행 확보, 업체/버전별 공식
코드·단위 매핑, 공급업체 읽기 API 계약·인증키·HTTPS 연결은 외부 조건이 필요하다.
자동으로 지원 업체라고 표시하거나 실재고로 등록하지 않았다.

실제 약사의 자료 준비/조작 시간·정정률·업무 부담, 국내 인쇄물·촬영 왜곡 OCR
정확도, 인증된 운영 앱/웹에서 최종 확정 후 재조회, Safari 및 실물 iOS/Android
파일 선택·카메라 QA는 후속 검증이다. 모의/공개 자료와 실제 약국 연결을 구분한다.
기존 문의 자동응답·약국 승인 상태·환자 대상 실시간 재고 보증은 변경하지 않았다.


## 읽기 API 경계·운영 함수 보완

외부 연결은 서버가 설정한 HTTPS 호스트·약국 식별자에만 제한하고, 응답의 약국 ID·출처·5개 필드·수량/시각·1MB/500행 제한과 6초 시간 제한을 검증한다. 리다이렉트와 사설 DNS 목적지를 거부하고 자료 수신 후 권한을 다시 확인한다. DNS 재바인딩의 최종 방어는 통제된 운영 DNS/게이트웨이와 egress 정책이 필요하다. Deno20개·Node 실제 루프백 HTTP2개 검사 통과.

기존 운영 `inventory-source`를 **v2 ACTIVE**로 배포했고 인증 없는 요청401, 잘못된 합성 토큰403을 확인했다. `verify_jwt=false`는 기존과 같으며 함수 내부 `getUser` 및 소속 RPC 검증을 수행한다. 업체 URL·키·약국 매핑·허용 호스트 설정은 새로 넣지 않았다. 유효 담당자 세션의 미설정503은 이번에 재검사하지 않았다. 현재 Edge는 여전히 `mysql_demo`만 받으며 공통 `vendor_api` 어댑터 준비를 실제 업체 연동으로 표시하지 않는다. 업체 연결은 계약·출처 구분 마이그레이션·HTTPS 호스팅·서버 비밀키가 갖춰진 뒤 별도 활성화한다.


## 앱 표 행 복원과 실제 Vision 후속 검사

실제 macOS Vision 실행에서 표 셀이 열 순서로 나뉘고 코드에 C/G·하이픈/공백 오류가 생기는 것을 확인했다. 처방전 기존 메서드는 유지하고 재고 전용 네이티브 박스 메서드를 추가했다. iOS 재고 인식만 언어 자동 보정을 끄고, iOS/Android의 정규화된 위치 정보를 Dart에서 같은 기준선의 명확한 셀에 한해 가로 순서로 묶는다. 겹침·모호한 행·범위 밖 좌표·2,000개/10만 자 초과는 거부한다. 코드를 보정하거나 단위를 추론하지 않는다.

실제 Vision 박스와 운영 Dart 그룹/파서를 연결한 결과 합성 재고표의 2행이 코드·품명·12/0 수량·단위까지 정확하게 추출됐다. 기준시각은 비어 있어 여전히 확인 없이 반영할 수 없다. 공개 다열 표는 단위·국내 코드·시각이 없어 0행으로 남으며, 코드 오인도 존재한다. **macOS Vision 실행이며 실제 iPhone 카메라/Android ML Kit 정확도 또는 추가 학습 결과가 아니다.**

근거: [네이티브 좌표 기반 검사](../../data/samples/printed_inventory_20261117/native_geometry_metrics.json), [앱 최종 검증 기록](INVENTORY_APP_OCR_VERIFICATION_2026-11-17.md). 앱에서는 OCR 시작 약국을 고정해, 검토 중 소속/선택 약국이 바뀐 초안이 다른 약국으로 넘어가지 않도록 저장소 호출 전에 차단한다.


최종 앱 상태: 변경 약국 차단 보호를 포함해 Flutter389개·정적 분석·iOS 시뮬레이터 debug24 빌드 통과. D2의 설치 버전24·PID11770·로그인 화면을 확인했다. 관련35개 검사도 통과했다. 실제 iPhone 릴리즈가 아니며, Android 첫 빌드는 진행 정체로 중단해 성공 미확인이다. 상세 근거는 위 앱 최종 검증 기록을 따른다. Git 커밋·푸시는 하지 않았다.
