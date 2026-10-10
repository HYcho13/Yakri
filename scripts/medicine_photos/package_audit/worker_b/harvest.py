"""Worker B only. Public list API first; name linkage is never approval."""
import argparse
import csv
import json
import re
from pathlib import Path
from urllib.parse import urlencode
from fetch import ROOT, fetch

def read(url):
    response = fetch(url)
    if response.get('status') != 200: return None
    return json.loads((ROOT / response['file']).read_text())

def norm(name):
    return re.sub(r'\s+', '', name.split('(')[0].lower()).replace('밀리그램', 'mg').replace('마이크로그램', 'μg')

def family(name):
    return re.sub(r'[\d.,/]+(?:mg|μg|ml|%|g)?', '', norm(name))

def possible(name, manufacturer, inventory):
    exact = [row for row in inventory if row['manufacturer'] == manufacturer and norm(row['name']) == norm(name)]
    if exact: return exact, 'normalized_name_only_not_confirmed'
    matches = [row for row in inventory if row['manufacturer'] == manufacturer and family(row['name']) == family(name)]
    return matches, 'family_only_strength_variant_unconfirmed' if matches else 'unlinked'

def collect():
    base = 'https://www.hanmi.co.kr/business/product/finder/listAjax.hm'
    first = read(base)
    if not first: return
    pages = [first]
    for page in range(2, first['totalPage'] + 1):
        data = read(base + '?' + urlencode({'page': page}))
        if not data: break
        pages.append(data)
        (ROOT / 'catalog_checkpoint.json').write_text(json.dumps({'manufacturer':'한미약품(주)', 'pagesCompleted':len(pages),'totalPages':first['totalPage']}, ensure_ascii=False, indent=2))
    products = {str(row['prodSeq']):row for page in pages for row in page['list']}
    (ROOT / 'hanmi_products.json').write_text(json.dumps(list(products.values()), ensure_ascii=False, indent=2))
    inventory = list(csv.DictReader((ROOT.parent / 'inventory.csv').open(encoding='utf-8-sig')))
    prior = json.loads((ROOT.parent / 'unique_candidates.json').read_text())
    prior_urls = {row['imageUrl'] for row in prior}
    candidates = []
    for row in products.values():
        linked, status = possible(row['prodNm'], '한미약품(주)', inventory)
        filenames = list(dict.fromkeys(filter(None, row.get('sysFileNm','').split('|'))))
        for filename in filenames:
            url = 'https://common.hanmi.co.kr/upfile/ces/product/' + filename
            candidates.append({'manufacturer':'한미약품(주)', 'siteProductId':row['prodSeq'], 'productName':row['prodNm'],
                'productPage':f"https://www.hanmi.co.kr/business/product/finder/detail-{row['prodSeq']}.hm",
                'imageUrl':url, 'possibleItemSeqs':[item['itemSeq'] for item in linked],
                'matchingNames':[item['name'] for item in linked], 'identityStatus':status,
                'matchingEvidence':'same manufacturer + normalized name/family only; MFDS code/strength/form/pack must be verified',
                'strengthEvidence':row.get('prodComp',''), 'formEvidence':row.get('prodSungsangNm',''), 'packEvidence':row.get('packing',''),
                'photoType':'unreviewed', 'rightsStatus':'permission_unconfirmed_all_rights_reserved',
                'rightsEvidenceUrl':'https://www.hanmi.co.kr/business/product/finder/list.hm',
                'existingCandidate':url in prior_urls, 'accessStatus':'not_requested', 'cropStatus':'not_prepared', 'publishStatus':'not_approved'})
    dae_url = 'https://www.daewoongbio.co.kr/api/product/list?pcateNo=2&page=1&category=2'
    ledger = json.loads((ROOT / 'requests.json').read_text())
    if dae_url in ledger and ledger[dae_url].get('file'):
        for row in json.loads((ROOT / ledger[dae_url]['file']).read_text())['data']['list']:
            linked, status = possible(row['productName'], '대웅바이오(주)', inventory)
            candidates.append({'manufacturer':'대웅바이오(주)', 'siteProductId':row['productNo'], 'productName':row['productName'],
                'productPage':f"https://www.daewoongbio.co.kr/ko/product/overview/{row['productNo']}", 'imageUrl':row['filePath'],
                'possibleItemSeqs':[item['itemSeq'] for item in linked], 'matchingNames':[item['name'] for item in linked],
                'identityStatus':status, 'matchingEvidence':'same manufacturer + name/family only; no confirmed MFDS mapping',
                'formEvidence':row.get('macte'), 'strengthEvidence':'unverified', 'packEvidence':'unverified',
                'photoType':'unreviewed', 'rightsStatus':'unconfirmed', 'accessStatus':'not_requested_host_403_stop',
                'rightsEvidenceUrl':'https://www.daewoongbio.co.kr/ko/privacy', 'cropStatus':'not_prepared', 'publishStatus':'not_approved'})
    path = ROOT / 'candidates.json'
    if path.exists():
        old = {(row['productPage'], row['imageUrl']):row for row in json.loads(path.read_text())}
        candidates = [old.get((row['productPage'], row['imageUrl']), row) for row in candidates]
    path.write_text(json.dumps(candidates, ensure_ascii=False, indent=2))
    print(json.dumps({'hanmiCatalogRows':len(products), 'pages':len(pages), 'candidateUrls':len(candidates), 'linkedItems':len({seq for row in candidates for seq in row['possibleItemSeqs']})}))

def images(limit):
    from PIL import Image
    path = ROOT / 'candidates.json'
    candidates = json.loads(path.read_text())
    count = 0
    for row in candidates:
        if row['manufacturer'] != '한미약품(주)' or not row['possibleItemSeqs'] or row['accessStatus'] != 'not_requested': continue
        if count >= limit: break
        result = fetch(row['imageUrl'])
        row['accessStatus'] = result.get('status')
        row['accessEvidence'] = result
        if result.get('file'):
            try:
                with Image.open(ROOT / result['file']) as image:
                    image.load()
                    row.update(width=image.width, height=image.height, imageFormat=image.format, localOriginal=result['file'])
            except Exception as error: row['decodeError'] = str(error)
        count += 1
        path.write_text(json.dumps(candidates, ensure_ascii=False, indent=2))
        if result.get('status') in (401,403,429) or result.get('status') is None: break
    print(json.dumps({'newChecks':count, 'remaining':sum(row['manufacturer']=='한미약품(주)' and bool(row['possibleItemSeqs']) and row['accessStatus']=='not_requested' for row in candidates)}))

if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--catalog', action='store_true')
    parser.add_argument('--images', type=int, default=0)
    args = parser.parse_args()
    if args.catalog: collect()
    if args.images: images(args.images)
