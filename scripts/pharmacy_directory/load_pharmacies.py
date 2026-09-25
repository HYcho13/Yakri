#!/usr/bin/env python3
"""Upsert the normalized pharmacy CSV into public.pharmacies via the Supabase Data API.

Every row is inserted with is_participating=false (default) — this only seeds the
national directory so real addresses/distances exist. No pharmacy is marked as an
active Yakri participant here; that only happens once a real pharmacy is verified.

Requires SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY as environment variables.
The service-role key is never logged or written to disk by this script.
"""
from __future__ import annotations

import argparse
import csv
import json
import os
import sys
import urllib.error
import urllib.request


class LoadError(Exception):
    pass


def read_rows(csv_path: str) -> list[dict]:
    with open(csv_path, newline="", encoding="utf-8") as handle:
        return list(csv.DictReader(handle))


def to_payload(row: dict) -> dict:
    longitude = float(row["longitude"])
    latitude = float(row["latitude"])
    return {
        "source_pharmacy_id": row["source_pharmacy_id"],
        "display_name": row["display_name"],
        "address": row["address"],
        "phone_number": row["phone_number"] or None,
        "location": f"SRID=4326;POINT({longitude} {latitude})",
        "is_participating": False,
        "data_source": row["data_source"],
        "data_source_version": row["data_source_version"],
        "synced_at": row["synced_at"],
    }


def post_batch(supabase_url: str, service_role_key: str, batch: list[dict]) -> None:
    url = supabase_url.rstrip("/") + "/rest/v1/pharmacies?on_conflict=source_pharmacy_id"
    body = json.dumps(batch).encode("utf-8")
    request = urllib.request.Request(
        url,
        data=body,
        method="POST",
        headers={
            "apikey": service_role_key,
            "Authorization": f"Bearer {service_role_key}",
            "Content-Type": "application/json",
            "Prefer": "resolution=merge-duplicates,return=minimal",
        },
    )
    try:
        with urllib.request.urlopen(request, timeout=60):
            return
    except urllib.error.HTTPError as exc:
        detail = exc.read().decode("utf-8", errors="replace")
        raise LoadError(f"HTTP {exc.code}: {detail}") from exc


def chunk(items: list[dict], size: int):
    for start in range(0, len(items), size):
        yield items[start : start + size]


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("csv_path")
    parser.add_argument("--batch-size", type=int, default=500)
    parser.add_argument("--dry-run", action="store_true", help="Validate and print counts only")
    args = parser.parse_args(argv)

    supabase_url = os.environ.get("SUPABASE_URL", "").strip()
    service_role_key = os.environ.get("SUPABASE_SERVICE_ROLE_KEY", "").strip()
    if not args.dry_run and (not supabase_url or not service_role_key):
        print("error: SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY must be set", file=sys.stderr)
        return 1

    rows = read_rows(args.csv_path)
    payloads = [to_payload(row) for row in rows]
    print(f"loaded {len(payloads)} rows from {args.csv_path}", file=sys.stderr)

    if args.dry_run:
        print(json.dumps(payloads[0], ensure_ascii=False, indent=2))
        print(f"dry-run only, no request sent ({len(payloads)} rows would upsert)", file=sys.stderr)
        return 0

    batches = list(chunk(payloads, args.batch_size))
    for index, batch in enumerate(batches, start=1):
        try:
            post_batch(supabase_url, service_role_key, batch)
        except LoadError as exc:
            print(f"error on batch {index}/{len(batches)}: {exc}", file=sys.stderr)
            return 1
        print(f"batch {index}/{len(batches)} upserted ({len(batch)} rows)", file=sys.stderr)

    print(f"done: {len(payloads)} pharmacies upserted", file=sys.stderr)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
