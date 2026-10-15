#!/usr/bin/env python3
"""Validate two official HIRA snapshots and prepare a reviewed import file."""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import sys
from collections import Counter
from datetime import datetime
from pathlib import Path
from urllib.parse import parse_qs, urlparse
from zoneinfo import ZoneInfo

from scripts.medicine_catalog.import_medicines import inspect_normalized_csv
from scripts.medicine_catalog.normalize_medicines import (
    MedicineNormalizationError,
    normalize_file,
    read_xlsx_rows,
)


HIRA_SOURCE = "건강보험심사평가원 약제급여목록표"
HIRA_HEADERS = (
    "연번", "투여", "분류", "식약분류", "주성분코드 _동일제형",
    "주성분코드", "주성분 개수", "주성분명", "제품코드", "제품명",
    "업체명", "규격", "단위", "상한금액표 금액", "전일", "비고",
)
IMPORTED_COLUMNS = (
    "제품명", "주성분코드", "주성분명", "업체명", "규격", "단위", "전일",
)


class RefreshPreparationError(ValueError):
    """The source is unsafe to import without investigation."""


def validate_notice_url(url: str) -> None:
    parsed = urlparse(url)
    query = parse_qs(parsed.query)
    if (
        parsed.scheme != "https"
        or parsed.hostname not in {"hira.or.kr", "www.hira.or.kr"}
        or parsed.path not in {"/bbsDummyKR.do", "/bbsDummy.do"}
        or query.get("pgmid") != ["HIRAA030014050000"]
        or not re.fullmatch(r"\d+", query.get("brdBltNo", [""])[0])
    ):
        raise RefreshPreparationError("심평원 약제급여목록표 공식 공지 URL이 필요합니다.")


def read_official_snapshot(path: Path) -> dict[str, dict[str, str]]:
    if path.suffix.lower() != ".xlsx":
        raise RefreshPreparationError("심평원 공개용 XLSX 원본을 입력해야 합니다.")
    headers, rows = read_xlsx_rows(path)
    if tuple(headers) != HIRA_HEADERS:
        raise RefreshPreparationError("심평원 원본 16개 열의 이름·순서가 변경되었습니다.")
    if len(rows) < 20_000:
        raise RefreshPreparationError("원본 행이 20,000건 미만입니다. 전체 파일인지 확인하세요.")

    by_code: dict[str, dict[str, str]] = {}
    for number, row in enumerate(rows, start=1):
        code = row["제품코드"].strip()
        if row["연번"].strip() != str(number):
            raise RefreshPreparationError(f"{number}행의 연번이 연속되지 않습니다.")
        if not re.fullmatch(r"\d{9}", code):
            raise RefreshPreparationError(f"{number}행 제품코드가 9자리 숫자가 아닙니다.")
        if not re.fullmatch(r"[A-Za-z0-9]{9}", row["주성분코드"].strip()):
            raise RefreshPreparationError(f"{number}행 주성분코드 형식이 다릅니다.")
        if row["전일"].strip() not in {"전문", "일반"}:
            raise RefreshPreparationError(f"{number}행의 전문·일반 구분이 변경되었습니다.")
        if not row["제품명"].strip() or code in by_code:
            raise RefreshPreparationError(f"{number}행 제품명 공백 또는 중복 코드입니다.")
        by_code[code] = row
    return by_code


def compare_snapshots(
    previous: dict[str, dict[str, str]], current: dict[str, dict[str, str]]
) -> dict[str, object]:
    added = sorted(current.keys() - previous.keys())
    removed = sorted(previous.keys() - current.keys())
    shared = previous.keys() & current.keys()
    changed = sorted(
        code for code in shared
        if any(previous[code][field] != current[code][field] for field in IMPORTED_COLUMNS)
    )
    if len(current) < len(previous) * 0.95 or len(removed) > len(previous) * 0.05:
        raise RefreshPreparationError("기존 품목 대비 감소·제외가 5%를 넘습니다. 원본을 재확인하세요.")
    return {
        "previous_rows": len(previous),
        "current_rows": len(current),
        "added_count": len(added),
        "removed_count": len(removed),
        "changed_nonprice_count": len(changed),
        "added_codes": added,
        "removed_codes": removed,
        "changed_nonprice_codes": changed,
        "changed_fields": dict(Counter(
            field for code in shared for field in IMPORTED_COLUMNS
            if previous[code][field] != current[code][field]
        )),
    }


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def prepare(
    previous_path: Path, current_path: Path, output_dir: Path,
    *, version: str, notice_url: str, download_url: str = "",
) -> dict[str, object]:
    if not re.fullmatch(r"20\d{2}-(0[1-9]|1[0-2])", version):
        raise RefreshPreparationError("버전은 시행월 YYYY-MM 형식이어야 합니다.")
    validate_notice_url(notice_url)
    if download_url:
        parsed_download = urlparse(download_url)
        if parsed_download.scheme != "https" or parsed_download.hostname not in {
            "hira.or.kr", "www.hira.or.kr", "khidi.or.kr", "www.khidi.or.kr"
        }:
            raise RefreshPreparationError("다운로드 URL은 심평원 또는 보건산업진흥원 공식 주소여야 합니다.")
    previous = read_official_snapshot(previous_path)
    current = read_official_snapshot(current_path)
    comparison = compare_snapshots(previous, current)
    output_dir.mkdir(parents=True, exist_ok=True)
    normalized_path = output_dir / f"hira_normalized_{version.replace('-', '')}.csv"
    synced_at = datetime.now(ZoneInfo("Asia/Seoul")).isoformat(timespec="seconds")
    count = normalize_file(
        current_path, normalized_path, data_source=HIRA_SOURCE,
        data_source_version=version, synced_at=synced_at,
        ingredient_code_trust="official-source",
    )
    manifest = inspect_normalized_csv(normalized_path)
    if count != len(current) or manifest.row_count != len(current):
        raise RefreshPreparationError("정규화 결과 행 수가 원본과 다릅니다.")
    report = {
        "status": "review_required",
        "notice_url": notice_url,
        "download_url": download_url,
        "source_version": version,
        "previous_xlsx_sha256": sha256(previous_path),
        "current_xlsx_sha256": sha256(current_path),
        "normalized_csv_sha256": manifest.sha256,
        "synced_at": synced_at,
        **comparison,
    }
    (output_dir / f"hira_review_{version.replace('-', '')}.json").write_text(
        json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    return report


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="심평원 월별 공개용 XLSX 비교·적재 준비")
    parser.add_argument("previous", type=Path)
    parser.add_argument("current", type=Path)
    parser.add_argument("--version", required=True)
    parser.add_argument("--notice-url", required=True)
    parser.add_argument("--download-url", default="", help="공식 첨부 다운로드 URL")
    parser.add_argument("--output-dir", type=Path, default=Path("scripts/medicine_catalog/output"))
    args = parser.parse_args(argv)
    try:
        report = prepare(
            args.previous, args.current, args.output_dir,
            version=args.version, notice_url=args.notice_url,
            download_url=args.download_url,
        )
    except (OSError, MedicineNormalizationError, RefreshPreparationError) as error:
        print(f"오류: {error}", file=sys.stderr)
        return 1
    print(
        f"검토 필요: {report['previous_rows']} → {report['current_rows']}건, "
        f"신규 {report['added_count']}·제외 {report['removed_count']}·" 
        f"가격 외 변경 {report['changed_nonprice_count']}건"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
