"""Choa linked public pagination; mixed non-medicine products remain unlinked."""
import argparse,csv,html,json,re
from urllib.parse import urljoin
from fetch import ROOT,fetch
from harvest import possible

BASE='https://m.choa.co.kr/product/product_020100.asp'

def parse(text,url):
    rows=[]
    for link,body in re.findall(r'<a[^>]*href=["\x27]([^"\x27]+)["\x27][^>]*>([\s\S]*?)</a>',text,re.I):
        if 'bmain=view' not in link:continue
        im=re.search(r'<img[^>]*src=["\x27]([^"\x27]+)',body)
        name=re.search(r'<p class=["\x27]t-title bold["\x27]>(.*?)</p>',body,re.S)
        if not im or not name:continue
        rows.append(dict(manufacturer='조아제약(주)',productName=html.unescape(re.sub('<[^>]*>','',name.group(1))).strip(),productPage=urljoin(url,html.unescape(link)),imageUrl=urljoin(url,im.group(1)),sourceListUrl=url))
    return rows

def run(bulk):
    inventory=list(csv.DictReader((ROOT.parent/'inventory.csv').open(encoding='utf-8-sig')))
    if bulk:
        reviews=json.loads((ROOT/'batch6_choa_reviews.json').read_text());assert len(reviews)>=3 and all(x['reviewed'] for x in reviews)
    output=[]
    for page in range(1,53) if bulk else [1]:
        url=BASE if page==1 else BASE+f'?sKey=&sValue=&sTmode=&sTmode1=&sTmode2=&page={page}'
        access=fetch(url)
        if access.get('status')!=200:break
        rows=parse((ROOT/access['file']).read_text(errors='replace'),url)
        for row in rows:
            linked,status=possible(row['productName'],'조아제약(주)',inventory)
            row.update(possibleItemSeqs=[x['itemSeq'] for x in linked],identityStatus=status,matchingEvidence='manufacturer and normalized name/family only; health food/non-medicine not auto-approved',photoType='unreviewed',rightsStatus='unconfirmed',publishStatus='not_approved')
            if not bulk:
                row.update(imageAccess=fetch(row['imageUrl']),productAccess=fetch(row['productPage']))
                if row['imageAccess'].get('status')==200:
                    from PIL import Image
                    with Image.open(ROOT/row['imageAccess']['file']) as im:row['imageDimensions']=list(im.size)
            output.append(row)
        (ROOT/('choa_candidates.json' if bulk else 'batch6_choa_samples.json')).write_text(json.dumps(output,ensure_ascii=False,indent=2))
        (ROOT/'choa_checkpoint.json').write_text(json.dumps({'page':page,'nextPage':page+1,'bulk':bulk,'references':len(output),'manufacturerComplete':False},indent=2))
        print(page,len(output),flush=True)

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--bulk',action='store_true');run(p.parse_args().bulk)
