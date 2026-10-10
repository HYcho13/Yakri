"""Fetch only queued official samples, resuming all completed URLs."""
import json
from fetch import ROOT,fetch
from PIL import Image


def run():
    rows=json.loads((ROOT/'batch3_sample_queue.json').read_text())
    candidates=json.loads((ROOT/'batch3_candidates.json').read_text())
    extra=[r for r in candidates if r['manufacturer']=='경동제약(주)' and r not in rows][:2]
    rows+=extra
    completed=[]
    for row in rows:
        image=fetch(row['imageUrl'])
        detail=fetch(row['productPage']) if image.get('status')==200 else {'status':None,'error':'image_failed_detail_not_requested'}
        row.update(imageAccess=image,detailAccess=detail)
        if image.get('status')==200:
            try:
                with Image.open(ROOT/image['file']) as im:row.update(width=im.width,height=im.height,originalFile=image['file'],originalSha256=image['sha256'])
            except Exception as error:row['imageDecodeError']=str(error)
        completed.append(row)
        (ROOT/'batch3_sample_access.json').write_text(json.dumps(completed,ensure_ascii=False,indent=2))
        print(row['manufacturer'],row['productName'],image.get('status'),detail.get('status'),flush=True)


if __name__=='__main__':run()
