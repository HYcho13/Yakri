#!/usr/bin/env python3
"""Fetch the HIRA pharmacy directory (전국 약국 기본 현황) and normalize it into a CSV
matching public.pharmacies. Read-only against the public data.go.kr API; writes only
a local CSV file, never touches the Supabase project.
"""
from __future__ import annotations

import argparse
import csv
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET
from dataclasses import dataclass
from datetime import datetime, timezone

API_URL = "https://apis.data.go.kr/B551182/pharmacyInfoService/getParmacyBasisList"
CSV_COLUMNS = [
    "source_pharmacy_id",
    "display_name",
    "address",
    "phone_number",
    "longitude",
    "latitude",
    "data_source",
    "data_source_version",
    "synced_at",
]


@dataclass(frozen=True)
class PharmacyRow:
    source_pharmacy_id: str
    display_name: str
    address: str
    phone_number: str | None
    longitude: float
    latitude: float


class FetchError(Exception):
    pass


def fetch_page(service_key: str, page_no: int, num_of_rows: int) -> bytes:
    params = {"ServiceKey": service_key, "pageNo": page_no, "numOfRows": num_of_rows}
    url = API_URL + "?" + urllib.parse.urlencode(params)
    try:
        with urllib.request.urlopen(url, timeout=30) as response:
            return response.read()
    except urllib.error.URLError as exc:
        raise FetchError(f"page {page_no} request failed: {exc}") from exc


def parse_page(xml_bytes: bytes) -> tuple[list[ET.Element], int]:
    root = ET.fromstring(xml_bytes)
    header = root.find("header")
    if header is None:
        raise FetchError("response is missing a header element")
    result_code = header.findtext("resultCode")
    if result_code != "00":
        raise FetchError(f"API error {result_code}: {header.findtext('resultMsg')}")
    body = root.find("body")
    if body is None:
        raise FetchError("response is missing a body element")
    total_count = int(body.findtext("totalCount") or "0")
    items = body.findall("./items/item")
    return items, total_count


def normalize(item: ET.Element) -> PharmacyRow | None:
    def text(tag: str) -> str | None:
        value = item.findtext(tag)
        return value.strip() if value and value.strip() else None

    ykiho = text("ykiho")
    name = text("yadmNm")
    addr = text("addr")
    phone = text("telno")
    x_raw = text("XPos")
    y_raw = text("YPos")
    if not ykiho or not name or not addr or not x_raw or not y_raw:
        return None
    try:
        longitude = float(x_raw)
        latitude = float(y_raw)
    except ValueError:
        return None
    if not (-180.0 <= longitude <= 180.0 and -90.0 <= latitude <= 90.0):
        return None
    return PharmacyRow(
        source_pharmacy_id=ykiho[:120],
        display_name=name[:120],
        address=addr[:300],
        phone_number=(phone[:30] if phone else None),
        longitude=longitude,
        latitude=latitude,
    )


def fetch_all(service_key: str, num_of_rows: int, sleep_seconds: float) -> list[PharmacyRow]:
    rows: list[PharmacyRow] = []
    seen_ids: set[str] = set()
    page_no = 1
    total_count: int | None = None
    while total_count is None or (page_no - 1) * num_of_rows < total_count:
        xml_bytes = fetch_page(service_key, page_no, num_of_rows)
        items, total_count = parse_page(xml_bytes)
        if not items:
            break
        for item in items:
            row = normalize(item)
            if row is None or row.source_pharmacy_id in seen_ids:
                continue
            seen_ids.add(row.source_pharmacy_id)
            rows.append(row)
        print(
            f"page {page_no}: +{len(items)} raw, {len(rows)}/{total_count} normalized so far",
            file=sys.stderr,
        )
        page_no += 1
        if sleep_seconds > 0:
            time.sleep(sleep_seconds)
    return rows


def write_csv(rows: list[PharmacyRow], output_path: str, data_source_version: str) -> None:
    synced_at = datetime.now(timezone.utc).isoformat()
    with open(output_path, "w", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, fieldnames=CSV_COLUMNS)
        writer.writeheader()
        for row in rows:
            writer.writerow(
                {
                    "source_pharmacy_id": row.source_pharmacy_id,
                    "display_name": row.display_name,
                    "address": row.address,
                    "phone_number": row.phone_number or "",
                    "longitude": row.longitude,
                    "latitude": row.latitude,
                    "data_source": "건강보험심사평가원 약국정보서비스",
                    "data_source_version": data_source_version,
                    "synced_at": synced_at,
                }
            )


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--service-key", required=True, help="data.go.kr ServiceKey")
    parser.add_argument("--output", default="pharmacies_normalized.csv")
    parser.add_argument("--num-of-rows", type=int, default=1000)
    parser.add_argument("--sleep-seconds", type=float, default=0.15)
    parser.add_argument(
        "--data-source-version",
        default=f"HIRA-PHARMACY-{datetime.now(timezone.utc).strftime('%Y-%m')}",
    )
    args = parser.parse_args(argv)

    try:
        rows = fetch_all(args.service_key, args.num_of_rows, args.sleep_seconds)
    except FetchError as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 1

    write_csv(rows, args.output, args.data_source_version)
    print(f"wrote {len(rows)} pharmacies to {args.output}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
