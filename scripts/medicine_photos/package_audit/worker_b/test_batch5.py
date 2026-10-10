import unittest
import hashlib
import json
from fetch import ROOT
from PIL import Image
from batch5_koreapharma import parse
from batch5_aju import parse as aju_parse

class PublicListTests(unittest.TestCase):
    def test_crop_candidates_preserve_original_bytes(self):
        for filename in ['batch5_packaging_reviews.json','batch5_austin_reviews.json']:
            for row in json.loads((ROOT/filename).read_text()):
                data=(ROOT/row['originalFile']).read_bytes()
                self.assertEqual(hashlib.sha256(data).hexdigest(),row['sourceHash'])
                if row['normalPackagingItemCountEligible']:
                    with Image.open(ROOT/row['originalFile']) as image:
                        a,b,c,d=row['cropBox'];w,h=image.size
                        self.assertTrue(0<=a<c<=w and 0<=b<d<=h)
                else:
                    self.assertNotIn('cropBox',row)

    def test_korea_placeholder_excluded(self):
        t='<a href="info_view.php?p_idx=1"><img src="no_img_list.jpg"><i class="tit">약</i></a>'
        self.assertEqual(parse(t,'https://example.test/'),[])

    def test_korea_strength_is_kept(self):
        t='<a href="info_view.php?p_idx=1"><img src="x.jpg"><i class="tit">정50밀리그램</i></a>'
        row=parse(t,'https://example.test/')[0]
        self.assertEqual(row['productName'],'정50밀리그램')
        self.assertNotIn('itemSeq',row)

    def test_aju_css_thumbnail_and_name(self):
        t='<a href="/?bmode=view&amp;idx=123"><div style="background-image: url(&quot;https://cdn.example/x.jpg&quot;)"></div><div class="title title-block"><em>공지</em>[전문] 제품50밀리그램</div></a>'
        row=aju_parse(t)[0]
        self.assertEqual(row['productName'],'제품50밀리그램')
        self.assertEqual(row['imageUrl'],'https://cdn.example/x.jpg')
        self.assertNotIn('itemSeq',row)

if __name__=='__main__':unittest.main()
