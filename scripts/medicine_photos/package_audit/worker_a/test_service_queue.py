import unittest
from service_queue import build_queue, build_easy_queue
class ServiceQueueTest(unittest.TestCase):
    def test_item_id_is_not_treated_as_insurance_code(self):
        c=[{'possibleItemSeqs':['202000001'],'imageUrl':'u','manufacturer':'m','productLabel':'약','productUrl':'p'}]
        im=[{'imageUrl':'u','status':'valid_image','localFile':'x'}]
        index=[{'itemSeq':'202000001','insuranceCodes':['640000001'],'name':'약'}]
        self.assertEqual(build_queue(c,im,index,{'202000001'}),[])
        self.assertEqual(build_queue(c,im,index,{'640000001'})[0]['serviceCode'],'640000001')
    def test_easy_snapshot_requires_same_manufacturer(self):
        c=[{'possibleItemSeqs':['195700020'],'imageUrl':'u','manufacturer':'m','productLabel':'약','productUrl':'p'}]
        im=[{'imageUrl':'u','status':'valid_image','localFile':'x'}]
        easy=[{'itemSeq':'195700020','itemName':'약','entpName':'other'}]
        self.assertEqual(build_easy_queue(c,im,easy),[])
        easy[0]['entpName']='m'
        self.assertEqual(build_easy_queue(c,im,easy)[0]['serviceCode'],'easy:195700020')

    def test_failed_download_is_not_queued(self):
        self.assertEqual(build_queue([{'imageUrl':'u'}],[{'imageUrl':'u','status':'failed'}],[],set()),[])
if __name__=='__main__':unittest.main()
