import unittest

from scripts.medicine_catalog.prepare_manual_refresh import (
    RefreshPreparationError,
    compare_snapshots,
    validate_notice_url,
)


def item(name, *, price="100"):
    return {
        "제품명": name,
        "주성분코드": "123456789",
        "주성분명": "성분",
        "업체명": "제약",
        "규격": "1",
        "단위": "정",
        "전일": "일반",
        "상한금액표 금액": price,
    }


class ManualRefreshTest(unittest.TestCase):
    def test_comparison_ignores_price_but_tracks_new_removed_and_name_change(self):
        previous = {str(code): item("기존") for code in range(100)}
        current = dict(previous)
        current["1"] = item("기존", price="200")
        current["2"] = item("나 수정")
        del current["3"]
        current["101"] = item("라")
        result = compare_snapshots(previous, current)
        self.assertEqual(result["added_codes"], ["101"])
        self.assertEqual(result["removed_codes"], ["3"])
        self.assertEqual(result["changed_nonprice_codes"], ["2"])
        self.assertEqual(result["changed_fields"], {"제품명": 1})

    def test_rejects_large_snapshot_drop(self):
        previous = {str(code): item("약") for code in range(100)}
        current = {str(code): item("약") for code in range(90)}
        with self.assertRaisesRegex(RefreshPreparationError, "5%"):
            compare_snapshots(previous, current)

    def test_requires_official_hira_notice(self):
        validate_notice_url(
            "https://www.hira.or.kr/bbsDummyKR.do?"
            "pgmid=HIRAA030014050000&brdBltNo=1710"
        )
        with self.assertRaises(RefreshPreparationError):
            validate_notice_url("https://example.com/bbsDummyKR.do?brdBltNo=1710")


if __name__ == "__main__":
    unittest.main()
