#!/usr/bin/env python3
"""Normalize public medicine CSV files into the Yakri import contract."""

from __future__ import annotations

import argparse
import csv
import re
import sys
import unicodedata
import zipfile
import xml.etree.ElementTree as ET
from dataclasses import asdict, dataclass
from datetime import datetime
from pathlib import Path
from typing import Iterable, Mapping, Sequence


OUTPUT_FIELDS = (
    "product_code",
    "display_name",
    "ingredient_code",
    "ingredient_name",
    "dosage_form",
    "strength",
    "manufacturer",
    "category",
    "mapping_confidence",
    "data_source",
    "data_source_version",
    "synced_at",
    "discontinued_at",
)

HEADER_ALIASES: Mapping[str, Sequence[str]] = {
    "product_code": ("product_code", "품목기준코드", "제품코드", "약제급여코드", "보험코드"),
    "display_name": ("display_name", "품목명", "제품명", "약품명", "품명"),
    "ingredient_code": ("ingredient_code", "주성분코드"),
    "ingredient_name": ("ingredient_name", "주성분명", "성분명"),
    "dosage_form": ("dosage_form", "제형", "단위"),
    "strength": ("strength", "함량", "규격"),
    "manufacturer": ("manufacturer", "업체명", "제조사명", "제약사"),
    "category": (
        "category",
        "전문일반구분",
        "전문/일반구분",
        "전문의약품구분",
        "전문/일반",
        "전일",
    ),
    "status": ("status", "상태", "허가상태", "유효여부", "비고"),
}

INACTIVE_STATUS_MARKERS = ("취소", "취하", "삭제", "중단", "만료")
INGREDIENT_CODE_TRUST_MODES = ("official-source", "unverified")
XLSX_NAMESPACE = "{http://schemas.openxmlformats.org/spreadsheetml/2006/main}"


class MedicineNormalizationError(ValueError):
    """Raised when source rows cannot be mapped without guessing."""


@dataclass(frozen=True)
class MedicineRecord:
    product_code: str
    display_name: str
    ingredient_code: str
    ingredient_name: str
    dosage_form: str
    strength: str
    manufacturer: str
    category: str
    mapping_confidence: str
    data_source: str
    data_source_version: str
    synced_at: str
    discontinued_at: str


def normalize_text(value: object) -> str:
    text = unicodedata.normalize("NFKC", str(value or ""))
    return " ".join(text.split())


def normalize_code(value: object) -> str:
    return "".join(normalize_text(value).split())


def normalize_category(value: object) -> str:
    category = normalize_text(value).lower()
    if not category:
        return "unknown"
    if category in {"prescription", "etc"} or "전문" in category:
        return "prescription"
    if category in {"non_prescription", "otc"} or "일반" in category:
        return "non_prescription"
    return "unknown"


def validate_length(value: str, field_name: str, maximum: int) -> None:
    if not value or len(value) > maximum:
        raise MedicineNormalizationError(
            f"{field_name}은 1자 이상 {maximum}자 이하여야 합니다."
        )


def validate_synced_at(value: str) -> None:
    try:
        parsed = datetime.fromisoformat(value.replace("Z", "+00:00"))
    except ValueError as error:
        raise MedicineNormalizationError(
            "synced_at은 ISO 8601 형식이어야 합니다."
        ) from error
    if parsed.tzinfo is None:
        raise MedicineNormalizationError("synced_at에는 시간대가 포함되어야 합니다.")


def resolve_headers(fieldnames: Iterable[str] | None) -> dict[str, str]:
    available = {normalize_text(name): name for name in (fieldnames or ())}
    resolved: dict[str, str] = {}
    for target, aliases in HEADER_ALIASES.items():
        for alias in aliases:
            if alias in available:
                resolved[target] = available[alias]
                break

    missing = [key for key in ("product_code", "display_name") if key not in resolved]
    if missing:
        raise MedicineNormalizationError(
            "필수 열을 찾을 수 없습니다: " + ", ".join(missing)
        )
    return resolved


