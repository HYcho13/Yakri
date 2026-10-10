"""Hanwha public medicine lists, observed navigation only and resumable cache."""
import argparse,csv,html,json,re
from urllib.parse import urljoin,urlparse,parse_qs
from PIL import Image
from fetch import ROOT,fetch
from harvest import possible

HOST='https://www.hwpharm.com'
STARTS=[HOST+'/sub_product/list.php?cate='+c for c in ['0001_','0002_']]

def parse(text,url):
    output=[]
    text=re.sub(r'<!--[\s\S]*?-->','',text)
    for link,body in re.findall(r'<a[^>]*href="([^"]+)"[^>]*>([\s\S]*?)</a>',text):
        if 'pro_view.php?idx=' not in link:continue
        image=re.search(r'<img[^>]*src="([^"]+)"',body)
        name=re.search(r'<p class="name">([\s\S]*?)</p>',body)
        if not image or not name:continue
        label=html.unescape(re.sub('<[^>]*>','',name.group(1))).strip()
        full=urljoin(url,html.unescape(link));idx=parse_qs(urlparse(full).query).get('idx',[''])[0]
        output.append(dict(manufacturer='한화제약(주)',productName=label,productPage=HOST+'/sub_product/pro_view.php?idx='+idx,observedProductPage=full,imageUrl=urljoin(url,html.unescape(image.group(1))),sourceListUrl=url))
    return output

def run(mode):
    assert next(r for r in json.loads((ROOT/'assigned_manufacturers.json').read_text())['manufacturers'] if r['manufacturer']=='한화제약(주)')['sourceRow']==102
    inventory=list(csv.DictReader((ROOT.parent/'inventory.csv').open(encoding='utf-8-sig')))
    if mode=='images':
        reviews=json.loads((ROOT/'batch10_hanwha_sample_reviews.json').read_text());assert len(reviews)>=3 and all(r['reviewed'] for r in reviews)
        rows=json.loads((ROOT/'hanwha_candidates.json').read_text());done=json.loads((ROOT/'hanwha_image_access.json').read_text()) if (ROOT/'hanwha_image_access.json').exists() else []
        seen={r['imageUrl'] for r in done}
        for row in rows:
            if not row['possibleItemSeqs'] or row['imageUrl'] in seen:continue
            access=fetch(row['imageUrl']);row['imageAccess']=access
            if access.get('status')!=200:break
            with Image.open(ROOT/access['file']) as image:
                row['imageDimensions']=list(image.size)
                if image.width*image.height>40000000:row['decodeStatus']='oversized_deferred'
            done.append(row);seen.add(row['imageUrl'])
            (ROOT/'hanwha_image_access.json').write_text(json.dumps(done,ensure_ascii=False,indent=2));print(len(done),row['productName'],flush=True)
        (ROOT/'hanwha_image_checkpoint.json').write_text(json.dumps(dict(imagesChecked=len(done),remainingLinkedImageUrls=len({r['imageUrl'] for r in rows if r['possibleItemSeqs']}-seen),visualReviewComplete=False,manufacturerComplete=False),indent=2))
        return
    if mode=='bulk':
        reviews=json.loads((ROOT/'batch10_hanwha_sample_reviews.json').read_text());assert len(reviews)>=3 and all(r['reviewed'] for r in reviews)
    queue=STARTS[:];done=[];rows=[];sample=[]
    while queue and len(done)<40:
        url=queue.pop(0)
        if url in done:continue
        access=fetch(url)
        if access.get('status')!=200:break
        text=(ROOT/access['file']).read_text(errors='replace')
        for row in parse(text,url):
            linked,status=possible(row['productName'],'한화제약(주)',inventory)
            row.update(possibleItemSeqs=[r['itemSeq'] for r in linked],identityStatus=status,matchingEvidence='same manufacturer plus normalized product name/family; strength/form/quantity/code pending',rightsStatus='unconfirmed',photoType='unreviewed')
            rows.append(row)
            if mode=='samples' and len(sample)<5:
                row['imageAccess']=fetch(row['imageUrl'])
                if row['imageAccess'].get('status')!=200:break
                with Image.open(ROOT/row['imageAccess']['file']) as im:row['imageDimensions']=list(im.size)
                sample.append(row)
        done.append(url)
        if mode=='samples':break
        for raw in re.findall(r"location.href='([^']+)'",text):
            route=urljoin(url,html.unescape(raw))
            if urlparse(route).netloc=='www.hwpharm.com' and '/sub_product/list.php?' in route and re.search(r'cate=000[12]_',route) and route not in done and route not in queue:queue.append(route)
        unique=list({(r['productPage'],r['imageUrl']):r for r in rows}.values())
        (ROOT/'hanwha_candidates.json').write_text(json.dumps(unique,ensure_ascii=False,indent=2))
        (ROOT/'hanwha_checkpoint.json').write_text(json.dumps(dict(routesChecked=done,remainingRoutes=queue,references=len(unique),publicMedicinePaginationComplete=not queue,manufacturerComplete=False),ensure_ascii=False,indent=2));print(len(done),len(unique),flush=True)
    if mode=='samples':(ROOT/'batch10_hanwha_samples.json').write_text(json.dumps(sample,ensure_ascii=False,indent=2))

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('mode',choices=['samples','bulk','images']);run(p.parse_args().mode)
