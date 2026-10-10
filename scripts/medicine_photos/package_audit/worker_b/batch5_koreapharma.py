"""Official Korea Pharma samples and resumable public metadata collection."""
import argparse
import csv
import html
import json
import re
from urllib.parse import urljoin
from fetch import ROOT, fetch
from harvest import possible

BASE='https://koreapharma.co.kr/sub_product/info.php'
MANUFACTURER='(주)한국파마'

def parse(text,url):
    rows=[]
    for link,body in re.findall(r'<a[^>]*href=["\x27]([^"\x27]+)["\x27][^>]*>([\s\S]*?)</a>',text,re.I):
        if 'info_view.php?p_idx=' not in link:continue
        image=re.search(r'<img\b[^>]*?\bsrc=["\x27]([^"\x27]+)',body,re.I)
        name=re.search(r'<i[^>]*class=["\x27]tit["\x27][^>]*>(.*?)</i>',body,re.S)
        if not image or not name or 'no_img' in image.group(1):continue
        rows.append(dict(manufacturer=MANUFACTURER,productName=html.unescape(re.sub('<[^>]+>','',name.group(1))).strip(),productPage=urljoin(url,html.unescape(link)),imageUrl=urljoin(url,image.group(1)),sourceListUrl=url))
    return list({(r['productPage'],r['imageUrl']):r for r in rows}.values())

def run(bulk=False):
    inventory=list(csv.DictReader((ROOT.parent/'inventory.csv').open(encoding='utf-8-sig')))
    owned=json.loads((ROOT/'assigned_manufacturers.json').read_text())['manufacturers']
    assert next(x for x in owned if x['manufacturer']==MANUFACTURER)['sourceRow']==46
    if bulk:
        gate=json.loads((ROOT/'batch5_sample_reviews.json').read_text())
        assert len(gate)>=3 and all(x['reviewed'] for x in gate), 'sample review required'
    rows=[]
    pages=range(1,17) if bulk else [1]
    for page in pages:
        url=BASE if page==1 else BASE+f'?pg={page}&block={(page-1)//10+1}&cmode='
        response=fetch(url)
        if response.get('status')!=200:break
        products=parse((ROOT/response['file']).read_text(errors='replace'),url)
        for row in products if bulk else products[:5]:
            linked,status=possible(row['productName'],MANUFACTURER,inventory)
            row.update(possibleItemSeqs=[x['itemSeq'] for x in linked],identityStatus=status,matchingEvidence='same manufacturer plus normalized name/family; strength/form/pack pending',photoType='unreviewed',rightsStatus='unconfirmed',publishStatus='not_approved')
            if not bulk:
                row.update(productAccess=fetch(row['productPage']),imageAccess=fetch(row['imageUrl']))
                if row['imageAccess'].get('status')==200:
                    from PIL import Image
                    with Image.open(ROOT/row['imageAccess']['file']) as image:row['imageDimensions']=list(image.size)
            rows.append(row)
        filename='koreapharma_candidates.json' if bulk else 'batch5_sample_access.json'
        (ROOT/filename).write_text(json.dumps(rows,ensure_ascii=False,indent=2))
        (ROOT/'koreapharma_checkpoint.json').write_text(json.dumps({'lastPage':page,'bulk':bulk,'photoBulkDownloaded':False,'manufacturerComplete':False,'products':len(rows),'nextPage':page+1},indent=2))
        print(page,len(rows),flush=True)

if __name__=='__main__':
    parser=argparse.ArgumentParser();parser.add_argument('--bulk',action='store_true');run(parser.parse_args().bulk)
