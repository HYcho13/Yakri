import unittest
from extract_candidates import extract

class NewSourceTest(unittest.TestCase):
    def test_sinsin_only_labelled_product_with_detail(self):
        html = "<div class='swiper-slide'><img src='/storage/product/actual.png' alt='실제약'><a href='/product/view.php?board_id=13'>보기</a></div>"
        row = extract('https://www.sinsinpas.net/', html)[0]
        self.assertEqual(row['productLabel'], '실제약')
        self.assertEqual(row['imageUrl'], 'https://www.sinsinpas.net/storage/product/actual.png')
        self.assertEqual(extract('https://www.sinsinpas.net/', html.replace('/storage/product/', '/icons/')), [])
        self.assertEqual(extract('https://www.sinsinpas.net/', html.replace('/product/view.php?', '/news/view.php?')), [])
    def test_telcon_excludes_placeholder_and_home(self):
        card = "<a class='av-masonry-entry' href='?p=1'><div class='av-masonry-image-container' style=\"background-image:url('/wp-content/uploads/{file}')\"></div><h3>실제약</h3></a>"
        html = card.format(file='a.jpg') + card.format(file='no-image-66.jpg')
        self.assertEqual(len(extract('http://telcon-pharm.com/?page_id=3697', html)), 1)
        self.assertEqual(extract('http://telcon-pharm.com/', html), [])
    def test_saehan_excludes_food(self):
        html = "<div class='box'><a href='view.php?idx=1'><img src='/data/goodsImages/a.png'><dl><dt>실제약</dt></dl></a></div>"
        self.assertEqual(len(extract('http://www.shpharm.co.kr/kor/product/list.php?gubun=1', html)), 1)
        self.assertEqual(extract('http://www.shpharm.co.kr/kor/product/list.php?gubun=2', html), [])
    def test_dongbang_only_labelled_finished_medicines(self):
        html = "<li><img src='/theme/sample20/img/e2_img1_1.jpg'><p>실제약</p></li><li><img src='/theme/sample20/img/e2_img3_1.jpg'></li>"
        self.assertEqual(len(extract('https://www.dongbangftl.com/bbs/board.php?bo_table=e2', html)), 1)
        self.assertEqual(extract('https://www.dongbangftl.com/bbs/board.php?bo_table=e1', html), [])
    def test_optus_uses_title_not_reused_alt(self):
        html = "<div class='thum'><img src='/img/pro_pd/a.png' alt='잘못된약'><h5 class='title'>실제약</h5></div>"
        self.assertEqual(extract('http://www.optuspharm.com/sub/pro_pd.php', html)[0]['productLabel'], '실제약')
        self.assertEqual(extract('http://www.optuspharm.com/sub/product.php', html), [])

    def test_corepharm_background_not_blank_placeholder(self):
        html = "<dl><a href='?ptype=view&prdcode=1'><img src='/blank.png' style=\"background-image:url('/admin/data/product2/a.png')\"><h4>실제약</h4></a></dl>"
        row = extract('https://www.corepharm.com/product/product.php', html)[0]
        self.assertEqual(row['imageUrl'], 'https://www.corepharm.com/admin/data/product2/a.png')
        self.assertEqual(extract('https://www.corepharm.com/product/health.php', html), [])

    def test_lg_only_life_sciences_product_images(self):
        html = "<li><a class='product-detail-anchor' title='약정' href='/product/drug'><img src='/upload/file/product/1/kr/a.jpg'></a></li>"
        self.assertEqual(extract('https://www.lgchem.com/product/life-sciences?lang=ko_KR', html)[0]['productLabel'], '약정')
        self.assertEqual(extract('https://www.lgchem.com/product/petrochemicals', html), [])

    def test_green_excludes_devices_and_quasi_drugs(self):
        card = "<li><a href='/product/product_view/1'><div class='img-zone' style=\"background:url('/uploads/product/a.jpg')\"></div><span class='cate'>{kind}</span><div class='tit'>제품</div></a></li>"
        url = 'http://www.greenpharmaceutical.co.kr/product/product_list'
        self.assertEqual(len(extract(url, card.format(kind='일반의약품'))), 1)
        self.assertEqual(extract(url, card.format(kind='의약외품') + card.format(kind='의료기기')), [])

    def test_huvist_excludes_food_and_home_thumbnails(self):
        html = "<li><a href='view.php?id=1'><img src='/data/product/a.jpg' alt='약정'></a></li>"
        self.assertEqual(len(extract('http://www.huvist.co.kr/sub02/list2.php?ca_id=10', html)), 1)
        self.assertEqual(extract('http://www.huvist.co.kr/sub02/list2.php?ca_id=40', html), [])
        self.assertEqual(extract('http://www.huvist.co.kr/index.php', html), [])

    def test_syntex_excludes_food_and_test_entries(self):
        html = "<li><a href='?wr_id=1'><img src='/data/file/s3_2/a.jpg'></a><p class='subject'>약과립</p></li><li><img src='/data/file/s3_2/b.jpg'><p class='subject'>test</p></li>"
        self.assertEqual([r['productLabel'] for r in extract('http://www.syntex.co.kr/bbs/board.php?bo_table=s3_2', html)], ['약과립'])
        self.assertEqual(extract('http://www.syntex.co.kr/bbs/board.php?bo_table=s3_5', html), [])

    def test_samnam_uses_whole_product_table(self):
        html = "<table class='webzine_type2'><tr><td><a href='?com_board_idx=1'><img src='/bizdemo/component/board/board_18/a.jpg'></a></td><td><span class='news_title'>약정10mg</span></td></tr></table>"
        rows = extract('http://www.samnam51.com/default/mp3/mp3_sub1.php', html)
        self.assertEqual(rows[0]['productLabel'], '약정10mg')

    def test_kuhnil_excludes_other_products_and_missing_images(self):
        html = "<div class='product_box'><a href='product_view.php?prd_idx=1'><div class='img_box' style=\"background-image:url('./_upload/product/a.png')\"></div><h3>약정</h3></a></div><div class='product_box'><a href='product_view.php?prd_idx=2'><div class='img_box'></div><h3>사진없음</h3></a></div>"
        self.assertEqual(len(extract('http://www.kuhnil.co.kr/product_list.php?prd_cate=metier', html)), 1)
        self.assertEqual(extract('http://www.kuhnil.co.kr/product_list.php?prd_cate=etc', html), [])

    def test_cellixx_label_in_sibling_div(self):
        html = "<li><a href='?bo_table=product&wr_id=1'><img src='/data/file/product/a.png'><div class='font-medium truncate'>약정</div></a></li>"
        self.assertEqual(extract('https://cellixx.com/bbs/board.php?bo_table=product', html)[0]['productLabel'], '약정')

    def test_binex_inactive_product_excluded(self):
        import json
        payload = json.dumps({'List':[{'productNameKr':'약정10mg','productImageFile':'https://bi-nex.com/upload/a.png','productActiveStatus':'Y'}, {'productNameKr':'중단약','productImageFile':'https://bi-nex.com/upload/b.png','productActiveStatus':'N'}]})
        rows = extract('https://bi-nex.com/api/controller/user/getProductByUser.php?page=1', payload)
        self.assertEqual([r['productLabel'] for r in rows], ['약정10mg'])

    def test_handok_only_medicine_sections(self):
        html = "<li><div onclick=\"location.href='/product/detail?idx=1';\"><img src='/uploads/product/a.jpg'></div><div class='title'>약정®10mg</div></li>"
        rows = extract('https://www.handok.co.kr/product/list/001/', html)
        self.assertEqual(rows[0]['productUrl'], 'https://www.handok.co.kr/product/detail?idx=1')
        self.assertEqual(extract('https://www.handok.co.kr/product/list/004/', html), [])

    def test_keeps_product_label_not_navigation(self):
        html = "<li><img src='/images/logo.png'><h5>회사</h5></li><li><a href='/kps/sub07/sub01.php?at=view&idx=1'><img src='/_upload/product/a.jpg'><h5>약정10mg</h5></a></li>"
        rows = extract('http://kpscorp.co.kr/kps/sub07/sub01.php', html)
        self.assertEqual(len(rows), 1)
        self.assertEqual(rows[0]['productLabel'], '약정10mg')

    def test_inno_home_relative_detail_uses_product_directory(self):
        html = "<li><a href='view?bpc_cd=P1&idx=1'><img src='/product/a.jpg'><strong class='title'>약정</strong></a></li>"
        rows = extract('https://www.inno-n.com/business/product', html)
        self.assertEqual(rows[0]['productUrl'], 'https://www.inno-n.com/business/product/view?bpc_cd=P1&idx=1')

    def test_pharmbio_excludes_non_medicines(self):
        card = "<div class='prod_item'><a href='/board/view/ph_pro/1'><div style=\"background:url('/uploads/board/ph_pro/a.jpg')\"></div></a><span class='prod_item_cate {kind}'></span><p class='subject'>약정10mg</p></div>"
        self.assertEqual(len(extract('https://www.pharmbio.co.kr/board/ph_pro', card.format(kind='c01'))), 1)
        self.assertEqual(extract('https://www.pharmbio.co.kr/board/ph_pro', card.format(kind='c10')), [])

    def test_etex_sibling_label_and_session_removal(self):
        html = "<table><tr><td><img src='/upload/catalogue/a.jpg'></td></tr><tr><td><a class='prd_tl' href='cg_view.html?cc=11&no=3&PHPSESSID=sample'>약정10mg</a></td></tr></table>"
        rows = extract('http://www.etexpharm.co.kr/modules/catalogue/cg_list.html?cc=11', html)
        self.assertEqual(rows[0]['productLabel'], '약정10mg')
        self.assertNotIn('PHPSESSID', rows[0]['productUrl'])
        self.assertEqual(extract('http://www.etexpharm.co.kr/modules/catalogue/cg_list.html?cc=14', html), [])

    def test_shinpoong_preserves_full_title(self):
        html = "<li><a href='?p_idx=3'><img src='/shop_sun/files/pro_img/list/a.jpg' title='약정50/1000밀리그램'></a><p>약정...</p></li>"
        rows = extract('https://www.shinpoong.co.kr/sub2/2_2.php?cate=0067_', html)
        self.assertEqual(rows[0]['productLabel'], '약정50/1000밀리그램')

    def test_pharmgen_only_observed_public_api(self):
        import json
        payload = json.dumps({'data': [{'id': 7, 'name': '약정10mg', 'titleImageLink': '/upload/prod/a.jpg'}]})
        rows = extract('http://175.121.227.133:8080/api/product/prescription?pageNum=1', payload)
        self.assertEqual(rows[0]['imageUrl'], 'http://www.pharmgenscience.com/upload/prod/a.jpg')
        self.assertEqual(extract('http://175.121.227.133:8080/api/product/health', payload), [])
