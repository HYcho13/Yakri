import unittest
from batch4_samples import parse

class SampleParsingTests(unittest.TestCase):
    def test_placeholder_is_not_photo(self):
        text='<a href="?shop_mode=view&p_idx=3"><img src="no_img_prolist.jpg"></a>'
        self.assertEqual(parse(text,'https://example.test/','위더스제약(주)'),[])

    def test_site_id_is_not_item_code(self):
        text='<a href="/goods/view/18?goodsno=1"><img src="/photo.jpg"><p>제품</p></a>'
        row=parse(text,'https://example.test/','진양제약(주)')[0]
        self.assertEqual(row['productName'],'제품')
        self.assertNotIn('itemSeq',row)
        self.assertEqual(row['imageUrl'],'https://example.test/photo.jpg')

if __name__=='__main__':
    unittest.main()
