import unittest
import json
import hashlib
from batch9_dongsung import parse
from fetch import ROOT

class DongsungParsingTests(unittest.TestCase):
    def test_commented_legacy_image_not_selected(self):
        t='<a href="product_detail.php?idx=9"><!--<img src="old.jpg" alt="다른약 이미지">--><img src="real.jpg" alt="약3% 제품이미지"></a>'
        row=parse(t,'https://example.test/list.php')[0]
        self.assertEqual(row['imageUrl'],'https://example.test/real.jpg')
        self.assertEqual(row['productName'],'약3%')
        self.assertNotIn('itemSeq',row)

    def test_generic_recommendation_label_not_linked(self):
        t='<a href="product_detail.php?idx=9"><img src=/x.jpg alt="제품이미지"></a>'
        self.assertEqual(parse(t,'https://example.test/'),[])

    def test_all_downloads_reviewed_without_pill_crop(self):
        rows=json.loads((ROOT/'dongsung_visual_reviews.json').read_text())
        self.assertEqual(len(rows),74)
        self.assertEqual(sum(r['photoType']=='pill_only' for r in rows),45)
        self.assertTrue(all(not r.get('cropBox') and not r['normalPackagingItemCountEligible'] for r in rows if r['photoType']=='pill_only'))
        self.assertEqual(len({c for r in rows if r['normalPackagingItemCountEligible'] for c in r['possibleItemSeqs']}),26)

    def test_crop_bounds_and_original_integrity(self):
        for row in json.loads((ROOT/'dongsung_visual_reviews.json').read_text()):
            self.assertEqual(hashlib.sha256((ROOT/row['originalFile']).read_bytes()).hexdigest(),row['sourceHash'])
            self.assertFalse(row['identityFullyCompared'])
            self.assertEqual(row['rightsStatus'],'unconfirmed')
            if row.get('cropBox'):
                a,b,c,d=row['cropBox'];w,h=row['imageDimensions']
                self.assertTrue(0<=a<c<=w and 0<=b<d<=h)

if __name__=='__main__':unittest.main()
