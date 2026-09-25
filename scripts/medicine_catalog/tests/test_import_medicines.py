import csv
import io
import os
import stat
import subprocess
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path

from scripts.medicine_catalog.import_medicines import (
    EXPECTED_FIELDS,
    MedicineImportError,
    _print_result,
    build_import_sql,
    import_medicines,
    inspect_normalized_csv,
    validate_connection_environment,
)


def valid_row(**overrides):
    row = {
        "product_code": "TEST-001",
        "display_name": "적재검증정",
        "ingredient_code": "ING-001",
        "ingredient_name": "검증성분",
        "dosage_form": "정제",
        "strength": "500mg",
        "manufacturer": "검증제약",
        "category": "prescription",
        "mapping_confidence": "official",
        "data_source": "HIRA",
        "data_source_version": "HIRA-2026-09",
        "synced_at": "2026-09-18T00:00:00+00:00",
        "discontinued_at": "",
    }
    row.update(overrides)
    return row


class ImportMedicinesTest(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.input_path = Path(self.directory.name) / "normalized.csv"

    def write_rows(self, rows, *, fields=EXPECTED_FIELDS):
        with self.input_path.open("w", encoding="utf-8", newline="") as output:
            writer = csv.DictWriter(output, fieldnames=fields, extrasaction="ignore")
            writer.writeheader()
            writer.writerows(rows)

    def test_inspects_valid_csv_and_builds_manifest(self):
        self.write_rows([valid_row()])

        manifest = inspect_normalized_csv(self.input_path)

        self.assertEqual(manifest.row_count, 1)
        self.assertEqual(manifest.data_source, "HIRA")
        self.assertEqual(manifest.data_source_version, "HIRA-2026-09")
        self.assertEqual(len(manifest.sha256), 64)

    def test_rejects_non_exact_headers_and_empty_csv(self):
        self.write_rows([valid_row()], fields=EXPECTED_FIELDS[:-1])
        with self.assertRaisesRegex(MedicineImportError, "헤더"):
            inspect_normalized_csv(self.input_path)

        self.write_rows([])
        with self.assertRaisesRegex(MedicineImportError, "약품 행"):
            inspect_normalized_csv(self.input_path)

    def test_rejects_duplicate_product_codes(self):
        self.write_rows([valid_row(), valid_row(display_name="중복정")])

        with self.assertRaisesRegex(MedicineImportError, "중복"):
            inspect_normalized_csv(self.input_path)

    def test_rejects_mixed_batch_metadata(self):
        cases = (
            ("data_source", "MFDS", "data_source"),
            ("data_source_version", "HIRA-2026-10", "data_source_version"),
            ("synced_at", "2026-09-19T00:00:00+00:00", "synced_at"),
        )
        for field, different_value, expected_message in cases:
            with self.subTest(field=field):
                self.write_rows(
                    [
                        valid_row(),
                        valid_row(product_code="TEST-002", **{field: different_value}),
                    ]
                )
                with self.assertRaisesRegex(MedicineImportError, expected_message):
                    inspect_normalized_csv(self.input_path)

    def test_rejects_official_mapping_without_ingredient_code(self):
        self.write_rows([valid_row(ingredient_code="")])

        with self.assertRaisesRegex(MedicineImportError, "official"):
            inspect_normalized_csv(self.input_path)

    def test_rejects_unknown_confidence_and_naive_timestamp(self):
        self.write_rows([valid_row(mapping_confidence="guessed")])
        with self.assertRaisesRegex(MedicineImportError, "mapping_confidence"):
            inspect_normalized_csv(self.input_path)

        self.write_rows([valid_row(synced_at="2026-09-18T00:00:00")])
        with self.assertRaisesRegex(MedicineImportError, "시간대"):
            inspect_normalized_csv(self.input_path)

    def test_dry_run_does_not_require_connection_or_call_psql(self):
        self.write_rows([valid_row()])
        calls = []

        result = import_medicines(
            self.input_path,
            full_snapshot=False,
            dry_run=True,
            environment={},
            runner=lambda *args, **kwargs: calls.append((args, kwargs)),
        )

        self.assertEqual(result.manifest.row_count, 1)
        self.assertEqual(result.psql_stdout, "")
        self.assertEqual(calls, [])

    def test_requires_pgservice_for_real_import(self):
        self.write_rows([valid_row()])

        with self.assertRaisesRegex(MedicineImportError, "PGSERVICE"):
            import_medicines(
                self.input_path,
                full_snapshot=False,
                dry_run=False,
                environment={},
            )

    def test_validates_pgpassfile_type_and_permissions(self):
        pgpass_path = Path(self.directory.name) / "pgpass"
        pgpass_path.write_text("not-a-real-secret\n", encoding="utf-8")
        pgpass_path.chmod(0o644)
        with self.assertRaisesRegex(MedicineImportError, "0600"):
            validate_connection_environment(
                {"PGSERVICE": "yakri-import", "PGPASSFILE": str(pgpass_path)}
            )

        pgpass_path.chmod(0o600)
        clean = validate_connection_environment(
            {"PGSERVICE": "yakri-import", "PGPASSFILE": str(pgpass_path)}
        )
        self.assertEqual(stat.S_IMODE(pgpass_path.stat().st_mode), 0o600)
        self.assertEqual(clean["PGPASSFILE"], str(pgpass_path.resolve()))

        with self.assertRaisesRegex(MedicineImportError, "일반 파일"):
            validate_connection_environment(
                {"PGSERVICE": "yakri-import", "PGPASSFILE": self.directory.name}
            )

    def test_real_import_uses_sanitized_environment_and_private_temp_files(self):
        self.write_rows([valid_row()])
        captured = {}

        def fake_runner(command, **kwargs):
            captured["command"] = command
            captured["environment"] = kwargs["env"]
            sql_path = Path(command[-1])
            captured["sql"] = sql_path.read_text(encoding="utf-8")
            copied_path = sql_path.parent / "medicines.csv"
            captured["copied_csv"] = copied_path.read_text(encoding="utf-8")
            captured["sql_mode"] = stat.S_IMODE(sql_path.stat().st_mode)
            captured["csv_mode"] = stat.S_IMODE(copied_path.stat().st_mode)
            return subprocess.CompletedProcess(command, 0, stdout="INSERT 0 1\n", stderr="")

        environment = {
            "PATH": os.environ.get("PATH", ""),
            "PGSERVICE": "yakri-import",
            "PGPASSWORD": "forbidden-password",
            "DATABASE_URL": "postgresql://forbidden-dsn",
            "SUPABASE_SERVICE_ROLE_KEY": "forbidden-service-role",
        }
        result = import_medicines(
            self.input_path,
            full_snapshot=True,
            dry_run=False,
            environment=environment,
            runner=fake_runner,
        )

        self.assertEqual(result.psql_stdout, "INSERT 0 1\n")
        self.assertEqual(
            captured["command"][:4],
            ["psql", "--no-psqlrc", "--set=ON_ERROR_STOP=1", "--file"],
        )
        self.assertNotIn("PGPASSWORD", captured["environment"])
        self.assertNotIn("DATABASE_URL", captured["environment"])
        self.assertNotIn("SUPABASE_SERVICE_ROLE_KEY", captured["environment"])
        self.assertEqual(captured["environment"]["PGSERVICE"], "yakri-import")
        joined_command = " ".join(captured["command"])
        self.assertNotIn("forbidden-password", joined_command)
        self.assertNotIn("forbidden-dsn", joined_command)
        self.assertNotIn("forbidden-service-role", joined_command)
        self.assertIn("pg_advisory_xact_lock", captured["sql"])
        self.assertIn("conflicts with another source", captured["sql"])
        self.assertIn("older than stored source data", captured["sql"])
        self.assertIn("on conflict (product_code) do update", captured["sql"])
        self.assertIn("target.data_source = excluded.data_source", captured["sql"])
        self.assertIn("is distinct from", captured["sql"])
        self.assertIn("set discontinued_at = metadata.synced_at", captured["sql"])
        self.assertEqual(captured["copied_csv"], self.input_path.read_text(encoding="utf-8"))
        self.assertEqual(captured["sql_mode"], 0o600)
        self.assertEqual(captured["csv_mode"], 0o600)

    def test_delta_sql_does_not_soft_delete_missing_rows(self):
        sql = build_import_sql(Path("/tmp/medicines.csv"), full_snapshot=False)

        self.assertNotIn("set discontinued_at = metadata.synced_at", sql)
        self.assertIn("begin;", sql)
        self.assertIn("commit;", sql)

    def test_failed_psql_does_not_include_process_output_in_exception(self):
        self.write_rows([valid_row()])

        def failed_runner(command, **kwargs):
            return subprocess.CompletedProcess(
                command,
                2,
                stdout="postgresql://must-not-leak",
                stderr="password=must-not-leak",
            )

        with self.assertRaisesRegex(MedicineImportError, r"exit 2") as context:
            import_medicines(
                self.input_path,
                full_snapshot=False,
                dry_run=False,
                environment={"PGSERVICE": "yakri-import"},
                runner=failed_runner,
            )
        self.assertNotIn("must-not-leak", str(context.exception))

    def test_prints_only_manifest_and_psql_stdout(self):
        self.write_rows([valid_row()])
        result = import_medicines(
            self.input_path,
            full_snapshot=False,
            dry_run=True,
            environment={},
        )
        output = io.StringIO()
        with redirect_stdout(output):
            _print_result(result)

        rendered = output.getvalue()
        self.assertIn("rows=1 source=HIRA version=HIRA-2026-09 sha256=", rendered)
        self.assertNotIn("password", rendered.lower())
        self.assertNotIn("service_role", rendered.lower())


if __name__ == "__main__":
    unittest.main()
