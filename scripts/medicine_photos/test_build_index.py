import unittest
from unittest.mock import MagicMock,patch
from urllib.error import HTTPError
from build_index import build,official_url
from verify_images import check
class IndexTests(unittest.TestCase):
 def test_unverified_and_foreign_images_are_excluded(self):
  rows=[dict(itemSeq='202000001',itemName='검증품',entpName='제조사',itemImage='https://other.test/a')]
  items,_=build(rows,[],{'https://other.test/a':True});self.assertEqual(items[0]['imageUrl'],'')
  self.assertEqual(official_url('https://user:pass@nedrug.mfds.go.kr/a'),'')
 def test_only_official_insurance_codes_join(self):
  row=dict(ITEM_SEQ='202000001',ITEM_NAME='검증품',ENTP_NAME='제조사',EDI_CODE='123456789;987654321',ITEM_IMAGE='https://nedrug.mfds.go.kr/a')
  items,_=build([], [row], {'https://nedrug.mfds.go.kr/a':True});self.assertEqual(items[0]['insuranceCodes'],['123456789','987654321'])
 def test_conflicting_code_owners_cannot_auto_join(self):
  rows=[dict(ITEM_SEQ=id,ITEM_NAME=id,EDI_CODE='123456789') for id in ['202000001','202000002']]
  items,conflicts=build([],rows,{});self.assertEqual(conflicts,['123456789']);self.assertTrue(all(not i['insuranceCodes'] for i in items))
 def test_conflicting_identity_and_malformed_codes_stop_import(self):
  with self.assertRaises(ValueError):build([], [dict(ITEM_SEQ='202000001',ITEM_NAME='품목',EDI_CODE='8801234567890')], {})
  with self.assertRaises(ValueError):build([dict(itemSeq='202000001',itemName='A')],[dict(ITEM_SEQ='202000001',ITEM_NAME='B')],{})
 def test_image_server_requires_app_client_header(self):
  def server(request,**kwargs):
   if request.get_header('User-agent')!='YakRi/1.0':raise HTTPError(request.full_url,403,'client rejected',{},None)
   response=MagicMock();response.__enter__.return_value=response;response.read.return_value=b'\xff\xd8\xff\xe1';response.status=200;response.headers={'Content-Type':'image/jpeg'};return response
  with patch('verify_images.urllib.request.urlopen',side_effect=server):self.assertTrue(check('https://nedrug.mfds.go.kr/example')['validImage'])
 def test_rate_limit_stops_retry_and_preserves_official_photo_reference(self):
  url='https://nedrug.mfds.go.kr/example'
  with patch('verify_images.urllib.request.urlopen',side_effect=HTTPError(url,429,'rate limited',{},None)) as server:
   result=check(url);self.assertEqual(server.call_count,1);self.assertEqual(result['status'],429)
  items,_=build([dict(itemSeq='202000001',itemName='검증품',itemImage=url)],[],{url:result})
  self.assertEqual(items[0]['imageUrl'],url);self.assertEqual(items[0]['photoStatus'],'pending')
if __name__=='__main__':unittest.main()
