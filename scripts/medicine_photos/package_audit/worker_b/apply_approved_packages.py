"""Export exact reviewed/authorized images to the existing app package contract."""
import argparse,hashlib,json
from datetime import date
from pathlib import Path
from fetch import ROOT

def approved_entries(bundle,identities,permissions,today=None):
    today=today or date.today()
    key=lambda r:(r.get('itemSeq'),r.get('imageUrl'),r.get('sourceHash'))
    identity={key(r):r for r in identities}
    rights={key(r):r for r in permissions}
    output=[];pending=[]
    for row in bundle:
        code=key(row);i=identity.get(code,{});r=rights.get(code,{});reasons=[]
        if not i.get('identityApproved') or not all(i.get('checks',{}).get(x) is True for x in ['code','name','manufacturer','strength','dosageForm','packageQuantity']) or not i.get('evidenceFile'):reasons.append('identity_review_incomplete')
        if not r.get('rightsApproved') or r.get('appDisplayAllowed') is not True or r.get('cacheAllowed') is not True or not r.get('evidenceFile') or not r.get('rightsHolder') or not r.get('reviewedAt'):reasons.append('public_app_permission_missing')
        if r.get('expiresAt'):
            try:
                if date.fromisoformat(r['expiresAt'])<today:reasons.append('permission_expired')
            except ValueError:reasons.append('invalid_permission_expiry')
        if not row['imageUrl'].startswith('https://') or not row['sourceUrl'].startswith('https://'):reasons.append('insecure_source')
        if not row.get('width') or not row.get('height') or not row.get('originalFile') or not row.get('sourceHash'):reasons.append('original_metadata_missing')
        if reasons:pending.append(dict(itemSeq=row['itemSeq'],imageUrl=row['imageUrl'],reasons=reasons));continue
        entry=dict(itemSeq=row['itemSeq'],imageUrl=row['imageUrl'],sourceUrl=row['sourceUrl'],rightsEvidence=r['evidenceFile'],reviewedAt=i['reviewedAt'],packageLabel=i['packageLabel'],width=row['width'],height=row['height'])
        # Full-original display remains possible when cropping is not permitted.
        if r.get('cropAllowed') is True and row.get('crop'):entry['crop']=row['crop']
        output.append(entry)
    return output,pending

def merge_existing(existing,approved):
    result=dict(existing);items={}
    for r in existing['items']+approved:items[(r['itemSeq'],r['imageUrl'])]=r
    result['items']=list(items.values());return result

def run(apply=False):
    bundle=json.loads((ROOT/'app_review_bundle.json').read_text())['items']
    identity=json.loads((ROOT/'identity_approvals.json').read_text());rights=json.loads((ROOT/'rights_approvals.json').read_text())
    for row in bundle:
        assert hashlib.sha256((ROOT/row['originalFile']).read_bytes()).hexdigest()==row['sourceHash']
    approved,pending=approved_entries(bundle,identity,rights)
    manifest=ROOT.parents[3]/'apps/patient_app/assets/data/medicine_package_photos.json'
    # ROOT is repository/scripts/medicine_photos/package_audit/worker_b.
    existing=json.loads(manifest.read_text());merged=merge_existing(existing,approved)
    (ROOT/'approved_app_manifest.json').write_text(json.dumps(dict(schemaVersion=1,items=approved),ensure_ascii=False,indent=2))
    (ROOT/'app_registration_pending.json').write_text(json.dumps(pending,ensure_ascii=False,indent=2))
    wrote=False
    if apply and approved:
        manifest.write_text(json.dumps(merged,ensure_ascii=False,indent=2)+'\n');wrote=True
    report=dict(reviewedItems=len({r['itemSeq'] for r in bundle}),reviewedImageVariants=len(bundle),identityComparedItems=len({r['itemSeq'] for r in identity if r.get('identityApproved')}),rightsApprovedItems=len({r['itemSeq'] for r in rights if r.get('rightsApproved')}),appEligibleItems=len({r['itemSeq'] for r in approved}),existingAppItems=len({r['itemSeq'] for r in existing['items']}),appManifestWritten=wrote,pendingVariants=len(pending))
    (ROOT/'app_registration_summary.json').write_text(json.dumps(report,ensure_ascii=False,indent=2));print(json.dumps(report,ensure_ascii=False))

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--apply',action='store_true');run(p.parse_args().apply)
