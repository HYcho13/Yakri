import unittest
from batch_huons import parse_products


class HuonsParserTests(unittest.TestCase):
    def test_product_title_only_not_therapeutic_label(self):
        text = '''<a href="home.php?go=item.view&amp;num=1"><img src='../file/item/1.jpg'><p class="tit">제품150mg</p><p class="tit-sub">효능군</p></a><a href='home.php?go=item.list&start=20'>2</a>'''
        rows, offsets = parse_products(text, 'https://www.huons.com/kor/home.php?go=item.list')
        self.assertEqual(rows[0]['productName'], '제품150mg')
        self.assertEqual(rows[0]['imageUrl'], 'https://www.huons.com/file/item/1.jpg')
        self.assertEqual(rows[0]['siteProductId'], '1')
        self.assertEqual(offsets, [20])

    def test_logo_not_product(self):
        rows, _ = parse_products('<a href="/"><img src="logo.jpg"></a>', 'https://www.huons.com/')
        self.assertEqual(rows, [])

    def test_missing_photo_not_placeholder_substitution(self):
        rows, _ = parse_products('<a href="home.php?go=item.view&num=2"><p class="tit">제품</p></a>', 'https://www.huons.com/')
        self.assertEqual(rows, [])


if __name__ == '__main__': unittest.main()
