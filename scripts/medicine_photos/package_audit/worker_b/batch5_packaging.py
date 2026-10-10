"""Packaging-oriented sample follow-up; never infer packaging from name."""
import json
from fetch import ROOT,fetch

def run():
    rows=json.loads((ROOT/'koreapharma_candidates.json').read_text())
    selected=[x for x in rows if any(s in x['productName'] for s in ['주(','액(','겔('])][:8]
    output=[]
    for row in selected:
        row=dict(row)
        row.update(imageAccess=fetch(row['imageUrl']),productAccess=fetch(row['productPage']))
        if row['imageAccess'].get('status')==200:
            from PIL import Image
            with Image.open(ROOT/row['imageAccess']['file']) as image:row['imageDimensions']=list(image.size)
        output.append(row)
        (ROOT/'batch5_packaging_sample_access.json').write_text(json.dumps(output,ensure_ascii=False,indent=2))
        print(row['productName'],row['imageAccess'].get('status'),flush=True)

if __name__=='__main__':run()
