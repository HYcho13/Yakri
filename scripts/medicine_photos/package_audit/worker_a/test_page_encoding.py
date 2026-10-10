import unittest
from fetch_pages import decode_page
class EncodingTest(unittest.TestCase):
    def test_legacy_korean_without_header(self):
        self.assertEqual(decode_page('신풍제약 제품정보'.encode('cp949'))[0], '신풍제약 제품정보')
    def test_utf8_kept(self):
        self.assertEqual(decode_page('약품'.encode('utf-8'))[0], '약품')
    def test_meta_charset(self):
        text='<meta charset=euc-kr>약품'
        self.assertEqual(decode_page(text.encode('euc-kr'))[0], text)
