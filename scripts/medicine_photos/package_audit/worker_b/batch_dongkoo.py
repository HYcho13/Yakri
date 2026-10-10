"""Public Dongkoo list metadata only after five samples; images not approved."""
import csv
import html
import json
import re
from urllib.parse import urljoin, urlparse
from fetch import ROOT, fetch
from harvest import possible

BASE='https://www.dongkoo.com/kor/product/list'


def parse(text,url):
    rows=[]
    text=re.sub(r'<!--[\s\S]*?-->','',text)
    for link,body in re.findall(r'<a[^>]+href="([^"]+)"[^>]*>([\s\S]*?)</a>',text):
        code=re.search(r'/product/view/(\d+)',link)
        im=re.search(r'<img[^>]*src="([^"]+)',body)
        name=re.search(r'<strong>(.*?)</strong>',body,re.S)
        if code and im and name:
            rows.append({'manufacturer':'(주)동구바이오제약','siteProductId':code.group(1), 'productName':html.unescape(re.sub('<[^>]*>','',name.group(1))).strip(), 'productPage':urljoin(url,html.unescape(link)), 'imageUrl':urljoin(url,im.group(1)), 'sourceListUrl':url})
    return rows,sorted({int(x) for x in re.findall(r'/product/list[^"<>]*?page=(\d+)',text)})


def run():
    assignment=json.loads((ROOT/'assigned_manufacturers.json').read_text())['manufacturers']
    assert any(r['sourceRow']==16 and r['manufacturer']=='(주)동구바이오제약' for r in assignment)
    inventory=list(csv.DictReader((ROOT.parent/'inventory.csv').open(encoding='utf-8-sig')))
    dest=ROOT/'dongkoo_candidates.json'
    rows={r['siteProductId']:r for r in json.loads(dest.read_text())} if dest.exists() else {}
    completed=[]
    page=1
    complete=False
    reason='page_limit'
    for _ in range(33):
        url=BASE if page==1 else BASE+f'?&page={page}'
        response=fetch(url)
        if response.get('status')!=200:
            reason=response.get('error','access_failed');break
        text=(ROOT/response['file']).read_text(errors='replace')
        products,pages=parse(text,url)
        for row in products:
            if row['siteProductId'] in rows:continue
            linked,status=possible(row['productName'],row['manufacturer'],inventory)
            row.update(possibleItemSeqs=[r['itemSeq'] for r in linked], identityStatus=status, matchingEvidence='manufacturer + name/family only; no official code mapping', photoType='unreviewed',rightsStatus='permission_unconfirmed_all_rights_reserved', rightsEvidenceUrl=BASE, accessStatus='not_requested', publishStatus='not_approved')
            rows[row['siteProductId']]=row
        completed.append(page)
        next_pages=[n for n in pages if n>page]
        if not products or not next_pages:complete=True;reason='public_pagination_end'
        dest.write_text(json.dumps(list(rows.values()),ensure_ascii=False,indent=2))
        (ROOT/'dongkoo_checkpoint.json').write_text(json.dumps({'pagesCompleted':completed,'catalogProducts':len(rows),'complete':complete,'stopReason':reason,'sampleEvidence':'5 samples accessible: 3 packaging (2 candidate links/1 unlinked) +2 pill-only; metadata collection only, image bulk pending exact linkage gate'},ensure_ascii=False,indent=2))
        if len(completed)%5==0:print('pages',len(completed),'products',len(rows),flush=True)
        if complete:break
        page=min(next_pages)
    print('catalog',len(rows),'potentialItems',len({c for r in rows.values() for c in r['possibleItemSeqs']}),'complete',complete,flush=True)


if __name__=='__main__':run()
