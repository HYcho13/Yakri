# 공개 약국 샘플 변환기

Database Sample pharmacy v2의 합성 재고 CSV를 지점별 YakRi 모의 가져오기 CSV로 변환한다. 한국 약품 매칭·업체 API·자동 재고 반영 도구가 아니다.

## 실행

저장소 루트에서 실행한다. 표준 Python 라이브러리만 필요하다.

```sh
python3 scripts/inventory/convert_database_sample.py \
  --stocks data/samples/external/database_sample_pharmacy_v2/inventory_stocks.csv \
  --medicines data/samples/external/database_sample_pharmacy_v2/medicines.csv \
  --mapping data/samples/mappings/database_sample_v2.demo.json \
  --as-of 2026-11-17T00:00:00Z \
  --acknowledge-synthetic \
  --exclude-expired \
  --output /private/tmp/yakri-public-sample-review
```

출력은 새 폴더에만 쓴다. 이미 존재하면 다른 출력 경로를 지정한다. 원본은 변경하지 않는다. `--exclude-expired`가 없으면 만료 배치 때문에 이번 샘플 변환은 중단된다. 기준시각은 실제 업체 시각이 아니라 명시적으로 지정한 모의 검사 시각이다.

- `branch_<id>.demo.csv`: 지점별 5열 UTF-8 BOM CSV. 한 파일은 한 모의 약국에 대응한다.
- `conversion.json`: 입력 해시·명시적 매핑/단위·시각·지점별 출처·제외 행을 보관한다.
- 같은 지점/제품의 유효 배치만 합산하고, 0을 보존한다. 다른 지점은 합치지 않는다.
- 데모 코드/이름은 `qa-sample-v2-`와 `[모의]`로 구분한다. 원본에 단위가 없어 `개`를 모의 단위로 선언했으며 실제 포장 단위를 의미하지 않는다.
- 유효기간은 재고 기준시각으로 사용하지 않는다. 샘플 수량의 합계는 산술 대조용이며 실제 약국 잔량으로 해석하지 않는다.

## 검증

```sh
python3 -m unittest discover -s scripts/inventory -p 'test_*.py' -v
python3 scripts/inventory/verify_database_sample_local.py \
  data/samples/generated/database_sample_v2_20261117/conversion.json
```

두 번째 검사는 기존 로컬 `supabase_db_backend`와 inventory 마이그레이션이 필요하다. 임의의 원격 DB 주소는 받지 않는다. 7개 별도 합성 사용자/약국의 소속·세션 fixture로 prepare→commit→list, 중복 반영·타약국 접근 차단을 검사하고 트랜잭션을 롤백한다. 실제 GoTrue 로그인이나 브라우저 UI 검사는 이 스크립트에 포함되지 않는다.

[변환 계약](../../contracts/inventory-import.md), [실행 결과·남은 작업](../../docs/reports/PUBLIC_SAMPLE_INVENTORY_IMPORT_2026-11-17.md).
