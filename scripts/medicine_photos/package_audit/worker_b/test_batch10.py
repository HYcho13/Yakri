import unittest
import hashlib,json
from fetch import ROOT
from batch10_hanwha import parse

class HanwhaParsingTests(unittest.TestCase):
    def test_name_comes_from_product_label_and_strength_preserved(self):
        text='<a href="../sub_product/pro_view.php?idx=12&cate=0001_"><img src="../uploaddata/p.jpg"><p class="cate">기타</p><p class="name">약 10mg, 20mg</p></a>'
        row=parse(text,'https://www.hwpharm.com/sub_product/list.php')[0]
        self.assertEqual(row['productName'],'약 10mg, 20mg')
        self.assertEqual(row['productPage'],'https://www.hwpharm.com/sub_product/pro_view.php?idx=12')
        self.assertIn('cate=',row['observedProductPage'])
        self.assertNotIn('itemSeq',row)

    def test_comments_and_nonproduct_images_excluded(self):
        text='<!--<a href="pro_view.php?idx=1"><img src="wrong.jpg"><p class="name">Wrong</p></a>--><a href="/home"><img src="logo.jpg"><p class="name">Logo</p></a>'
        self.assertEqual(parse(text,'https://www.hwpharm.com/'),[])

    def test_mixed_strength_and_ambiguous_images_never_counted(self):
        rows=json.loads((ROOT/'hanwha_visual_reviews.json').read_text())
        self.assertEqual(len(rows),60)
        self.assertEqual(sum(r['normalPackagingItemCountEligible'] for r in rows),46)
        for r in rows:
            if len(r['possibleItemSeqs'])>1:
                self.assertFalse(r['normalPackagingItemCountEligible'])
                self.assertNotIn('cropBox',r)
            self.assertFalse(r['identityFullyCompared'])
            self.assertEqual(r['rightsStatus'],'unconfirmed')

    def test_original_hashes_and_crop_coordinates(self):
        for r in json.loads((ROOT/'hanwha_visual_reviews.json').read_text()):
            self.assertEqual(hashlib.sha256((ROOT/r['originalFile']).read_bytes()).hexdigest(),r['sourceHash'])
            if r.get('cropBox'):
                a,b,c,d=r['cropBox'];w,h=r['imageDimensions']
                self.assertTrue(0<=a<c<=w and 0<=b<d<=h)
