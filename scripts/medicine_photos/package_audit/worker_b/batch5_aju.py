"""Aju official public board, CSS images; sample gate only."""
import csv
import html
import json
import re
from urllib.parse import urljoin
from fetch import ROOT,fetch
from harvest import possible

URL='https://ajupharm.co.kr/79'
MANUFACTURER='아주약품(주)'

def parse(text,url=URL):
    rows=[]
    for link,body in re.findall(r'<a[^>]*href=["\x27]([^"\x27]+)["\x27][^>]*>([\s\S]*?)</a>',text,re.I):
        if 'bmode=view' not in link:continue
        image=re.search(r'background-image:\s*url\(&quot;(https://[^&]+)&quot;\)',body)
        name=re.search(r'<div class="title title-block">([\s\S]*?)</div>',body)
        if not image or not name:continue
        label=re.sub(r'<!--[\s\S]*?-->','',name.group(1))
        label=html.unescape(re.sub('<[^>]+>','',label)).replace('공지','').strip()
        label=re.sub(r'^\[(?:전문|일반)\]\s*','',label)
        rows.append(dict(manufacturer=MANUFACTURER,productName=label,productPage=urljoin(url,html.unescape(link)),imageUrl=image.group(1),sourceListUrl=url))
    return list({r['productPage']:r for r in rows}.values())

def run():
    ledger=json.loads((ROOT/'requests.json').read_text())
    inventory=list(csv.DictReader((ROOT.parent/'inventory.csv').open(encoding='utf-8-sig')))
    rows=parse((ROOT/ledger[URL]['file']).read_text(errors='replace'))
    for i,row in enumerate(rows):
        linked,status=possible(row['productName'],MANUFACTURER,inventory)
        row.update(possibleItemSeqs=[x['itemSeq'] for x in linked],identityStatus=status,matchingEvidence='manufacturer and name/family only; CSS thumbnail source linked to official board',photoType='unreviewed',rightsStatus='unconfirmed',publishStatus='not_approved')
        if i<3:
            row.update(productAccess=fetch(row['productPage']),imageAccess=fetch(row['imageUrl']))
            if row['imageAccess'].get('status')==200:
                from PIL import Image
                with Image.open(ROOT/row['imageAccess']['file']) as image:row['imageDimensions']=list(image.size)
        (ROOT/'aju_preflight_candidates.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2))
    print(len(rows),len({c for x in rows for c in x['possibleItemSeqs']}),flush=True)

if __name__=='__main__':run()
