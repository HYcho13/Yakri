import unittest
from batch6_choa import parse

class ChoaPublicListTests(unittest.TestCase):
    def test_site_id_preserved_without_mfds_approval(self):
        text="<a href='?idx=326&page=1&bmain=view'><img src='/p.jpg'><p class='t-title bold'>약50mg&nbsp;</p></a>"
        row=parse(text,'https://example.test/list.asp')[0]
        self.assertEqual(row['productName'],'약50mg')
        self.assertNotIn('itemSeq',row)
        self.assertIn('idx=326',row['productPage'])

    def test_non_product_links_excluded(self):
        self.assertEqual(parse("<a href='?page=2'><img src='next.jpg'></a>",'https://example.test/'),[])

if __name__=='__main__':unittest.main()
