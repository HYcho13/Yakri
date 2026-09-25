import csv
import contextlib
import io
import tempfile
import unittest
import zipfile
from pathlib import Path

from scripts.medicine_catalog.normalize_medicines import (
    MedicineNormalizationError,
    normalize_csv,
    normalize_file,
    normalize_rows,
    parse_args,
    resolve_headers,
)


class NormalizeMedicinesTest(unittest.TestCase):
    def setUp(self) -> None:
        self.headers = resolve_headers(
            [
                "품목기준코드",
                "품목명",
                "주성분코드",
                "주성분명",
                "제형",
                "함량",
                "업체명",
                "전문일반구분",
                "허가상태",
            ]
        )

    def normalize(self, rows, *, ingredient_code_trust="official-source"):
        return normalize_rows(
            rows,
            self.headers,
            data_source="MFDS",
            data_source_version="2026-09",
            synced_at="2026-09-18T00:00:00+00:00",
            ingredient_code_trust=ingredient_code_trust,
        )

    def test_normalizes_korean_headers_and_marks_official_mapping(self):
        records = self.normalize(
            [
                {
                    "품목기준코드": " ２０２６－００１ ",
                    "품목명": "테스트정   500mg",
                    "주성분코드": " 123 456 ",
                    "주성분명": "테스트 성분",
                    "제형": "정제",
                    "함량": "500 mg",
                    "업체명": "테스트 제약",
                    "전문일반구분": "일반의약품",
                    "허가상태": "정상",
                }
            ]
        )

        self.assertEqual(records[0].product_code, "2026-001")
        self.assertEqual(records[0].display_name, "테스트정 500mg")
        self.assertEqual(records[0].ingredient_code, "123456")
        self.assertEqual(records[0].category, "non_prescription")
        self.assertEqual(records[0].mapping_confidence, "official")
        self.assertEqual(records[0].discontinued_at, "")

    def test_keeps_unverified_mapping_and_marks_inactive_record(self):
        records = self.normalize(
            [
                {
                    "품목기준코드": "TEST-002",
                    "품목명": "중단된 테스트정",
                    "주성분코드": "",
                    "전문일반구분": "전문의약품",
                    "허가상태": "품목 취하",
                }
            ]
        )

        self.assertEqual(records[0].mapping_confidence, "unverified")
        self.assertEqual(records[0].category, "prescription")
        self.assertEqual(
            records[0].discontinued_at,
            "2026-09-18T00:00:00+00:00",
        )

    def test_unverified_mode_does_not_trust_a_present_ingredient_code(self):
        records = self.normalize(
            [
                {
                    "품목기준코드": "TEST-UNVERIFIED",
                    "품목명": "미확인성분정",
                    "주성분코드": "UNTRUSTED-CODE",
                }
            ],
            ingredient_code_trust="unverified",
        )

        self.assertEqual(records[0].ingredient_code, "UNTRUSTED-CODE")
        self.assertEqual(records[0].mapping_confidence, "unverified")

    def test_official_source_mode_requires_ingredient_code_header(self):
        headers = resolve_headers(["품목기준코드", "품목명"])

        with self.assertRaisesRegex(MedicineNormalizationError, "성분 코드 열"):
            normalize_rows(
                [{"품목기준코드": "TEST-NO-HEADER", "품목명": "헤더검증정"}],
                headers,
                data_source="HIRA",
                data_source_version="2026-09",
                synced_at="2026-09-18T00:00:00+00:00",
                ingredient_code_trust="official-source",
            )

    def test_unverified_mode_allows_a_source_without_ingredient_code_header(self):
        headers = resolve_headers(["품목기준코드", "품목명"])

        records = normalize_rows(
            [{"품목기준코드": "TEST-NO-CODE", "품목명": "성분코드없음정"}],
            headers,
            data_source="MFDS",
            data_source_version="2026-09",
            synced_at="2026-09-18T00:00:00+00:00",
            ingredient_code_trust="unverified",
        )

        self.assertEqual(records[0].ingredient_code, "")
        self.assertEqual(records[0].mapping_confidence, "unverified")

    def test_rejects_unknown_ingredient_code_trust_mode(self):
        with self.assertRaisesRegex(MedicineNormalizationError, "official-source"):
            self.normalize([], ingredient_code_trust="guessed")

    def test_rejects_conflicting_duplicate_product_codes(self):
        with self.assertRaisesRegex(MedicineNormalizationError, "서로 다른 행"):
            self.normalize(
                [
                    {"품목기준코드": "TEST-003", "품목명": "첫 번째"},
                    {"품목기준코드": "TEST-003", "품목명": "두 번째"},
                ]
            )

    def test_requires_product_code_and_display_name_headers(self):
        with self.assertRaisesRegex(MedicineNormalizationError, "필수 열"):
            resolve_headers(["품목명", "주성분코드"])

    def test_requires_timezone_in_synced_at(self):
        with self.assertRaisesRegex(MedicineNormalizationError, "시간대"):
            normalize_rows(
                [{"품목기준코드": "TEST-004", "품목명": "시간검증정"}],
                self.headers,
                data_source="MFDS",
                data_source_version="2026-09",
                synced_at="2026-09-18T00:00:00",
                ingredient_code_trust="official-source",
            )

    def test_writes_copy_compatible_utf8_csv(self):
        with tempfile.TemporaryDirectory() as directory:
            input_path = Path(directory) / "source.csv"
            output_path = Path(directory) / "normalized.csv"
            input_path.write_text(
                "품목기준코드,품목명,주성분코드\nTEST-005,출력검증정,ING-005\n",
                encoding="utf-8",
            )

            count = normalize_csv(
                input_path,
                output_path,
                data_source="MFDS",
                data_source_version="2026-09",
                synced_at="2026-09-18T00:00:00+00:00",
                ingredient_code_trust="official-source",
            )

            with output_path.open(encoding="utf-8", newline="") as output_file:
                rows = list(csv.DictReader(output_file))
            self.assertEqual(count, 1)
            self.assertEqual(rows[0]["product_code"], "TEST-005")
            self.assertEqual(rows[0]["mapping_confidence"], "official")

    def test_cli_requires_synced_at_and_ingredient_code_trust(self):
        with contextlib.redirect_stderr(io.StringIO()):
            with self.assertRaises(SystemExit):
                parse_args(
                    [
                        "source.csv",
                        "normalized.csv",
                        "--source",
                        "HIRA",
                        "--version",
                        "v1",
                        "--synced-at",
                        "2026-09-18T00:00:00+00:00",
                    ]
                )
            with self.assertRaises(SystemExit):
                parse_args(
                    [
                        "source.csv",
                        "normalized.csv",
                        "--source",
                        "HIRA",
                        "--version",
                        "v1",
                        "--ingredient-code-trust",
                        "official-source",
                    ]
                )

    def test_cli_accepts_explicit_batch_metadata_and_trust(self):
        args = parse_args(
            [
                "source.csv",
                "normalized.csv",
                "--source",
                "HIRA",
                "--version",
                "v1",
                "--synced-at",
                "2026-09-18T00:00:00+00:00",
                "--ingredient-code-trust",
                "official-source",
            ]
        )

        self.assertEqual(args.ingredient_code_trust, "official-source")
        self.assertEqual(args.synced_at, "2026-09-18T00:00:00+00:00")

    def test_normalizes_hira_excel_headers_and_fixture(self):
        fixture_path = Path(__file__).resolve().parent.parent / "fixtures" / "hira_sample_fixture.csv"
        with tempfile.TemporaryDirectory() as directory:
            output_path = Path(directory) / "hira_normalized.csv"
            count = normalize_csv(
                fixture_path,
                output_path,
                data_source="건강보험심사평가원 약제급여목록표",
                data_source_version="2026-09",
                synced_at="2026-09-18T00:00:00+09:00",
                ingredient_code_trust="official-source",
            )
            self.assertEqual(count, 7)

            with output_path.open(encoding="utf-8", newline="") as f:
                rows = {r["product_code"]: r for r in csv.DictReader(f)}

            syrup = rows["645302132"]
            self.assertEqual(syrup["ingredient_code"], "130830ASY")
            self.assertEqual(syrup["ingredient_name"], "chloral hydrate 9.5g(0.1g/mL)")
            self.assertEqual(syrup["strength"], "95(1)")
            self.assertEqual(syrup["dosage_form"], "mL/병")
            self.assertEqual(syrup["category"], "prescription")
            self.assertEqual(syrup["mapping_confidence"], "official")

            otc = rows["645702601"]
            self.assertEqual(otc["category"], "non_prescription")

            combination = rows["649700890"]
            self.assertEqual(combination["ingredient_code"], "251800ATB")
            self.assertIn("ergotamine tartrate", combination["ingredient_name"])

            suspended = rows["642502460"]
            self.assertEqual(suspended["discontinued_at"], "")

    def test_reads_xlsx_first_sheet_without_external_packages(self):
        with tempfile.TemporaryDirectory() as directory:
            input_path = Path(directory) / "hira.xlsx"
            output_path = Path(directory) / "normalized.csv"
            strings = ["제품코드", "제품명", "주성분코드", "전일", "테스트정", "123456ASY", "전문"]
            shared = "".join(f"<si><t>{value}</t></si>" for value in strings)
            sheet = """<?xml version="1.0" encoding="UTF-8"?>
<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData>
<row r="1"><c r="A1" t="s"><v>0</v></c><c r="B1" t="s"><v>1</v></c><c r="C1" t="s"><v>2</v></c><c r="D1" t="s"><v>3</v></c></row>
<row r="2"><c r="A2"><v>645300001</v></c><c r="B2" t="s"><v>4</v></c><c r="C2" t="s"><v>5</v></c><c r="D2" t="s"><v>6</v></c></row>
</sheetData></worksheet>"""
            with zipfile.ZipFile(input_path, "w") as archive:
                archive.writestr(
                    "xl/sharedStrings.xml",
                    f'<sst xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">{shared}</sst>',
                )
                archive.writestr("xl/worksheets/sheet1.xml", sheet)

            count = normalize_file(
                input_path,
                output_path,
                data_source="건강보험심사평가원 약제급여목록표",
                data_source_version="2026-09",
                synced_at="2026-09-18T00:00:00+09:00",
                ingredient_code_trust="official-source",
            )

            self.assertEqual(count, 1)
            with output_path.open(encoding="utf-8", newline="") as output:
                row = next(csv.DictReader(output))
            self.assertEqual(row["product_code"], "645300001")
            self.assertEqual(row["ingredient_code"], "123456ASY")
            self.assertEqual(row["category"], "prescription")


if __name__ == "__main__":
    unittest.main()
