import csv
import tempfile
import unittest
from pathlib import Path

from scripts.medicine_catalog.normalize_medicines import (
    MedicineNormalizationError,
    normalize_csv,
    normalize_rows,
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

    def normalize(self, rows):
        return normalize_rows(
            rows,
            self.headers,
            data_source="MFDS",
            data_source_version="2026-09",
            synced_at="2026-09-18T00:00:00+00:00",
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
            )

            with output_path.open(encoding="utf-8", newline="") as output_file:
                rows = list(csv.DictReader(output_file))
            self.assertEqual(count, 1)
            self.assertEqual(rows[0]["product_code"], "TEST-005")
            self.assertEqual(rows[0]["mapping_confidence"], "official")


if __name__ == "__main__":
    unittest.main()
