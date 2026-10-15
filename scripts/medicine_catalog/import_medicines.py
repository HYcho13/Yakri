#!/usr/bin/env python3
"""Import a normalized medicine CSV through a service-based psql connection."""

from __future__ import annotations

import argparse
import csv
import hashlib
import os
import shutil
import stat
import subprocess
import sys
import tempfile
from dataclasses import dataclass
from datetime import datetime
from pathlib import Path
from typing import Callable, Mapping, Sequence


EXPECTED_FIELDS = (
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
MAPPING_CONFIDENCE_VALUES = {"official", "unverified"}


class MedicineImportError(ValueError):
    """Raised when an import cannot be validated or safely executed."""


@dataclass(frozen=True)
class ImportManifest:
    row_count: int
    data_source: str
    data_source_version: str
    synced_at: str
    sha256: str


@dataclass(frozen=True)
class ImportResult:
    manifest: ImportManifest
    psql_stdout: str = ""


def _required_value(row: Mapping[str, str | None], field: str, row_number: int) -> str:
    value = row.get(field)
    if value is None or not value.strip():
        raise MedicineImportError(f"{row_number}행의 {field}가 비어 있습니다.")
    return value


def _validate_timestamp(value: str, field: str, row_number: int) -> None:
    try:
        parsed = datetime.fromisoformat(value.replace("Z", "+00:00"))
    except ValueError as error:
        raise MedicineImportError(
            f"{row_number}행의 {field}은 ISO 8601 형식이어야 합니다."
        ) from error
    if parsed.tzinfo is None:
        raise MedicineImportError(
            f"{row_number}행의 {field}에는 시간대가 포함되어야 합니다."
        )


def inspect_normalized_csv(input_path: Path) -> ImportManifest:
    if not input_path.exists() or not input_path.is_file():
        raise MedicineImportError("정규화 CSV가 존재하는 일반 파일이어야 합니다.")

    digest = hashlib.sha256()
    with input_path.open("rb") as binary_file:
        for chunk in iter(lambda: binary_file.read(1024 * 1024), b""):
            digest.update(chunk)

    product_codes: set[str] = set()
    data_sources: set[str] = set()
    versions: set[str] = set()
    synced_values: set[str] = set()
    row_count = 0

    try:
        with input_path.open("r", encoding="utf-8", newline="") as input_file:
            reader = csv.DictReader(input_file)
            if tuple(reader.fieldnames or ()) != EXPECTED_FIELDS:
                raise MedicineImportError(
                    "CSV 헤더가 약품 정규화 계약과 정확히 일치해야 합니다."
                )

            for row_number, row in enumerate(reader, start=2):
                if None in row or any(row[field] is None for field in EXPECTED_FIELDS):
                    raise MedicineImportError(
                        f"{row_number}행의 열 개수가 CSV 헤더와 다릅니다."
                    )

                product_code = _required_value(row, "product_code", row_number)
                _required_value(row, "display_name", row_number)
                data_source = _required_value(row, "data_source", row_number)
                version = _required_value(row, "data_source_version", row_number)
                synced_at = _required_value(row, "synced_at", row_number)
                _validate_timestamp(synced_at, "synced_at", row_number)

                discontinued_at = row["discontinued_at"] or ""
                if discontinued_at:
                    _validate_timestamp(discontinued_at, "discontinued_at", row_number)

                confidence = row["mapping_confidence"] or ""
                if confidence not in MAPPING_CONFIDENCE_VALUES:
                    raise MedicineImportError(
                        f"{row_number}행의 mapping_confidence가 허용된 값이 아닙니다."
                    )
                if confidence == "official" and not (row["ingredient_code"] or "").strip():
                    raise MedicineImportError(
                        f"{row_number}행의 official 매핑에 성분 코드가 없습니다."
                    )
                if product_code in product_codes:
                    raise MedicineImportError(
                        f"제품 코드 {product_code}가 CSV에 중복되어 있습니다."
                    )

                product_codes.add(product_code)
                data_sources.add(data_source)
                versions.add(version)
                synced_values.add(synced_at)
                row_count += 1
    except UnicodeDecodeError as error:
        raise MedicineImportError("CSV는 BOM 없는 UTF-8 인코딩이어야 합니다.") from error
    except csv.Error as error:
        raise MedicineImportError(f"CSV를 읽을 수 없습니다: {error}") from error

    if row_count == 0:
        raise MedicineImportError("CSV에 적재할 약품 행이 없습니다.")
    if len(data_sources) != 1:
        raise MedicineImportError("CSV의 data_source는 하나여야 합니다.")
    if len(versions) != 1:
        raise MedicineImportError("CSV의 data_source_version은 하나여야 합니다.")
    if len(synced_values) != 1:
        raise MedicineImportError("CSV의 synced_at은 하나여야 합니다.")

    return ImportManifest(
        row_count=row_count,
        data_source=next(iter(data_sources)),
        data_source_version=next(iter(versions)),
        synced_at=next(iter(synced_values)),
        sha256=digest.hexdigest(),
    )


def validate_connection_environment(environment: Mapping[str, str]) -> dict[str, str]:
    service = environment.get("PGSERVICE", "").strip()
    if not service:
        raise MedicineImportError("실제 적재에는 환경 변수 PGSERVICE가 필요합니다.")

    clean_environment = dict(environment)
    for key in tuple(clean_environment):
        if key.startswith("PG") and key not in {"PGSERVICE", "PGPASSFILE"}:
            clean_environment.pop(key, None)
        elif key == "DATABASE_URL" or key.startswith("SUPABASE_"):
            clean_environment.pop(key, None)
    clean_environment["PGSERVICE"] = service

    pgpass_value = environment.get("PGPASSFILE", "").strip()
    if not pgpass_value:
        clean_environment.pop("PGPASSFILE", None)
        return clean_environment

    pgpass_path = Path(pgpass_value).expanduser()
    try:
        metadata = pgpass_path.lstat()
    except OSError as error:
        raise MedicineImportError("PGPASSFILE이 존재하는 일반 파일이어야 합니다.") from error
    if not stat.S_ISREG(metadata.st_mode) or pgpass_path.is_symlink():
        raise MedicineImportError("PGPASSFILE이 존재하는 일반 파일이어야 합니다.")
    if stat.S_IMODE(metadata.st_mode) & 0o077:
        raise MedicineImportError("PGPASSFILE 권한은 0600 이하여야 합니다.")
    clean_environment["PGPASSFILE"] = str(pgpass_path.resolve())
    return clean_environment


def _psql_path_literal(path: Path) -> str:
    return "'" + str(path).replace("'", "''") + "'"


def build_import_sql(csv_path: Path, *, full_snapshot: bool) -> str:
    soft_delete_sql = ""
    if full_snapshot:
        soft_delete_sql = """
do $snapshot_guard$
declare
  stored_count bigint;
  missing_count bigint;
begin
  select count(*) into stored_count
  from public.medicines as medicine
  where medicine.data_source = (select min(data_source) from medicine_import_stage)
    and medicine.discontinued_at is null;

  select count(*) into missing_count
  from public.medicines as medicine
  where medicine.data_source = (select min(data_source) from medicine_import_stage)
    and medicine.discontinued_at is null
    and not exists (
      select 1 from medicine_import_stage as stage
      where stage.product_code = medicine.product_code
    );

  if stored_count > 0 and (
    (select count(*) from medicine_import_stage) < stored_count * 0.95
    or missing_count > stored_count * 0.05
  ) then
    raise exception 'medicine snapshot differs by over 5 percent; manual review required';
  end if;
end
$snapshot_guard$;

update public.medicines as medicine
set discontinued_at = metadata.synced_at
from (
  select min(data_source) as data_source, min(synced_at) as synced_at
  from medicine_import_stage
) as metadata
where medicine.data_source = metadata.data_source
  and medicine.discontinued_at is null
  and not exists (
    select 1
    from medicine_import_stage as stage
    where stage.product_code = medicine.product_code
  );
"""

    return f"""\\set ON_ERROR_STOP on
begin;

create temporary table medicine_import_stage (
  product_code text not null,
  display_name text not null,
  ingredient_code text,
  ingredient_name text,
  dosage_form text,
  strength text,
  manufacturer text,
  category text not null,
  mapping_confidence text not null,
  data_source text not null,
  data_source_version text not null,
  synced_at timestamptz not null,
  discontinued_at timestamptz
) on commit drop;

\\copy medicine_import_stage ({", ".join(EXPECTED_FIELDS)}) from {_psql_path_literal(csv_path)} with (format csv, header true, encoding 'UTF8', null '');

do $validation$
begin
  if not exists (select 1 from medicine_import_stage) then
    raise exception 'medicine import stage is empty';
  end if;
  if (select count(distinct data_source) from medicine_import_stage) <> 1
     or (select count(distinct data_source_version) from medicine_import_stage) <> 1
     or (select count(distinct synced_at) from medicine_import_stage) <> 1 then
    raise exception 'medicine import metadata must be uniform';
  end if;
  if exists (
    select product_code from medicine_import_stage
    group by product_code having count(*) > 1
  ) then
    raise exception 'medicine import contains duplicate product codes';
  end if;
  if exists (
    select 1 from medicine_import_stage
    where mapping_confidence not in ('official', 'unverified')
       or (mapping_confidence = 'official' and ingredient_code is null)
  ) then
    raise exception 'medicine import contains invalid mapping confidence';
  end if;
end
$validation$;

select pg_advisory_xact_lock(
  hashtextextended('yakri:medicine-import', 0)
);

do $conflicts$
begin
  if exists (
    select 1
    from medicine_import_stage as stage
    join public.medicines as medicine using (product_code)
    where medicine.data_source <> stage.data_source
  ) then
    raise exception 'medicine product code conflicts with another source';
  end if;
  if exists (
    select 1
    from public.medicines as medicine
    cross join (
      select min(data_source) as data_source, min(synced_at) as synced_at
      from medicine_import_stage
    ) as metadata
    where medicine.data_source = metadata.data_source
      and medicine.synced_at > metadata.synced_at
  ) then
    raise exception 'medicine import is older than stored source data';
  end if;
end
$conflicts$;

insert into public.medicines as target ({", ".join(EXPECTED_FIELDS)})
select {", ".join(EXPECTED_FIELDS)}
from medicine_import_stage
on conflict (product_code) do update
set
  display_name = excluded.display_name,
  ingredient_code = excluded.ingredient_code,
  ingredient_name = excluded.ingredient_name,
  dosage_form = excluded.dosage_form,
  strength = excluded.strength,
  manufacturer = excluded.manufacturer,
  category = excluded.category,
  mapping_confidence = excluded.mapping_confidence,
  data_source = excluded.data_source,
  data_source_version = excluded.data_source_version,
  synced_at = excluded.synced_at,
  discontinued_at = excluded.discontinued_at
where (
  target.data_source = excluded.data_source
  and (
  target.display_name,
  target.ingredient_code,
  target.ingredient_name,
  target.dosage_form,
  target.strength,
  target.manufacturer,
  target.category,
  target.mapping_confidence,
  target.data_source,
  target.data_source_version,
  target.synced_at,
  target.discontinued_at
) is distinct from (
  excluded.display_name,
  excluded.ingredient_code,
  excluded.ingredient_name,
  excluded.dosage_form,
  excluded.strength,
  excluded.manufacturer,
  excluded.category,
  excluded.mapping_confidence,
  excluded.data_source,
  excluded.data_source_version,
  excluded.synced_at,
  excluded.discontinued_at
  )
);
{soft_delete_sql}
commit;
"""


def import_medicines(
    input_path: Path,
    *,
    full_snapshot: bool,
    dry_run: bool,
    environment: Mapping[str, str] | None = None,
    runner: Callable[..., subprocess.CompletedProcess[str]] = subprocess.run,
) -> ImportResult:
    if dry_run:
        return ImportResult(manifest=inspect_normalized_csv(input_path))

    clean_environment = validate_connection_environment(
        environment if environment is not None else os.environ
    )
    with tempfile.TemporaryDirectory(prefix="yakri-medicine-import-") as directory:
        temporary_directory = Path(directory)
        csv_path = temporary_directory / "medicines.csv"
        sql_path = temporary_directory / "import.sql"
        shutil.copyfile(input_path, csv_path)
        csv_path.chmod(0o600)
        manifest = inspect_normalized_csv(csv_path)
        sql_path.write_text(
            build_import_sql(csv_path, full_snapshot=full_snapshot),
            encoding="utf-8",
        )
        sql_path.chmod(0o600)

        command = [
            "psql",
            "--no-psqlrc",
            "--set=ON_ERROR_STOP=1",
            "--file",
            str(sql_path),
        ]
        completed = runner(
            command,
            env=clean_environment,
            capture_output=True,
            text=True,
            check=False,
        )
        if completed.returncode != 0:
            raise MedicineImportError(
                f"psql 적재가 실패했습니다(exit {completed.returncode})."
            )
        return ImportResult(manifest=manifest, psql_stdout=completed.stdout)


def parse_args(argv: Sequence[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="정규화된 약품 CSV를 PGSERVICE 연결로 멱등 적재합니다."
    )
    parser.add_argument("input", type=Path, help="정규화된 UTF-8 CSV 파일")
    parser.add_argument(
        "--full-snapshot",
        action="store_true",
        help="같은 출처의 CSV 누락 품목을 중단 처리",
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="DB에 연결하지 않고 CSV 계약만 검증",
    )
    return parser.parse_args(argv)


def _print_result(result: ImportResult) -> None:
    manifest = result.manifest
    print(
        f"rows={manifest.row_count} source={manifest.data_source} "
        f"version={manifest.data_source_version} sha256={manifest.sha256}"
    )
    if result.psql_stdout:
        print(result.psql_stdout, end="" if result.psql_stdout.endswith("\n") else "\n")


def main(argv: Sequence[str] | None = None) -> int:
    args = parse_args(argv or sys.argv[1:])
    try:
        result = import_medicines(
            args.input,
            full_snapshot=args.full_snapshot,
            dry_run=args.dry_run,
        )
    except (OSError, MedicineImportError) as error:
        print(f"오류: {error}", file=sys.stderr)
        return 1
    _print_result(result)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
