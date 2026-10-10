"""Continue cached official first-list image candidates after 3 sample reviews."""
import json
from fetch import ROOT,fetch

def run():
    rows=json.loads((ROOT/'austin_preflight_candidates.json').read_text())
    reviews=json.loads((ROOT/'batch5_austin_reviews.json').read_text())
    assert len(reviews)>=3 and all(x['reviewed'] for x in reviews)
    for row in rows:
        if 'imageAccess' in row:continue
        row['imageAccess']=fetch(row['imageUrl'])
        if row['imageAccess'].get('status')==200:
            from PIL import Image
            with Image.open(ROOT/row['imageAccess']['file']) as image:row['imageDimensions']=list(image.size)
        (ROOT/'austin_preflight_candidates.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2))
        print(row['productName'],row['imageAccess'].get('status'),flush=True)
        if row['imageAccess'].get('status') in [403,429] or 'stopped' in row['imageAccess'].get('error',''):break

if __name__=='__main__':run()
