import csv
import tempfile
import unittest
from pathlib import Path

from analyze_comparison import FIELDS, load_trials, summarize


class ComparisonTest(unittest.TestCase):
    def test_empty_data_does_not_claim_an_effect(self):
        self.assertIn("비교 결과 없음", summarize([]))

    def test_successful_pair_and_failure_are_separate(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "trials.csv"
            with path.open("w", encoding="utf-8", newline="") as handle:
                writer = csv.DictWriter(handle, fieldnames=FIELDS)
                writer.writeheader()
                base = dict(pair_id="P1", scenario="one", participant_code="U1", device="test", status="success", total_seconds="60", user_seconds="30", staff_seconds="30", user_actions="4", staff_actions="4", product_errors="0", repeats="0", notes="")
                writer.writerow(base | dict(method="phone_roleplay", order="first"))
                writer.writerow(base | dict(method="yakri", order="second", total_seconds="50"))
                writer.writerow(base | dict(pair_id="P2", method="yakri", order="first", status="no_response", total_seconds="", user_seconds="", staff_seconds="", user_actions="", staff_actions="", product_errors="", repeats=""))
            report = summarize(load_trials(path))
            self.assertIn("성공 1/2", report)
            self.assertIn("성공 쌍 1개", report)
            self.assertIn("중앙값 10초", report)

    def test_duplicate_method_is_rejected(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "trials.csv"
            with path.open("w", encoding="utf-8", newline="") as handle:
                writer = csv.DictWriter(handle, fieldnames=FIELDS)
                writer.writeheader()
                row = dict(pair_id="P1", scenario="one", method="yakri", participant_code="U1", order="first", device="test", status="success", total_seconds="5", user_seconds="2", staff_seconds="3", user_actions="1", staff_actions="1", product_errors="0", repeats="0", notes="")
                writer.writerow(row)
                writer.writerow(row)
            with self.assertRaisesRegex(ValueError, "duplicate pair"):
                load_trials(path)


if __name__ == "__main__":
    unittest.main()
