import hashlib
import json
import unittest
from pathlib import Path

ROOT = Path(__file__).parent


class BatchResultTests(unittest.TestCase):
    def test_mismatch_is_blocked(self):
        rows = json.loads((ROOT/'huons_batch_visual_reviews.json').read_text())
        bad = next(r for r in rows if r['siteProductId']=='519')
        self.assertFalse(bad['normalPackagingItemCountEligible'])
        self.assertEqual(bad['cropStatus'], 'blocked_strength_mismatch')
        self.assertEqual(bad['publishStatus'], 'not_approved')

    def test_crop_bounds_and_original_bytes(self):
        rows = json.loads((ROOT/'huons_batch_visual_reviews.json').read_text()) + json.loads((ROOT/'batch2_sample_reviews.json').read_text())
        for row in rows:
            self.assertEqual(hashlib.sha256((ROOT/row['originalFile']).read_bytes()).hexdigest(),row['originalSha256'])
            if 'cropPixelsXYXY' in row:
                l,t,r,b = row['cropPixelsXYXY']
                self.assertTrue(0<=l<r<=row['width'] and 0<=t<b<=row['height'])

    def test_new_work_is_not_approved(self):
        rows=json.loads((ROOT/'huons_candidates.json').read_text())
        self.assertTrue(all(r['publishStatus']=='not_approved' for r in rows))
        self.assertTrue(all(r['rightsStatus']=='permission_unconfirmed' for r in rows))


if __name__=='__main__': unittest.main()
