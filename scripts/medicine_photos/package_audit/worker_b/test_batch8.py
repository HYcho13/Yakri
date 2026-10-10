import unittest
from batch8_yuyu import parse

class YuyuPublicParsingTests(unittest.TestCase):
    def test_product_strength_and_original_source_preserved(self):
        t='<a href="/ko/productInfo/productView/18/"><img src="/media/p.jpg"><p class="tit ns500">약 10mg</p></a>'
        row=parse(t,'https://yuyu.co.kr/ko/productInfo/productList/')[0]
        self.assertEqual(row['productName'],'약 10mg')
        self.assertNotIn('itemSeq',row)
        self.assertEqual(row['imageUrl'],'https://yuyu.co.kr/media/p.jpg')

    def test_navigation_is_not_product(self):
        self.assertEqual(parse('<a href="?page=2">2</a>','https://example.test/'),[])

if __name__=='__main__':unittest.main()
