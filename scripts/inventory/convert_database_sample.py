"""Convert public synthetic pharmacy v2 CSVs into branch-scoped demo imports."""
from __future__ import annotations

import argparse
import csv
from datetime import date, datetime
import hashlib
import io
import json
from pathlib import Path
import re

STOCK_FIELDS = ['id', 'batch_number', 'branch_id', 'expiry_date', 'medicine_id', 'quantity', 'shelf_id']
MEDICINE_FIELDS = ['id', 'category_id', 'dosage_form_id', 'manufacturer_id', 'name', 'packaging_type_id', 'price', 'requires_prescription', 'scientific_name', 'sku', 'strength']
OUT_FIELDS = ['product_code', 'display_name', 'quantity', 'unit', 'as_of']
KO_FIELDS = ['약품코드', '약품명', '재고수량', '단위', '재고기준시각']
MAX_QUANTITY = 1_000_000_000


class ConversionError(ValueError):
    """Input cannot be safely interpreted with the declared demo mapping."""


def read_csv(path: Path, fields: list[str]) -> list[dict[str, str]]:
    raw = path.read_bytes()
    if len(raw) > 1_048_576:
        raise ConversionError('CSV 파일은 1MB 이하여야 합니다.')
    try:
        reader = csv.DictReader(io.StringIO(raw.decode('utf-8-sig')), strict=True)
        if reader.fieldnames != fields:
            raise ConversionError('원본 CSV 열이 예상 형식과 다릅니다. 임의로 매핑하지 않습니다.')
        rows = list(reader)
    except (UnicodeDecodeError, csv.Error) as error:
        raise ConversionError('UTF-8 CSV와 따옴표를 확인해 주세요.') from error
    if not rows or any(None in row or any(v is None for v in row.values()) for row in rows):
        raise ConversionError('빈 파일 또는 열 개수가 맞지 않는 행이 있습니다.')
    return rows


def parse_as_of(value: str) -> datetime:
    try:
        if not re.fullmatch(r'\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d+)?(Z|[+-]\d{2}:\d{2})', value):
            raise ValueError('Timezone missing')
        result = datetime.fromisoformat(value.replace('Z', '+00:00'))
    except ValueError as error:
        raise ConversionError('재고 기준시각은 시간대가 있는 ISO 시각이어야 합니다.') from error
    return result


def integer(value: str, label: str, *, positive: bool = False) -> int:
    if not isinstance(value, str) or not re.fullmatch(r'\d{1,10}', value):
        raise ConversionError(f'{label}: 음수·소수·공백 없는 정수가 필요합니다.')
    result = int(value)
    if result > MAX_QUANTITY or (positive and result == 0):
        raise ConversionError(f'{label}: 허용 범위를 벗어났습니다.')
    return result


