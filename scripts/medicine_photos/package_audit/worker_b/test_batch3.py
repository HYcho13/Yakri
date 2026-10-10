import json
import unittest
from pathlib import Path
from batch3_catalog import parse
from batch_dongkoo import parse as parse_dongkoo

ROOT=Path(__file__).parent


class Batch3Tests(unittest.TestCase):
    def test_real_src_not_onerror_placeholder(self):
        text='''<a href="product_view.asp?idx=1"><img src="/product/1.jpg" onerror="this.src='/img/no_img.jpg'" alt="제품정"></a>'''
        row=parse(text,'https://www.jeilpharm.co.kr/jeilpharm/product_search.asp','제일약품(주)')[0]
        self.assertEqual(row['imageUrl'],'https://www.jeilpharm.co.kr/product/1.jpg')

    def test_placeholder_excluded(self):
        text='<a href="product_view.asp?idx=1"><img src="/img/no_img.jpg" alt="제품정"></a>'
        self.assertEqual(parse(text,'https://www.jeilpharm.co.kr/','제일약품(주)'),[])

    def test_dongkoo_site_id_not_item_code(self):
        text='<a href="/kor/product/view/261?"><img src="/uploads/product/a.jpg"><strong>제품캡슐</strong></a>'
        rows,_=parse_dongkoo(text,'https://www.dongkoo.com/kor/product/list')
        self.assertEqual(rows[0]['siteProductId'],'261')
        self.assertNotIn('itemSeq',rows[0])

    def test_frozen_ownership(self):
        rows=json.loads((ROOT/'manufacturer_work_queue.json').read_text())
        self.assertEqual([r['sourceRow'] for r in rows],list(range(2,335,2)))
        self.assertTrue(all(r['owner']=='worker_b' for r in rows))


if __name__=='__main__':unittest.main()
