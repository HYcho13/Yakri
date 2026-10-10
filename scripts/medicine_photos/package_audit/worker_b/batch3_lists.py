"""Public pagination metadata only; follow observed links, no endpoint guessing."""
import csv
import html
import json
import re
from urllib.parse import urljoin,urlparse,parse_qs,unquote
from fetch import ROOT,fetch
from harvest import possible
from batch3_catalog import parse

ROUTES=[('경동제약(주)','https://kdpharma.co.kr/m/productInfo/productList.php','offset'),('신일제약(주)','https://www.sinilpharm.com/medicines/generic_medicines.php','startPage')]


def offset(url,key):
    query=urlparse(url).query
    if key=='startPage':query=unquote(query)
    match=re.search(r'(?:^|[&=])'+key+r'=(\d+)',query)
    return int(match.group(1)) if match else 0


def run():
    inv=list(csv.DictReader((ROOT.parent/'inventory.csv').open(encoding='utf-8-sig')))
    existing=json.loads((ROOT/'batch3_candidates.json').read_text())
    found={(r['productPage'],r['imageUrl']):r for r in existing}
    checks=[]
    for manufacturer,base,key in ROUTES:
        url=base
        visited=set()
        ended=False
        for _ in range(40):
            response=fetch(url)
            if response.get('status')!=200:break
            text=(ROOT/response['file']).read_text(errors='replace')
            products=parse(text,url,manufacturer)
            for row in products:
                identity=(row['productPage'],row['imageUrl'])
                if identity in found:continue
                linked,status=possible(row['productName'],manufacturer,inv) if row['productName'] and '...' not in row['productName'] else ([], 'title_missing_or_truncated')
                row.update(possibleItemSeqs=[r['itemSeq'] for r in linked],identityStatus=status,matchingEvidence='name/manufacturer only; truncated titles not linked',photoType='unreviewed',rightsStatus='unconfirmed',accessStatus='not_requested',publishStatus='not_approved')
                found[identity]=row
            visited.add(offset(url,key))
            links=[urljoin(url,html.unescape(href)) for href in re.findall(r'href=["\x27]([^"\x27]+)',text)]
            futures=[link for link in links if urlparse(link).path==urlparse(base).path and offset(link,key)>offset(url,key) and offset(link,key) not in visited]
            if not products or not futures:ended=True
            (ROOT/'batch3_candidates.json').write_text(json.dumps(list(found.values()),ensure_ascii=False,indent=2))
            (ROOT/'batch3_lists_checkpoint.json').write_text(json.dumps(checks+[{'manufacturer':manufacturer,'visitedOffsets':sorted(visited),'scope':'default category only','paginationEnd':ended,'candidateRefs':sum(r['manufacturer']==manufacturer for r in found.values())}],ensure_ascii=False,indent=2))
            if len(visited)%5==0:print(manufacturer,'pages',len(visited),flush=True)
            if ended:break
            url=min(futures,key=lambda link:offset(link,key))
        checks.append({'manufacturer':manufacturer,'visitedOffsets':sorted(visited),'scope':'default category only','paginationEnd':ended})
    (ROOT/'batch3_lists_checkpoint.json').write_text(json.dumps(checks,ensure_ascii=False,indent=2))
    print('refs',len(found),'potentialItems',len({c for r in found.values() for c in r['possibleItemSeqs']}),flush=True)


if __name__=='__main__':run()
