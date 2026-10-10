"""Extract cached official first product pages; list candidates are not approvals."""
import csv
import html
import json
import re
from urllib.parse import urljoin
from fetch import ROOT
from harvest import possible

ROUTES={
'경동제약(주)':'https://kdpharma.co.kr/m/productInfo/productList.php',
'신일제약(주)':'https://www.sinilpharm.com/medicines/generic_medicines.php',
'제일약품(주)':'https://www.jeilpharm.co.kr/jeilpharm/product_search.asp',
}


def parse(text,url,manufacturer):
    rows=[]
    text=re.sub(r'<!--[\s\S]*?-->','',text)
    for link,body in re.findall(r'<a[^>]*href=["\x27]([^"\x27]+)["\x27][^>]*>([\s\S]*?)</a>',text,re.I):
        if not any(term in link for term in ['productView.php','medicines_view.php','product_view.asp']):continue
        image=re.search(r'<img\b[^>]*?\bsrc=["\x27]([^"\x27]+)',body,re.I)
        if not image:continue
        if any(x in image.group(1).lower() for x in ['no_img', 'no-image', 'placeholder']):continue
        name=re.search(r'<(?:b|strong)>(.*?)</(?:b|strong)>',body,re.S)
        alt=re.search(r'alt=["\x27]([^"\x27]*)',body,re.I)
        label=html.unescape(re.sub('<[^>]+>','',name.group(1))).strip() if name else html.unescape(alt.group(1)).strip() if alt else ''
        rows.append({'manufacturer':manufacturer,'productName':label,'productPage':urljoin(url,html.unescape(link)),'imageUrl':urljoin(url,image.group(1)),'sourceListUrl':url})
    return rows


def run():
    ledger=json.loads((ROOT/'requests.json').read_text())
    inventory=list(csv.DictReader((ROOT.parent/'inventory.csv').open(encoding='utf-8-sig')))
    prior={r['imageUrl'] for r in json.loads((ROOT.parent/'unique_candidates.json').read_text())}
    rows=[]
    for manufacturer,url in ROUTES.items():
        response=ledger.get(url)
        if not response or not response.get('file'):continue
        text=(ROOT/response['file']).read_text(errors='replace')
        for row in parse(text,url,manufacturer):
            linked,status=possible(row['productName'],manufacturer,inventory) if row['productName'] and '...' not in row['productName'] and '…' not in row['productName'] else ([], 'title_missing_or_truncated')
            row.update(possibleItemSeqs=[r['itemSeq'] for r in linked],identityStatus=status,matchingEvidence='same manufacturer + normalized name/family only; truncated titles not auto-linked', existingSharedCandidate=row['imageUrl'] in prior,photoType='unreviewed',rightsStatus='unconfirmed',accessStatus='not_requested',publishStatus='not_approved')
            rows.append(row)
    rows=list({(r['productPage'],r['imageUrl']):r for r in rows}.values())
    (ROOT/'batch3_candidates.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2))
    samples=[]
    for m in ROUTES:
        subset=[r for r in rows if r['manufacturer']==m and r['possibleItemSeqs']]
        samples.extend(subset[:3])
    (ROOT/'batch3_sample_queue.json').write_text(json.dumps(samples,ensure_ascii=False,indent=2))
    print('raw refs',len(rows),'potential linked items',len({c for r in rows for c in r['possibleItemSeqs']}),'sample refs',len(samples))
    print([(r['manufacturer'],r['productName'],r['imageUrl']) for r in samples])


if __name__=='__main__':run()
