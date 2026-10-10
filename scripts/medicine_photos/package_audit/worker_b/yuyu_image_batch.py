"""Resume official Yuyu linked images after approved public sample gate."""
import json
from fetch import ROOT,fetch

def run():
    samples=json.loads((ROOT/'batch8_yuyu_sample_reviews.json').read_text());assert len(samples)>=3 and all(x['reviewed'] for x in samples)
    rows=json.loads((ROOT/'yuyu_candidates.json').read_text());path=ROOT/'yuyu_image_access.json';output=json.loads(path.read_text()) if path.exists() else [];done={x['imageUrl'] for x in output}
    for row in rows:
        if not row['possibleItemSeqs'] or row['imageUrl'] in done:continue
        row=dict(row);row['imageAccess']=fetch(row['imageUrl'])
        if row['imageAccess'].get('status')==200:
            from PIL import Image
            try:
                with Image.open(ROOT/row['imageAccess']['file']) as im:row.update(imageDimensions=list(im.size),visualReviewStatus='oversized_deferred' if im.width*im.height>20000000 else 'pending')
            except Exception as error:row['decodeError']=str(error)
        output.append(row);done.add(row['imageUrl']);path.write_text(json.dumps(output,ensure_ascii=False,indent=2));print(len(output),row['productName'],row['imageAccess'].get('status'),flush=True)
        if row['imageAccess'].get('status') in [403,429] or row['imageAccess'].get('error'):break
    (ROOT/'yuyu_image_checkpoint.json').write_text(json.dumps({'referencesChecked':len(output),'remainingLinkedReferences':len({x['imageUrl'] for x in rows if x['possibleItemSeqs']}-done),'visualReviewComplete':False,'manufacturerComplete':False},indent=2))

if __name__=='__main__':run()