def normalize_rows(
    rows: Iterable[Mapping[str, object]],
    headers: Mapping[str, str],
    *,
    data_source: str,
    data_source_version: str,
    synced_at: str,
    ingredient_code_trust: str,
) -> list[MedicineRecord]:
    source = normalize_text(data_source)
    version = normalize_text(data_source_version)
    validate_length(source, "데이터 출처", 80)
    validate_length(version, "데이터 버전", 80)
    validate_synced_at(synced_at)
    if ingredient_code_trust not in INGREDIENT_CODE_TRUST_MODES:
        raise MedicineNormalizationError(
            "ingredient_code_trust는 official-source 또는 unverified여야 합니다."
        )
    if ingredient_code_trust == "official-source" and "ingredient_code" not in headers:
        raise MedicineNormalizationError(
            "official-source 모드에서는 성분 코드 열이 필요합니다."
        )

    records_by_code: dict[str, MedicineRecord] = {}
    for row_number, row in enumerate(rows, start=2):
        value = lambda key: row.get(headers[key], "") if key in headers else ""
        product_code = normalize_code(value("product_code"))
        display_name = normalize_text(value("display_name"))
        if not product_code or not display_name:
            raise MedicineNormalizationError(
                f"{row_number}행의 제품 코드 또는 제품명이 비어 있습니다."
            )
        if len(product_code) > 40 or len(display_name) > 500:
            raise MedicineNormalizationError(
                f"{row_number}행의 제품 코드 또는 제품명이 허용 길이를 초과했습니다."
            )

        ingredient_code = normalize_code(value("ingredient_code"))
        if len(ingredient_code) > 40:
            raise MedicineNormalizationError(
                f"{row_number}행의 성분 코드가 40자를 초과했습니다."
            )
        status = normalize_text(value("status"))
        discontinued_at = (
            synced_at
            if any(marker in status for marker in INACTIVE_STATUS_MARKERS)
            else ""
        )
        record = MedicineRecord(
            product_code=product_code,
            display_name=display_name,
            ingredient_code=ingredient_code,
            ingredient_name=normalize_text(value("ingredient_name")),
            dosage_form=normalize_text(value("dosage_form")),
            strength=normalize_text(value("strength")),
            manufacturer=normalize_text(value("manufacturer")),
            category=normalize_category(value("category")),
            mapping_confidence=(
                "official"
                if ingredient_code and ingredient_code_trust == "official-source"
                else "unverified"
            ),
            data_source=source,
            data_source_version=version,
            synced_at=synced_at,
            discontinued_at=discontinued_at,
        )

        previous = records_by_code.get(product_code)
        if previous is not None and previous != record:
            raise MedicineNormalizationError(
                f"제품 코드 {product_code}에 서로 다른 행이 중복되어 있습니다."
            )
        records_by_code[product_code] = record

    return sorted(records_by_code.values(), key=lambda item: item.product_code)


def normalize_csv(
    input_path: Path,
    output_path: Path,
    *,
    data_source: str,
    data_source_version: str,
    synced_at: str,
    ingredient_code_trust: str,
) -> int:
    with input_path.open("r", encoding="utf-8-sig", newline="") as source_file:
        reader = csv.DictReader(source_file)
        headers = resolve_headers(reader.fieldnames)
        records = normalize_rows(
            reader,
            headers,
            data_source=data_source,
            data_source_version=data_source_version,
            synced_at=synced_at,
            ingredient_code_trust=ingredient_code_trust,
        )

    output_path.parent.mkdir(parents=True, exist_ok=True)
    with output_path.open("w", encoding="utf-8", newline="") as output_file:
        writer = csv.DictWriter(output_file, fieldnames=OUTPUT_FIELDS)
        writer.writeheader()
        writer.writerows(asdict(record) for record in records)
    return len(records)


def _xlsx_column_index(reference: str) -> int:
    letters = re.match(r"[A-Z]+", reference)
    if letters is None:
        raise MedicineNormalizationError(f"잘못된 XLSX 셀 주소입니다: {reference}")
    index = 0
    for letter in letters.group(0):
        index = index * 26 + ord(letter) - ord("A") + 1
    return index - 1


def _xlsx_shared_strings(archive: zipfile.ZipFile) -> list[str]:
    try:
        root = ET.fromstring(archive.read("xl/sharedStrings.xml"))
    except KeyError:
        return []
    return [
        "".join(node.text or "" for node in item.iter(f"{XLSX_NAMESPACE}t"))
        for item in root
    ]


