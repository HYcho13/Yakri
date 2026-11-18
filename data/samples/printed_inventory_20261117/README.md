# 인쇄 재고표 OCR 검증 자료

- `public_template_print.png` / `.pdf`: Inventorily의 공개 예시 3행을 값 변경 없이 로컬에서 인쇄용으로 렌더링. 업체 원본 출력물·국내 약국 자료가 아니다. 원본 URL과 누락 필드는 `source_manifest.json` 참고.
- `synthetic_stock_print.png` / `.pdf`: 가상 코드·품명·수량 12/0의 별도 양성 대조군. 실제 약품·재고가 아니다. 운영 서버에서 이 가상 코드를 받아들이는 것이 정상 동작이 아니다.
- `*.ocr.txt`, `web_ocr_metrics.json`: 사전 학습 Tesseract 모델의 실제 Node 실행.
- `browser_ocr_runtime.json`: 격리 Chrome에서 실제 Worker/WASM 실행.
- `vision_*.json`: macOS Vision 실행. 초기 언어 자동 보정 결과와 재고 전용 좌표 결과를 구분한다.
- `native_geometry_metrics.json`: Vision 좌표를 실제 앱 Dart 행 복원·초안 파서에 넣은 결과. iPhone 카메라·Android ML Kit 성능이나 추가 학습 결과가 아니다.

두 자료 모두 재고 기준시각을 자동 생성하지 않는다. 약사는 원자료와 대조하고 누락 항목을 입력해야 하며, 정확한 활성 제품코드·전체 품명·소속 권한을 서버가 검증한 후 별도 확정한다. PDF 직접 입력은 지원하지 않으므로 OCR에는 PNG를 사용한다.

미리보기 이후 로컬 실제 Auth/RPC 검증과 명시적 가상 제품 매핑은 `output/qa/inventory_ocr_rpc_20261117.json`, 전체 결과는 `docs/reports/INVENTORY_STEP1_OCR_CHATBOT_2026-11-17.md` 참고.
