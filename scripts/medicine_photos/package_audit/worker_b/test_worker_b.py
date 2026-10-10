import unittest
import json
import tempfile
import time
from pathlib import Path
from unittest.mock import patch
import fetch as fetch_module
from harvest import norm, possible

class MatchingTests(unittest.TestCase):
    def test_name_is_candidate_not_approval(self):
        items = [{'itemSeq':'1', 'name':'시험정10밀리그램(성분)', 'manufacturer':'A'},
                 {'itemSeq':'2', 'name':'시험정20밀리그램(성분)', 'manufacturer':'A'},
                 {'itemSeq':'3', 'name':'시험정10밀리그램(성분)', 'manufacturer':'B'}]
        matches, status = possible('시험정10mg', 'A', items)
        self.assertEqual([row['itemSeq'] for row in matches], ['1'])
        self.assertIn('not_confirmed', status)
        matches, status = possible('시험정', 'A', items)
        self.assertEqual([row['itemSeq'] for row in matches], ['1','2'])
        self.assertIn('strength_variant_unconfirmed', status)
    def test_unrelated_name_does_not_link(self):
        self.assertEqual(possible('다른정', 'A', [{'itemSeq':'1','name':'시험정','manufacturer':'A'}])[0], [])
    def test_strength_is_not_removed_for_exact_match(self):
        self.assertNotEqual(norm('시험정10mg'), norm('시험정20mg'))

class FetchSafetyTests(unittest.TestCase):
    def check_no_request(self, ledger, stopped=None, robots=None):
        with tempfile.TemporaryDirectory(dir=fetch_module.ROOT) as directory:
            root = Path(directory)
            (root / 'requests.json').write_text(json.dumps(ledger))
            if stopped: (root / 'stopped_hosts.json').write_text(json.dumps(stopped))
            if robots: (root / 'robots').write_text(robots)
            with patch.object(fetch_module, 'ROOT', root), patch('urllib.request.urlopen') as network:
                result = fetch_module.fetch('https://example.test/product')
                network.assert_not_called()
                return result
    def test_robots_disallow_never_requests_product(self):
        result = self.check_no_request({'https://example.test/robots.txt':{'status':200,'host':'example.test','file':'robots'}}, robots='User-agent: *\nDisallow: /')
        self.assertEqual(result['error'], 'robots_disallow')
    def test_access_denial_and_manual_stop_never_retry(self):
        result = self.check_no_request({}, {'example.test':{'reason':'403'}})
        self.assertEqual(result['error'], 'host_stopped_manual_evidence')
        result = self.check_no_request({'https://example.test/robots.txt':{'status':403,'host':'example.test'}})
        self.assertEqual(result['error'], 'robots_unverified')
    def test_completed_request_is_cached(self):
        result = self.check_no_request({'https://example.test/product':{'status':200,'host':'example.test','cached':True}})
        self.assertTrue(result['cached'])
    def test_crawl_delay_defers_instead_of_burst(self):
        result = self.check_no_request({'https://example.test/robots.txt':{'status':200,'host':'example.test','file':'robots','checkedAt':time.strftime('%Y-%m-%dT%H:%M:%SZ',time.gmtime())}}, robots='User-agent: *\nAllow: /\nCrawl-delay: 60')
        self.assertEqual(result['error'], 'robots_crawl_delay_deferred')

if __name__ == '__main__': unittest.main()
