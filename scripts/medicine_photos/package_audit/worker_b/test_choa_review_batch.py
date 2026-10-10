import hashlib,json,unittest
from PIL import Image
from fetch import ROOT
from choa_review_batch import PACKAGING,PILLS,AMBIGUOUS

class ReviewIntegrityTests(unittest.TestCase):
    def test_ambiguous_strength_not_counted(self):
        self.assertFalse(PACKAGING & AMBIGUOUS)
        self.assertFalse(PACKAGING & PILLS)
        self.assertIn(6,AMBIGUOUS)

    def test_reviewed_crop_bounds_and_original_hashes(self):
        for row in json.loads((ROOT/'choa_visual_reviews.json').read_text()):
            if not row['normalPackagingItemCountEligible']:continue
            p=ROOT/row['originalFile'];self.assertEqual(hashlib.sha256(p.read_bytes()).hexdigest(),row['sourceHash'])
            with Image.open(p) as image:
                a,b,c,d=row['cropBox'];w,h=image.size;self.assertTrue(0<=a<c<=w and 0<=b<d<=h)
            self.assertFalse(row['identityFullyCompared'])
            self.assertEqual(row['rightsStatus'],'unconfirmed')

if __name__=='__main__':unittest.main()
