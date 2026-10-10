"""Official Yuyu sample gate and public pagination metadata, even owner only."""
import argparse,csv,html,json,re
from urllib.parse import urljoin
from fetch import ROOT,fetch
from harvest import possible

BASE='https://yuyu.co.kr/ko/productInfo/productList/'
MANUFACTURER='(주)유유제약'

def parse(text,url):
    output=[]
    for link,body in re.findall(r'<a[^>]*href=["\x27]([^"\x27]+)["\x27][^>]*>([\s\S]*?)</a>',text,re.I):
        if '/productView/' not in link:continue
        image=re.search(r'<img[^>]*?src=["\x27]([^"\x27]+)',body)
        name=re.search(r'<p class="tit ns500">(.*?)</p>',body,re.S)
        if not image or not name:continue
        output.append(dict(manufacturer=MANUFACTURER,productName=html.unescape(re.sub('<[^>]*>','',name.group(1))).strip(),productPage=urljoin(url,link),imageUrl=urljoin(url,image.group(1)),sourceListUrl=url))
    return output

def run(bulk):
    owned=json.loads((ROOT/'assigned_manufacturers.json').read_text())['manufacturers'];assert next(r for r in owned if r['manufacturer']==MANUFACTURER)['sourceRow']==98
    if bulk:
        reviews=json.loads((ROOT/'batch8_yuyu_sample_reviews.json').read_text());assert len(reviews)>=3 and all(r['reviewed'] for r in reviews)
    inventory=list(csv.DictReader((ROOT.parent/'inventory.csv').open(encoding='utf-8-sig')))
    queue=[BASE];done=[];rows=[]
    while queue and len(done)<50:
        url=queue.pop(0)
        if url in done:continue
        access=fetch(url)
        if access.get('status')!=200:break
        text=(ROOT/access['file']).read_text(errors='replace');products=parse(text,url)
        for row in products if bulk else products[:5]:
            linked,status=possible(row['productName'],MANUFACTURER,inventory);row.update(possibleItemSeqs=[r['itemSeq'] for r in linked],identityStatus=status,matchingEvidence='same manufacturer plus normalized name/family; site IDs are not MFDS codes',photoType='unreviewed',rightsStatus='unconfirmed',publishStatus='not_approved')
            if not bulk:
                row.update(imageAccess=fetch(row['imageUrl']),productAccess=fetch(row['productPage']))
                if row['imageAccess'].get('status')==200:
                    from PIL import Image
                    with Image.open(ROOT/row['imageAccess']['file']) as im:row['imageDimensions']=list(im.size)
            rows.append(row)
        rows=list({(r['productPage'],r['imageUrl']):r for r in rows}.values());done.append(url)
        if bulk:
            for link in re.findall(r'href="(\?page=\d+)"',text):
                route=urljoin(BASE,html.unescape(link))
                if route not in done and route not in queue:queue.append(route)
        (ROOT/('yuyu_candidates.json' if bulk else 'batch8_yuyu_samples.json')).write_text(json.dumps(rows,ensure_ascii=False,indent=2))
        (ROOT/'yuyu_checkpoint.json').write_text(json.dumps({'pagesChecked':done,'remainingPages':queue,'publicPaginationComplete':bulk and not queue,'manufacturerComplete':False,'references':len(rows)},ensure_ascii=False,indent=2));print(len(done),len(rows),flush=True)
        if not bulk:break

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--bulk',action='store_true');run(p.parse_args().bulk)
