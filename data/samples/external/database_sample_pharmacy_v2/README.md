# 공개 약국 재고 예시 CSV

확보일: 2026-11-17. 공개 개발용 합성 데이터 원본이다. 국내 약국 프로그램에서 출력한 파일이나 실제 약국 재고가 아니다.

## 확보 파일

| 파일 | 데이터 행 | 용도 |
|---|---:|---|
| inventory_stocks.csv | 10 | 지점·배치별 재고 구조 및 수량 입력 테스트 |
| medicines.csv | 240 | medicine_id로 연결할 약품 목록·이름/SKU 참조 |

원본 CSV 바이트를 수정하지 않았다. 다운로드 주소·열·행 수·SHA-256은 `source_manifest.json`에 기록했다. 두 파일 모두 게시된 해시와 일치하며, 재고10행의 medicine_id가 약품 목록에 모두 존재하는 것을 확인했다.

## 출처와 재사용 조건

- 데이터 페이지: https://databasesample.com/datasets/pharmacy-sample-database
- 제공자 Dataset Repo 설명: https://databasesample.com/datasets (synthetic sample data로 안내)
- 데이터 페이지 표기: CC0 1.0 Public Domain
- 라이선스: https://creativecommons.org/publicdomain/zero/1.0/
- 원본 재고: https://database-sample-website.s3.eu-north-1.amazonaws.com/datasets/pharmacy-sample-database/v2/csv/inventory_stocks.csv
- 원본 약품: https://database-sample-website.s3.eu-north-1.amazonaws.com/datasets/pharmacy-sample-database/v2/csv/medicines.csv

## YakRi에서 사용할 범위

외부 CSV의 열 식별·배치/지점 구분·연결 관계·수량 파싱과 변환기 개발 자료로 사용할 수 있다. 현재 YakRi 업로드 양식과 열이 다르므로 그대로 업로드할 수 없다.

- medicine_id/SKU는 해당 데이터셋 식별자다. 한국 보험코드·표준코드로 취급하거나 이름으로 임의 매핑하지 않는다.
- quantity에 대한 명시적 수량 단위와 재고 기준시각은 이 재고 파일에 없다. expiry_date는 유효기간이며 as_of로 사용하면 안 된다.
- 한 제품이 지점·배치별 여러 행으로 나뉠 수 있다. 중복 행이라고 삭제하거나 다른 단위를 합산하지 않는다.
- 실제 재고·제품 동일성·국내 프로그램 호환성을 검증하는 근거로 사용할 수 없다.
- 출처 원본은 보존하고, 추후 변환본은 모의 데이터라는 표시와 명시적 매핑·단위·기준시각을 별도로 갖춘 뒤 격리된 QA에서만 사용한다.

운영 DB에는 넣지 않았다. 이 자료만으로 실제 국내 약국 CSV 샘플 확보 과제를 완료 처리하지 않는다.


## 모의 변환 실행

원본은 보존한 채 [명시적 모의 매핑](../../mappings/database_sample_v2.demo.json)과 지정 검사 시각으로 [지점별 변환 결과](../../generated/database_sample_v2_20261117/)를 만들었다. 원본 만료1행 제외를 기록했으며 국내 코드로 연결하지 않았다. [변환기·검증 방법](../../../../scripts/inventory/README.md).
