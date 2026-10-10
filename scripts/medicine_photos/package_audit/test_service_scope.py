import unittest
from service_scope import reconcile


class ServiceScopeTest(unittest.TestCase):
    def test_multiple_codes_one_item_and_easy_duplicates_do_not_inflate_union(self):
        result, targets = reconcile(['a', 'b', 'c'], [
            {'itemSeq': '1', 'insuranceCodes': ['a', 'b']},
        ], [{'itemSeq': '1'}, {'itemSeq': '2'}, {'itemSeq': '2'}])
        self.assertEqual(targets, ['1', '2'])
        self.assertEqual(result['unmappedCodes'], ['c'])
        self.assertEqual(result['conservativeTargetUnits'], 3)

    def test_ambiguous_code_is_preserved_without_guessing(self):
        result, targets = reconcile(['a'], [
            {'itemSeq': '1', 'insuranceCodes': ['a']},
            {'itemSeq': '2', 'insuranceCodes': ['a']},
        ], [])
        self.assertEqual(targets, [])
        self.assertEqual(result['ambiguousCodes'], {'a': ['1', '2']})
        self.assertEqual(result['unresolvedServiceRows'], 1)
