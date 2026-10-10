import hashlib,json,unittest
from PIL import Image
from fetch import ROOT

class YuyuReviewIntegrityTests(unittest.TestCase):
    def test_ambiguous_links_never_counted(self):
        rows=json.loads((ROOT/'yuyu_visual_reviews.json').read_text())
        for row in rows:
            if len(row['possibleItemSeqs'])!=1 or row['index']==64:
                self.assertFalse(row['normalPackagingItemCountEligible'])
                self.assertNotIn('cropBox',row)

    def test_original_and_crop_bounds_preserved(self):
        for row in json.loads((ROOT/'yuyu_visual_reviews.json').read_text()):
            path=ROOT/row['originalFile'];self.assertEqual(hashlib.sha256(path.read_bytes()).hexdigest(),row['sourceHash'])
            if 'cropBox' in row:
                with Image.open(path) as image:
                    a,b,c,d=row['cropBox'];w,h=image.size;self.assertTrue(0<=a<c<=w and 0<=b<d<=h)
            self.assertFalse(row['identityFullyCompared'])
            self.assertEqual(row['rightsStatus'],'unconfirmed')

if __name__=='__main__':unittest.main()