def convert(stocks: list[dict[str, str]], medicines: list[dict[str, str]], mapping: dict,
            as_of: str, *, acknowledge_synthetic: bool, exclude_expired: bool = False) -> dict:
    if not isinstance(mapping, dict) or not acknowledge_synthetic or mapping.get('mode') != 'synthetic_fixture_only':
        raise ConversionError('모의 자료·모의 단위임을 명시적으로 확인해야 합니다.')
    stamp = parse_as_of(as_of)
    catalog = {}
    for medicine in medicines:
        code = medicine['id']
        integer(code, 'medicine id', positive=True)
        if code in catalog:
            raise ConversionError('원본 약품 ID가 중복됐습니다.')
        catalog[code] = medicine
    declared = mapping.get('medicines')
    if not isinstance(declared, dict):
        raise ConversionError('제품별 명시적 모의 매핑이 필요합니다.')
    product_codes = set()
    for source_id, target in declared.items():
        if source_id not in catalog or not isinstance(target, dict):
            raise ConversionError('매핑이 원본 약품 목록과 맞지 않습니다.')
        if not all(isinstance(target.get(key), str) for key in ('product_code', 'display_name', 'unit', 'unit_note')):
            raise ConversionError('매핑의 코드·이름·단위·설명은 문자열이어야 합니다.')
        if (not re.fullmatch(r'qa-sample-v2-[0-9]+', target.get('product_code', ''))
                or not target.get('display_name', '').startswith('[모의] ')
                or target.get('unit') != '개' or not target.get('unit_note', '').strip()):
            raise ConversionError('모의 코드·이름·단위 및 단위 설명이 필요합니다.')
        if target['product_code'] in product_codes:
            raise ConversionError('서로 다른 원본 제품을 같은 코드로 연결할 수 없습니다.')
        product_codes.add(target['product_code'])

    groups = {}
    excluded = []
    seen = set()
    batches = set()
    input_quantity = 0
    for number, row in enumerate(stocks, 1):
        stock_id = row['id']
        integer(stock_id, 'stock id', positive=True)
        branch = str(integer(row['branch_id'], 'branch id', positive=True))
        medicine_id = row['medicine_id']
        if stock_id in seen:
            raise ConversionError('같은 재고 행 ID가 중복됐습니다.')
        seen.add(stock_id)
        if medicine_id not in catalog or medicine_id not in declared:
            raise ConversionError(f'데이터 {number}행: 약품 참조 또는 명시적 매핑이 없습니다.')
        batch = (branch, medicine_id, row['batch_number'])
        if not row['batch_number'].strip() or batch in batches:
            raise ConversionError('같은 지점·약품·배치가 중복되거나 배치가 비어 있습니다.')
        batches.add(batch)
        quantity = integer(row['quantity'], f'데이터 {number}행 수량')
        input_quantity += quantity
        try:
            expiry = date.fromisoformat(row['expiry_date'])
        except ValueError as error:
            raise ConversionError('유효기간을 해석할 수 없습니다.') from error
        if expiry < stamp.date():
            excluded.append({'source_row': number, 'stock_id': stock_id, 'branch_id': branch,
                             'medicine_id': medicine_id, 'quantity': quantity,
                             'expiry_date': row['expiry_date'], 'reason': 'expired_at_simulation_date'})
            continue
        target = declared[medicine_id]
        key = (branch, target['product_code'])
        if key not in groups:
            groups[key] = {'branch_id': branch, 'product_code': target['product_code'],
                           'display_name': target['display_name'], 'quantity': 0,
                           'unit': target['unit'], 'as_of': as_of, 'source_stock_ids': []}
        groups[key]['quantity'] += quantity
        groups[key]['source_stock_ids'].append(stock_id)
        if groups[key]['quantity'] > MAX_QUANTITY:
            raise ConversionError('배치 합산 수량이 허용 범위를 초과했습니다.')
    if excluded and not exclude_expired:
        raise ConversionError(f'유효기간이 지난 배치 {len(excluded)}행이 있습니다. 검토 후 --exclude-expired를 명시해야 합니다.')
    branches = {}
    for (branch, _), row in sorted(groups.items(), key=lambda x: (int(x[0][0]), x[0][1])):
        branches.setdefault(branch, []).append(row)
    if not branches:
        raise ConversionError('반영할 유효한 모의 재고가 없습니다.')
    if any(len(rows) > 500 for rows in branches.values()):
        raise ConversionError('지점별 500품목 한도를 초과했습니다.')
    return {'mode': 'synthetic_fixture_only', 'as_of': as_of,
            'as_of_origin': 'explicit_simulation_clock_not_vendor_timestamp',
            'unit_note': '모의 개수 단위이며 실제 포장/낱알 단위 미확인',
            'source_rows': len(stocks), 'source_quantity': input_quantity,
            'output_rows': len(groups), 'output_quantity': sum(v['quantity'] for v in groups.values()),
            'excluded': excluded, 'branches': branches}


def write_result(result: dict, output: Path, sources: dict, mapping: dict) -> None:
    # Validate every byte before creating the destination; originals never change.
    files = {}
    for branch, rows in result['branches'].items():
        stream = io.StringIO(newline='')
        writer = csv.writer(stream)
        writer.writerow(KO_FIELDS)
        writer.writerows([row[field] for field in OUT_FIELDS] for row in rows)
        raw = stream.getvalue().encode('utf-8-sig')
        if len(raw) > 1_048_576:
            raise ConversionError('변환 CSV가 1MB 한도를 초과했습니다.')
        files[f'branch_{branch}.demo.csv'] = raw
    audit = {**result, 'source_sha256': sources, 'declared_mapping': mapping,
             'files': list(files)}
    output.mkdir(parents=True, exist_ok=False)
    try:
        for name, raw in files.items():
            (output / name).write_bytes(raw)
        (output / 'conversion.json').write_text(json.dumps(audit, ensure_ascii=False, indent=2)+'\n')
    except BaseException:
        for path in output.iterdir():
            path.unlink()
        output.rmdir()
        raise


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--stocks', type=Path, required=True)
    parser.add_argument('--medicines', type=Path, required=True)
    parser.add_argument('--mapping', type=Path, required=True)
    parser.add_argument('--as-of', required=True)
    parser.add_argument('--output', type=Path, required=True)
    parser.add_argument('--acknowledge-synthetic', action='store_true')
    parser.add_argument('--exclude-expired', action='store_true')
    args = parser.parse_args()
    try:
        stocks = read_csv(args.stocks, STOCK_FIELDS)
        medicines = read_csv(args.medicines, MEDICINE_FIELDS)
        mapping = json.loads(args.mapping.read_text())
        result = convert(stocks, medicines, mapping, args.as_of,
                         acknowledge_synthetic=args.acknowledge_synthetic,
                         exclude_expired=args.exclude_expired)
        hashes = {p.name: hashlib.sha256(p.read_bytes()).hexdigest()
                  for p in (args.stocks, args.medicines, args.mapping)}
        write_result(result, args.output, hashes, mapping)
    except (ConversionError, ValueError, OSError, KeyError) as error:
        parser.exit(2, f'변환 중단: {error}\n')
    print(f"{len(result['branches'])}개 모의 지점 / {result['output_rows']}품목 / 제외 {len(result['excluded'])}행 -> {args.output}")


if __name__ == '__main__':
    main()
