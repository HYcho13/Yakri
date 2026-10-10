# Yakri 의약품 기준정보 (Medicine Catalog) ETL 가이드

이 디렉터리는 심평원(건강보험심사평가원) 및 식약처(식품의약품안전처)의 공공 의약품 기준데이터를 정규화하여 Yakri 데이터베이스의 `medicines` 테이블에 안전하게 적재하는 도구를 제공합니다.

---

## 1. 개요 및 원칙

- **단일 신뢰 원천**: MVP 기준 **건강보험심사평가원 약제급여목록 및 급여상한금액표**를 1차 기준으로 삼습니다. 2026-09-01 공개용 원본은 22,045행이며, 제품코드와 주성분코드가 전 행에 있습니다.
- **법 준수 기준 적용 (`docs/LEGAL_COMPLIANCE.md`)**:
  - `상한금액`(가격) 정보는 약국 간 가격 비교를 방지하기 위해 DB 적재 대상에서 전면 배제합니다.
  - 앱 내에서 "대체조제 가능" 여부를 자동 판정하거나 보증하지 않으며, 동일 주성분코드(`ingredient_code`)를 기준으로 **"약사 상담 가능"** 안내 용도로만 활용합니다.
  - 임의 추정 매핑을 금지하며 공식 원천의 주성분코드만 `mapping_confidence = 'official'`로 등록합니다.

---

## 2. 심평원(HIRA) 약제급여목록 엑셀 컬럼 매핑 스펙

실제 2026-09-01 공개용 원본의 16개 컬럼과 검증 결과는 [`docs/HIRA_MEDICINE_COLUMN_MAPPING.md`](../../docs/HIRA_MEDICINE_COLUMN_MAPPING.md)에 고정합니다. 특히 원본 헤더는 `제품코드`, `제품명`, `상한금액표 금액`, `전일`이며, `전일`은 값이 `전문` 또는 `일반`인 전문·일반 구분 열입니다.

---

## 3. 실행 방법

### Step 1: 심평원 원본 엑셀 준비
1. [건강보험심사평가원 약제급여목록 공지](https://www.hira.or.kr)에서 최신 월 `약제급여목록 및 급여상한금액표.xlsx`를 다운로드합니다.
2. 내려받은 `.xlsx`를 그대로 입력합니다. 첫 번째 시트를 표준 라이브러리만으로 읽으므로 Excel 수동 변환과 외부 패키지가 필요하지 않습니다.

### Step 2: 정규화 스크립트 실행 (`normalize_medicines.py`)
```bash
python3 scripts/medicine_catalog/normalize_medicines.py \
  scripts/medicine_catalog/data/hira_source_202609.xlsx \
  scripts/medicine_catalog/output/hira_normalized_202609.csv \
  --source "건강보험심사평가원 약제급여목록표" \
  --version "2026-09" \
  --synced-at "2026-09-18T00:00:00+09:00" \
  --ingredient-code-trust official-source
```

### Step 3: 검증 및 적재 실행 (`import_medicines.py`)
Dry-run으로 무결성 검사:
```bash
python3 scripts/medicine_catalog/import_medicines.py \
  scripts/medicine_catalog/output/hira_normalized_202609.csv \
  --dry-run
```

운영 DB 적재 (`PGSERVICE`에 등록한 PostgreSQL 연결 사용):
```bash
python3 scripts/medicine_catalog/import_medicines.py \
  scripts/medicine_catalog/output/hira_normalized_202609.csv
```

---

연결 정보는 PostgreSQL service 파일과 `PGSERVICE` 환경변수로 지정합니다. CLI는 `--db-url`을 지원하지 않습니다. 비밀번호를 명령행에 넣지 마세요.

## 4. 테스트 픽스처
- `scripts/medicine_catalog/fixtures/hira_sample_fixture.csv`: 2026-09-01 공식 원본에서 추출한 7행 검증 픽스처. 내복·주사·외용, 일반·전문, 복합성분, `산정불가`, 비고 값을 포함합니다.
