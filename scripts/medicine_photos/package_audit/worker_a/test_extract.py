import unittest
from extract_candidates import extract, candidate_key


class ProductCardTest(unittest.TestCase):
    def test_nested_hutecs_card_preserves_name(self):
        rows = extract('https://hutecs.co.kr/list', '<li class="gall_li"><ul><li><a href="/view"><img src="/data/file/a.jpg"></a></li><li><a class="sub-t">약 10밀리그램</a></li></ul></li>')
        self.assertEqual(rows[0]['productLabel'], '약 10밀리그램')
        self.assertEqual(rows[0]['productUrl'], 'https://hutecs.co.kr/view')

    def test_whanin_and_unimed_product_cards(self):
        rows = extract('https://www.whanin.com/_product/list.php', '<li><dl><dt><a href="/view"><img src="/_data/product/a.jpg"></a>가스몬정</dt></dl></li>')
        self.assertEqual(rows[0]['productLabel'], '가스몬정')
        rows = extract('https://www.unimed.co.kr/products', '<li><a href="/products_view?prodNo=1"><span><img src="http://erp.unimed.co.kr/ProdImage/a.png"></span>전문의약품 가스모빌정</a></li>')
        self.assertEqual(rows[0]['productLabel'], '가스모빌정')

    def test_nice_filters_food_and_reyon_keeps_product_title(self):
        html = '<li><a href="/v"><img src="/d_fileinfo/img/a.jpg"><div class="ico_type">식품</div><p class="t1">식품 이름</p></a></li>'
        self.assertEqual(extract('https://www.nicepharma.com/product/', html), [])
        html = html.replace('식품', '일반 의약품').replace('이름', '약')
        self.assertEqual(len(extract('https://www.nicepharma.com/product/', html)), 1)
        html = '<li><img src="/webfile/product/a.jpg"><div class="prd_tit">약 10mg</div></li>'
        self.assertEqual(extract('https://www.reyonpharm.co.kr/ko/product/productList.do', html)[0]['productLabel'], '약 10mg')

    def test_dongwha_navigation_icons_are_excluded(self):
        html = '<li><a href="/product/pharm_search1.asp"><img src="/product/images/icon03.gif" alt="약국찾기"></a></li>'
        self.assertEqual(extract('https://www.dong-wha.co.kr/product/list_sub.asp', html), [])

    def test_cmg_food_is_not_a_medicine_candidate(self):
        html = '<li><a href="/view"><img src="/upload/product/a.png"><span class="product_card_tag">건강기능식품</span><p class="product_card_name">식품</p></a></li>'
        self.assertEqual(extract('https://www.cmgpharma.co.kr/product/list', html), [])
        html = html.replace('건강기능식품', '전문의약품')
        self.assertEqual(len(extract('https://www.cmgpharma.co.kr/product/list', html)), 1)

    def test_unlabelled_image_is_not_a_product(self):
        self.assertEqual(extract('https://hutecs.co.kr/list', '<li class="gall_li"><img src="/data/file/logo.jpg"></li>'), [])

    def test_equivalent_unit_spelling_keeps_dose_and_form_distinct(self):
        self.assertEqual(candidate_key('약정 10mg'), candidate_key('약정10밀리그램(성분)'))
        self.assertNotEqual(candidate_key('약정 10mg'), candidate_key('약정100mg'))
        self.assertNotEqual(candidate_key('약정 10mg'), candidate_key('약캡슐10mg'))
