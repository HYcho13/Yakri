"""Even-owner sample gate; no bulk collection before visual review."""
import csv
import html
import json
import re
from urllib.parse import urljoin
from fetch import ROOT, fetch
from harvest import possible

ROUTES = [('진양제약(주)','https://www.jinyangpharm.com/goods/list/18'),
          ('위더스제약(주)','https://www.withuspharm.com/sp_product/product3.php')]

def parse(text, url, manufacturer):
    rows = []
    for link, body in re.findall(r'<a[^>]*href=["\x27]([^"\x27]+)["\x27][^>]*>([\s\S]*?)</a>', text, re.I):
        if not any(s in link for s in ['goods/view/', 'shop_mode=view']):
            continue
        image = re.search(r'<img\b[^>]*?\bsrc=["\x27]([^"\x27]+)', body, re.I)
        if not image or any(s in image.group(1).lower() for s in ['no_img', 'btn_', 'placeholder']):
            continue
        name = re.search(r'<p[^>]*>(.*?)</p>', body, re.S)
        alt = re.search(r'alt=["\x27]([^"\x27]*)', body, re.I)
        label = html.unescape(re.sub('<[^>]+>', '', name.group(1))).strip() if name else alt.group(1) if alt else ''
        rows.append(dict(manufacturer=manufacturer, productName=label,
                         productPage=urljoin(url, html.unescape(link)), imageUrl=urljoin(url, image.group(1)), sourceListUrl=url))
    return list({(r['productPage'],r['imageUrl']):r for r in rows}.values())

def run():
    inventory = list(csv.DictReader((ROOT.parent/'inventory.csv').open(encoding='utf-8-sig')))
    owned = {r['manufacturer'] for r in json.loads((ROOT/'assigned_manufacturers.json').read_text())['manufacturers']}
    ledger = json.loads((ROOT/'requests.json').read_text())
    rows = []
    for manufacturer,url in ROUTES:
        assert manufacturer in owned
        response = ledger[url]
        catalog = parse((ROOT/response['file']).read_text(errors='replace'),url,manufacturer)
        for row in catalog[:5]:
            linked,status = possible(row['productName'],manufacturer,inventory)
            row.update(possibleItemSeqs=[r['itemSeq'] for r in linked], identityStatus=status,
                       matchingEvidence='same manufacturer and name/family only; site product ID not MFDS code',
                       photoType='unreviewed',rightsStatus='unconfirmed',publishStatus='not_approved',
                       productAccess=fetch(row['productPage']),imageAccess=fetch(row['imageUrl']))
            if row['imageAccess'].get('status')==200:
                from PIL import Image
                try:
                    with Image.open(ROOT/row['imageAccess']['file']) as image:
                        row['imageDimensions']=list(image.size)
                except Exception as error:
                    row['decodeError']=str(error)
            rows.append(row)
            (ROOT/'batch4_sample_access.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2))
            print(manufacturer,row['productName'],row['imageAccess'].get('status'),flush=True)
    (ROOT/'batch4_route_checks.json').write_text(json.dumps([
        {'manufacturer':'동광제약(주)','sourceRow':40,'url':'https://dkpco.co.kr/','status':'robots_disallow_stop','rightsStatus':'unconfirmed'},
        *[{'manufacturer':m,'url':u,'status':'public_list_accessed_sample_visual_review_pending','bulkGate':'not_passed','rightsStatus':'unconfirmed'} for m,u in ROUTES]
    ],ensure_ascii=False,indent=2))

if __name__ == '__main__':
    run()
