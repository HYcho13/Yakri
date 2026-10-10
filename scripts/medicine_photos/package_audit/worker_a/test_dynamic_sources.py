import json
import unittest
from extract_candidates import extract, background_url

class DynamicSourcesTest(unittest.TestCase):
    def test_css_parentheses_preserved(self):
        self.assertEqual(background_url("background:url('/box(1).jpg')"), '/box(1).jpg')
        self.assertEqual(background_url('background:url(/box.jpg)'), '/box.jpg')
    def test_ilyang_excludes_food_and_keeps_dose(self):
        rows=extract("https://home.ilyang.co.kr/api/product/information?pageNo=1",json.dumps({"data":[{"id":1,"name":"약10mg","category_sub_name":"전문"},{"id":2,"name":"홍삼","category_sub_name":"식품"}]}))
        self.assertEqual(len(rows),1)
        self.assertEqual(rows[0]["productLabel"],"약10mg")
        self.assertEqual(rows[0]["imageUrl"],"https://home.ilyang.co.kr/download/information/1")
    def test_theu_background_only_product_card(self):
        rows=extract("https://www.theu.co.kr/product/list_ajax.php?page=1","<a class='item'><span class='tag'>전문의약품</span><div class='pic' style=\"background-image:url('/upload/box.png')\"></div><span class='txt1'>약5mg</span></a><div style=\"background-image:url('/upload/logo.png')\"></div>")
        self.assertEqual(len(rows),1)
        self.assertTrue(rows[0]["imageUrl"].endswith("box.png"))
    def test_ilhwa_only_medicine_sections(self):
        html="<div data-product-properties='"+json.dumps({"idx":5,"name":"약","image_url":"https://cdn.imweb.me/upload/box.png"})+"'></div>"
        self.assertEqual(len(extract("https://www.ilhwa.co.kr/140?page=1",html)),1)
        self.assertEqual(extract("https://www.ilhwa.co.kr/202",html),[])
