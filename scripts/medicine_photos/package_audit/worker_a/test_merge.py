import unittest
from merge_checks import merge_rows

def row(url,status):
    return {'imageUrl':url,'productLabel':'약','status':status}

class MergeTest(unittest.TestCase):
    def test_existing_review_order_and_valid_result_preserved(self):
        base=[row('a','valid_image'),row('b','failed')]
        merged=merge_rows(base,[[row('c','valid_image'),row('a','failed'),row('b','valid_image')]])
        self.assertEqual([r['imageUrl'] for r in merged],['a','b','c'])
        self.assertTrue(all(r['status']=='valid_image' for r in merged))

    def test_repeated_merge_is_idempotent(self):
        batch=[row('a','valid_image')]
        self.assertEqual(merge_rows(batch,[batch]),batch)

if __name__=='__main__':
    unittest.main()
