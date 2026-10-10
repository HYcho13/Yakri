import unittest
from audit import Page, normalize
from site_adapters import extract
from coverage import build, deduplicate


class PackageDiscoveryTests(unittest.TestCase):
    def test_lazy_image_and_source_label_are_preserved(self):
        page = Page()
        page.feed('<img src="placeholder.gif" data-src="/box.jpg" alt="약 10mg 20정"><a href="/product/1">상세</a>')
        self.assertEqual(page.images, [('/box.jpg', '약 10mg 20정')])
        self.assertEqual(page.links, ['/product/1'])

    def test_daewon_caption_labels_only_product_image(self):
        html = '<figure><a href="detail.jsp?PRD_NO=1"><img src="/upload/product/a.jpg" alt="img01"><h3>약 10mg</h3></a></figure><input name="Page" value="3">'
        images, links = extract('https://www.daewonpharm.com/products/sub02_01.jsp?lang=1', html)
        self.assertEqual(images, [('/upload/product/a.jpg', '약 10mg')])
        self.assertEqual(len(links), 4)
        self.assertIn('Page=3', links[-1])

    def test_dongwha_navigation_preserves_product_code(self):
        html = "<li><a onclick=\"view('730','20','23');\"><img src='/product/pimage/a.jpg' alt='큐립연고'></a></li><a href='javascript:page(4);'>4</a>"
        images, links = extract('https://www.dong-wha.co.kr/product/list_sub.asp?b=20', html)
        self.assertEqual(images, [('/product/pimage/a.jpg', '큐립연고')])
        self.assertIn('t_idx=730', links[0])
        self.assertIn('t_page=4', links[1])
        self.assertEqual(extract('https://other.example/product/list_sub.asp', html), ([], []))

    def test_coverage_does_not_count_duplicates_or_unapproved_candidates(self):
        items = [{'itemSeq': '1', 'name': '약', 'manufacturer': '제조사'},
                 {'itemSeq': '2', 'name': '다른약', 'manufacturer': '제조사'}]
        candidates = [{'possibleItemSeqs': ['1']}, {'possibleItemSeqs': ['1', 'unknown']}]
        rows, summary = build(items, candidates, [{'itemSeq': '1', 'photoType': 'box'}], [])
        self.assertEqual(summary['linkedCandidateItems'], 1)
        self.assertEqual(summary['publishedItems'], 0)
        self.assertEqual(summary['remainingToTarget'], 2)
        self.assertEqual(rows[1]['status'], 'not_found_in_current_discovery')

    def test_generic_detail_alt_cannot_erase_named_list_match(self):
        records = [dict(manufacturer='회사', imageUrl='https://example.org/a.jpg', alt='약', possibleItemSeqs=['1']),
                   dict(manufacturer='회사', imageUrl='https://example.org/a.jpg', alt='', possibleItemSeqs=[])]
        result = deduplicate(records)
        self.assertEqual(result[0]['possibleItemSeqs'], ['1'])
        self.assertEqual(result[0]['alt'], '약')
        records.append(dict(manufacturer='회사', imageUrl='https://example.org/a.jpg', alt='다른약', possibleItemSeqs=['2']))
        self.assertEqual(deduplicate(records)[0]['identityStatus'], 'ambiguous_same_image_multiple_items')

    def test_normalization_preserves_strength_and_package_numbers(self):
        self.assertEqual(normalize('약 10 밀리그람'), normalize('약10밀리그램'))
        self.assertNotEqual(normalize('약10밀리그램'), normalize('약20밀리그램'))
        self.assertNotEqual(normalize('약10정'), normalize('약20정'))


if __name__ == '__main__':
    unittest.main()
