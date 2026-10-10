"""Resumable image review queue for linked Choa candidates, bounded batches."""
import argparse,json
from fetch import ROOT,fetch

def run(limit):
    rows=json.loads((ROOT/'choa_candidates.json').read_text())
    path=ROOT/'choa_image_access.json';prior=json.loads(path.read_text()) if path.exists() else []
    done={x['imageUrl'] for x in prior};new=0
    for row in rows:
        if not row['possibleItemSeqs'] or row['imageUrl'] in done:continue
        row=dict(row);row['imageAccess']=fetch(row['imageUrl'])
        if row['imageAccess'].get('status')==200:
            from PIL import Image
            try:
                with Image.open(ROOT/row['imageAccess']['file']) as im:
                    row['imageDimensions']=list(im.size)
                    row['visualReviewStatus']='oversized_deferred' if im.width*im.height>20000000 else 'pending'
            except Exception as error:row['decodeError']=str(error)
        prior.append(row);path.write_text(json.dumps(prior,ensure_ascii=False,indent=2));done.add(row['imageUrl']);new+=1
        print(new,row['productName'],row['imageAccess'].get('status'),flush=True)
        if row['imageAccess'].get('status') in [403,429] or 'stopped' in row['imageAccess'].get('error',''):break
        if new>=limit:break
    (ROOT/'choa_image_checkpoint.json').write_text(json.dumps({'imageReferencesChecked':len(prior),'remainingLinkedImageReferences':len({x['imageUrl'] for x in rows if x['possibleItemSeqs']}-done),'allVisualReviewsComplete':False},indent=2))

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--limit',type=int,default=24);run(p.parse_args().limit)