def read_xlsx_rows(input_path: Path) -> tuple[list[str], list[dict[str, str]]]:
    try:
        with zipfile.ZipFile(input_path) as archive:
            shared_strings = _xlsx_shared_strings(archive)
            with archive.open("xl/worksheets/sheet1.xml") as worksheet:
                parsed_rows: list[list[str]] = []
                for _, row in ET.iterparse(worksheet, events=("end",)):
                    if row.tag != f"{XLSX_NAMESPACE}row":
                        continue
                    values: dict[int, str] = {}
                    for cell in row.findall(f"{XLSX_NAMESPACE}c"):
                        index = _xlsx_column_index(cell.attrib.get("r", ""))
                        value_node = cell.find(f"{XLSX_NAMESPACE}v")
                        value = "" if value_node is None else value_node.text or ""
                        if cell.attrib.get("t") == "s" and value:
                            value = shared_strings[int(value)]
                        elif cell.attrib.get("t") == "inlineStr":
                            value = "".join(
                                node.text or ""
                                for node in cell.iter(f"{XLSX_NAMESPACE}t")
                            )
                        values[index] = value
                    if values:
                        parsed_rows.append(
                            [values.get(index, "") for index in range(max(values) + 1)]
                        )
                    row.clear()
    except (KeyError, zipfile.BadZipFile, ET.ParseError, ValueError) as error:
        raise MedicineNormalizationError("XLSX 첫 번째 시트를 읽을 수 없습니다.") from error

    if not parsed_rows:
        raise MedicineNormalizationError("XLSX 첫 번째 시트가 비어 있습니다.")
    headers = [normalize_text(value) for value in parsed_rows[0]]
    rows = [
        {
            header: values[index] if index < len(values) else ""
            for index, header in enumerate(headers)
        }
        for values in parsed_rows[1:]
    ]
    return headers, rows


def normalize_file(
    input_path: Path,
    output_path: Path,
    *,
    data_source: str,
    data_source_version: str,
    synced_at: str,
    ingredient_code_trust: str,
) -> int:
    if input_path.suffix.lower() != ".xlsx":
        return normalize_csv(
            input_path,
            output_path,
            data_source=data_source,
            data_source_version=data_source_version,
            synced_at=synced_at,
            ingredient_code_trust=ingredient_code_trust,
        )

    fieldnames, rows = read_xlsx_rows(input_path)
    headers = resolve_headers(fieldnames)
    records = normalize_rows(
        rows,
        headers,
        data_source=data_source,
        data_source_version=data_source_version,
        synced_at=synced_at,
        ingredient_code_trust=ingredient_code_trust,
    )
    output_path.parent.mkdir(parents=True, exist_ok=True)
    with output_path.open("w", encoding="utf-8", newline="") as output_file:
        writer = csv.DictWriter(output_file, fieldnames=OUTPUT_FIELDS)
        writer.writeheader()
        writer.writerows(asdict(record) for record in records)
    return len(records)


def parse_args(argv: Sequence[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="식약처·심평원 CSV/XLSX를 Yakri medicines 적재 형식으로 정규화합니다."
    )
    parser.add_argument("input", type=Path, help="UTF-8 CSV 또는 XLSX 원본")
    parser.add_argument("output", type=Path, help="정규화 CSV 출력 경로")
    parser.add_argument("--source", required=True, help="공공데이터 출처 식별자")
    parser.add_argument("--version", required=True, help="원본 데이터 버전")
    parser.add_argument(
        "--synced-at",
        required=True,
        help="시간대를 포함한 ISO 8601 동기화 시각",
    )
    parser.add_argument(
        "--ingredient-code-trust",
        required=True,
        choices=INGREDIENT_CODE_TRUST_MODES,
        help=(
            "성분 코드가 공식 원천에서 직접 온 값인지(official-source), "
            "확인되지 않은 값인지(unverified) 명시"
        ),
    )
    return parser.parse_args(argv)


def main(argv: Sequence[str] | None = None) -> int:
    args = parse_args(argv or sys.argv[1:])
    try:
        count = normalize_file(
            args.input,
            args.output,
            data_source=args.source,
            data_source_version=args.version,
            synced_at=args.synced_at,
            ingredient_code_trust=args.ingredient_code_trust,
        )
    except (OSError, csv.Error, MedicineNormalizationError) as error:
        print(f"오류: {error}", file=sys.stderr)
        return 1
    print(f"정규화 완료: {count}건")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
