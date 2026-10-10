import unittest
from feasibility import classify


class FeasibilityTests(unittest.TestCase):
    def test_catalog_or_service_presence_is_not_supply_proof(self):
        row = classify({'itemSeq': '1'}, {'1'}, {'1'}, {'1'})
        self.assertEqual(row['circulationStatus'], 'unverified')
        self.assertFalse(row['identityApproved'])
        self.assertFalse(row['rightsApproved'])

    def test_missing_photo_does_not_exclude_service_item(self):
        row = classify({'itemSeq': '1'}, {'1'}, set(), set())
        self.assertEqual(row['serviceScope'], 'identified_service_target')
        self.assertEqual(row['workTier'], 'service_provider_inventory_request')

    def test_photo_index_only_is_retained(self):
        row = classify({'itemSeq': '1'}, set(), {'1'}, set())
        self.assertEqual(row['serviceScope'], 'photo_index_only_not_excluded')
        self.assertEqual(row['usageCount'], '')
        self.assertEqual(row['workTier'], 'scope_reconciliation')


if __name__ == '__main__':
    unittest.main()
