import copy,unittest
from datetime import date
from apply_approved_packages import approved_entries,merge_existing
from audit_usage_terms import plain

class RegistrationGateTests(unittest.TestCase):
    def setUp(self):
        self.row=dict(itemSeq='200702549',imageUrl='https://example.test/image',sourceUrl='https://example.test/product',sourceHash='original_hash',originalFile='original',width=500,height=500,crop=[.1,.1,.8,.8])
        self.identity=dict(itemSeq=self.row['itemSeq'],imageUrl=self.row['imageUrl'],sourceHash=self.row['sourceHash'],identityApproved=True,checks={k:True for k in ['code','name','manufacturer','strength','dosageForm','packageQuantity']},evidenceFile='identity_evidence.json',reviewedAt='2026-09-27',packageLabel='20mg · 28정')
        self.rights=dict(itemSeq=self.row['itemSeq'],imageUrl=self.row['imageUrl'],sourceHash=self.row['sourceHash'],rightsApproved=True,appDisplayAllowed=True,cacheAllowed=True,cropAllowed=True,evidenceFile='permission.pdf',rightsHolder='Manufacturer',reviewedAt='2026-09-27')
    def check(self,identity=None,rights=None):
        return approved_entries([self.row],[self.identity if identity is None else identity],[self.rights if rights is None else rights],date(2026,9,27))
    def test_official_site_and_copyright_are_not_permission(self):
        output,pending=self.check(rights=dict(evidenceFile='official copyright footer'))
        self.assertEqual(output,[]);self.assertIn('public_app_permission_missing',pending[0]['reasons'])
    def test_permission_for_different_hash_or_item_cannot_transfer(self):
        for patch in [{'sourceHash':'other'},{'itemSeq':'other'},{'imageUrl':'https://example.test/other'}]:
            self.assertEqual(self.check(rights={**self.rights,**patch})[0],[])
    def test_expired_permission_and_missing_code_review_block(self):
        self.assertEqual(self.check(rights={**self.rights,'expiresAt':'2026-09-26'})[0],[])
        i=copy.deepcopy(self.identity);i['checks']['code']=False
        self.assertEqual(self.check(identity=i)[0],[])
    def test_display_grant_without_crop_grant_preserves_full_image(self):
        output,_=self.check(rights={**self.rights,'cropAllowed':False})
        self.assertEqual(len(output),1);self.assertNotIn('crop',output[0])
    def test_merging_preserves_other_workers_entries(self):
        existing=dict(schemaVersion=1,items=[dict(itemSeq='other',imageUrl='https://example.test/other')]);before=copy.deepcopy(existing)
        approved,_=self.check();result=merge_existing(existing,approved)
        self.assertEqual(existing,before);self.assertEqual(result['items'][0],before['items'][0]);self.assertEqual(len(result['items']),2)
    def test_commented_legal_clauses_are_not_active_terms(self):
        self.assertEqual(plain('<!--permission granted-->Actual terms'),'Actual terms')

if __name__=='__main__':unittest.main()
