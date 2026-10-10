"""Dongsung public medicine categories only, sample gate and observed pagination."""
import argparse,csv,html,json,re
from urllib.parse import urljoin
from fetch import ROOT,fetch
from harvest import possible

HOST='https://www.dongsung-pharm.com'
STARTS=[HOST+f'/user/product/product_list.php?parent_cate_idx={c}&sCountry=kr&mcate1=2' for c in [70,71]]

def parse(text,url):
    text=re.sub(r'<!--[\s\S]*?-->','',text);output=[]
    for link,body in re.findall(r'<a[^>]*href=["\x27]([^"\x27]+)["\x27][^>]*>([\s\S]*?)</a>',text,re.I):
        if 'product_detail.php?' not in link:continue
        image=re.search(r'<img[^>]*?\bsrc=(?:"([^"]+)"|\x27([^\x27]+)\x27|([^\s>]+))',body,re.I)
        alt=re.search(r'alt=["\x27]([^"\x27]+)',body)
        if not image or not alt:continue
        label=re.sub(r'\s*(?:제품이미지|이미지)$','',html.unescape(alt.group(1))).strip()
        if not label:continue
        src=next(x for x in image.groups() if x)
        if any(s in src.lower() for s in ['no_img','placeholder']):continue
        output.append(dict(manufacturer='동성제약(주)',productName=label,productPage=urljoin(url,html.unescape(link)),imageUrl=urljoin(url,src),sourceListUrl=url))
    return list({(x['productPage'],x['imageUrl']):x for x in output}.values())

def run(bulk):
    owned=json.loads((ROOT/'assigned_manufacturers.json').read_text())['manufacturers'];assert next(x for x in owned if x['manufacturer']=='동성제약(주)')['sourceRow']==100
    if bulk:
        reviews=json.loads((ROOT/'batch9_dongsung_sample_reviews.json').read_text());assert len(reviews)>=3 and all(x['reviewed'] for x in reviews)
    inventory=list(csv.DictReader((ROOT.parent/'inventory.csv').open(encoding='utf-8-sig')));queue=STARTS[:] if bulk else STARTS[:1];done=[];rows=[]
    while queue and len(done)<50:
        url=queue.pop(0)
        if url in done:continue
        access=fetch(url)
        if access.get('status')!=200:break
        text=(ROOT/access['file']).read_text(errors='replace');products=parse(text,url)
        for row in products if bulk else products[:5]:
            linked,status=possible(row['productName'],'동성제약(주)',inventory);row.update(possibleItemSeqs=[x['itemSeq'] for x in linked],identityStatus=status,matchingEvidence='same manufacturer plus normalized name/family; listed alt label preserved; form/strength/package pending',photoType='unreviewed',rightsStatus='unconfirmed',publishStatus='not_approved')
            if not bulk:
                row.update(imageAccess=fetch(row['imageUrl']),productAccess=fetch(row['productPage']))
                if row['imageAccess'].get('status')==200:
                    from PIL import Image
                    with Image.open(ROOT/row['imageAccess']['file']) as im:row['imageDimensions']=list(im.size)
            rows.append(row)
        rows=list({(x['productPage'],x['imageUrl']):x for x in rows}.values());done.append(url)
        if bulk:
            for raw in re.findall(r'href=["\x27]([^"\x27]+)["\x27]',text):
                route=urljoin(url,html.unescape(raw)).split('#')[0]
                if '/product_list.php?page=' in route and re.search(r'parent_cate_idx=(70|71)(?:&|$)',route) and route not in done and route not in queue:queue.append(route)
        (ROOT/('dongsung_candidates.json' if bulk else 'batch9_dongsung_samples.json')).write_text(json.dumps(rows,ensure_ascii=False,indent=2))
        (ROOT/'dongsung_checkpoint.json').write_text(json.dumps({'publicListRoutesChecked':done,'remainingListRoutes':queue,'references':len(rows),'manufacturerComplete':False,'categoryScope':[70,71],'publicPaginationComplete':bulk and not queue},ensure_ascii=False,indent=2));print(len(done),len(rows),flush=True)
        if not bulk:break

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--bulk',action='store_true');run(p.parse_args().bulk)
