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

## 5. 14일마다 수동 갱신

담당자는 마지막 확인일로부터 **14일마다** [심평원 약제급여목록표 공지](https://www.hira.or.kr/bbsDummy.do?pgmid=HIRAA030014050000)를 확인합니다. GitHub Actions나 DB Cron은 실행하지 않습니다. 원본 게시 주기는 월별이므로, 새 공개용 전체 XLSX가 없으면 DB를 다시 쓰지 않고 확인일·원본 버전·다음 확인일만 인계 문서에 기록합니다. 새 약이 출시되더라도 **급여목록에 아직 등재되지 않았다면 이 데이터에 나타나지 않습니다**. 이 경로는 허가 의약품 전체 또는 실시간 출시 목록이 아닙니다.

1. 최신 **공개용(비인가자)** 전체 XLSX와 직전 적재 때 사용한 XLSX를 `scripts/medicine_catalog/data/`에 보관합니다. HIRA 공지 URL과 파일명·시행월을 확인합니다. 이 폴더는 Git에서 제외됩니다. 심평원 접속이 안 되면 [한국보건산업진흥원의 원문 출처가 명시된 재게시](https://www.khidi.or.kr/board?menuId=MENU01850)를 이용할 수 있으나, 원문 링크·첨부 이름과 시행월이 일치하는지 확인하고 재게시 경로를 기록합니다. API 발급이나 유료 계약은 사용하지 않습니다.
2. 다음 명령으로 원본 스키마·제품코드·성분코드·전문/일반 구분·전체 행 수를 검증하고, 새 정규화 CSV와 차이 보고서를 생성합니다. 공지 URL에는 실제 최신 글의 `brdBltNo`를 사용합니다.

   ```bash
   python3 -m scripts.medicine_catalog.prepare_manual_refresh \
     scripts/medicine_catalog/data/hira_이전시행월.xlsx \
     scripts/medicine_catalog/data/hira_이번시행월.xlsx \
     --version YYYY-MM \
     --notice-url 'https://www.hira.or.kr/bbsDummyKR.do?pgmid=HIRAA030014050000&brdScnBltNo=4&brdBltNo=최신글번호' \
     --download-url '실제_공식_첨부_다운로드_URL'
   ```

3. `scripts/medicine_catalog/output/hira_review_YYYYMM.json`의 신규·제외·가격 외 변경 품목과 원본 SHA-256을 검토합니다. 특히 제외는 **급여목록에서 빠졌다는 뜻**이며 품목 허가 취소·판매 중단으로 단정하지 않습니다. 예상치 못한 대량 감소, 헤더 변경, 원본 다운로드 실패가 있으면 적재하지 않습니다. 정규화 CSV에는 가격 열이 없습니다.
4. 검토가 끝나면 기존 `import_medicines.py`의 `--dry-run`을 먼저 실행하고, 승인된 운영 DB 연결의 `PGSERVICE`와 제한 권한 `PGPASSFILE`을 준비해 `--full-snapshot`으로 적재합니다. 이 옵션은 같은 출처의 이전 검색 품목 중 새 전체 목록에 없는 코드만 검색에서 제외합니다. DB 접속 정보와 원본 XLSX는 Git에 올리지 않습니다.

   ```bash
   python3 scripts/medicine_catalog/import_medicines.py \
     scripts/medicine_catalog/output/hira_normalized_YYYYMM.csv --dry-run
   python3 scripts/medicine_catalog/import_medicines.py \
     scripts/medicine_catalog/output/hira_normalized_YYYYMM.csv --full-snapshot
   ```

5. 적재 후 `select data_source_version, count(*), count(*) filter (where discontinued_at is null) from public.medicines group by data_source_version;`와 신규 코드의 `search_medicines` 검색을 읽기 전용으로 확인합니다. `docs/AI_HANDOFF.md`에 확인일·공지 URL·시행월·SHA-256·신규/제외/변경 수·DB 검증 결과·다음 확인일을 기록합니다. 앱 화면의 실제 검색은 별도로 확인합니다.

2026-10-15 적용 결과: HIRA [2026-10-01 공지](https://www.hira.or.kr/bbsDummyKR.do?pgmid=HIRAA030014050000&brdScnBltNo=4&brdBltNo=1710&pageIndex=1&pageIndex2=1)의 [공개용 재게시 첨부](https://www.khidi.or.kr/board/view?linkId=48950721&menuId=MENU01850)를 9월 원본과 비교해 22,045→22,062행, 신규 26·목록 제외 9·가격 외 변경 9건을 확인했습니다. 9월 원본 SHA-256은 기존 매핑 문서와 일치합니다. 10월 원본 SHA-256은 `e23ea664c8d397d710c1ff22cdf9a557f3c401da6a621a307e622e2fdd170d64`이며, 원본 두 파일은 Git 제외 경로 `data/hira_202609.xlsx`·`data/hira_202610.xlsx`에 보관했습니다. 이번에는 로컬 `PGSERVICE`가 없어 Supabase 관리 연결의 단일 트랜잭션으로 검토한 변경분을 반영했습니다. 운영 DB는 총 22,071행(활성 22,062·목록 제외 9), 전 행 버전 `2026-10`을 읽기 전용 조회로 확인했고 신규 제품 검색 RPC도 확인했습니다. **앱 화면에서의 검색은 별도 QA입니다.** 다음 확인 목표일은 2026-10-29입니다.
