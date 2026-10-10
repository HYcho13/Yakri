"""Cached, serial public images for linked Dongsung medicine candidates."""
import json
from fetch import ROOT,fetch

def run():
    samples=json.loads((ROOT/'batch9_dongsung_sample_reviews.json').read_text());assert len(samples)>=3 and all(x['reviewed'] for x in samples)
    rows=json.loads((ROOT/'dongsung_candidates.json').read_text());path=ROOT/'dongsung_image_access.json';out=json.loads(path.read_text()) if path.exists() else [];done={x['imageUrl'] for x in out}
    for row in rows:
        if not row['possibleItemSeqs'] or row['imageUrl'] in done:continue
        row=dict(row);row['imageAccess']=fetch(row['imageUrl'])
        if row['imageAccess'].get('status')==200:
            from PIL import Image
            try:
                with Image.open(ROOT/row['imageAccess']['file']) as im:row.update(imageDimensions=list(im.size),visualReviewStatus='oversized_deferred' if im.width*im.height>40000000 else 'pending')
            except Exception as error:row['decodeError']=str(error)
        out.append(row);done.add(row['imageUrl']);path.write_text(json.dumps(out,ensure_ascii=False,indent=2));print(len(out),row['productName'],row['imageAccess'].get('status'),flush=True)
        if row['imageAccess'].get('error') or row['imageAccess'].get('status') in [403,429]:break
    (ROOT/'dongsung_image_checkpoint.json').write_text(json.dumps({'referencesChecked':len(out),'remainingLinkedReferences':len({x['imageUrl'] for x in rows if x['possibleItemSeqs']}-done),'visualReviewComplete':False,'manufacturerComplete':False},indent=2))

if __name__=='__main__':run()
