"""Huons validated public list batch. Original order; cached GET, stop on failures."""
import argparse
import csv
import html
import json
import re
from urllib.parse import urljoin, urlparse, parse_qs
from fetch import ROOT, fetch
from harvest import possible
from PIL import Image

BASE = 'https://www.huons.com/kor/home.php?go=item.list'


def parse_products(text, url):
    products = []
    for link, body in re.findall(r'<a[^>]+href=["\x27]([^"\x27]+)["\x27][^>]*>([\s\S]*?)</a>', text, re.I):
        if 'item.view' not in link:
            continue
        image = re.search(r'<img[^>]+src=["\x27]([^"\x27]+)', body, re.I)
        title = re.search(r'<p\b[^>]*class=["\x27]tit["\x27][^>]*>(.*?)</p>', body, re.S)
        if not image or not title:
            continue
        page = urljoin(url, html.unescape(link))
        products.append({'manufacturer': '(주)휴온스', 'siteProductId': parse_qs(urlparse(page).query)['num'][0],
                         'productName': html.unescape(re.sub('<[^>]+>', '', title.group(1))).strip(),
                         'productPage': page, 'imageUrl': urljoin(url, html.unescape(image.group(1)))})
    offsets = sorted({int(x) for x in re.findall(r'go=item.list[^"\x27<>]*?start=(\d+)', text)})
    return products, offsets


def run(pages, images):
    reviews = json.loads((ROOT / 'batch2_sample_reviews.json').read_text())
    assert sum(r['manufacturer'] == '(주)휴온스' and r['photoType'] in ('single_product_box', 'single_product_bottle', 'same_product_multiple_pack_sizes') for r in reviews) >= 3
    path = ROOT / 'huons_candidates.json'
    old = json.loads(path.read_text()) if path.exists() else []
    known = {r['siteProductId']: r for r in old}
    inventory = list(csv.DictReader((ROOT.parent / 'inventory.csv').open(encoding='utf-8-sig')))
    targets = set(json.loads((ROOT.parent / 'target_item_seqs.json').read_text()))
    offset = 0
    completed = []
    complete = False
    reason = 'page_limit_checkpoint'
    for _ in range(pages):
        url = BASE if offset == 0 else BASE + f'&start={offset}&s_subj=&s_new=&s_que='
        response = fetch(url)
        if response.get('status') != 200:
            reason = response.get('error', 'access_failed'); break
        text = (ROOT / response['file']).read_text(errors='replace')
        rows, offsets = parse_products(text, url)
        completed.append(offset)
        for row in rows:
            if row['siteProductId'] in known:
                continue
            linked, status = possible(row['productName'], row['manufacturer'], inventory)
            row.update(possibleItemSeqs=[r['itemSeq'] for r in linked], identityStatus=status,
                       matchingEvidence='same manufacturer + normalized name/family only; not code approval',
                       sourceListUrl=url, photoType='unreviewed', rightsStatus='permission_unconfirmed',
                       rightsEvidenceUrl=BASE, accessStatus='not_requested', publishStatus='not_approved')
            known[row['siteProductId']] = row
        future = [n for n in offsets if n > offset]
        if not rows or not future:
            complete = True; reason = 'no_next_page_in_public_pagination'
        path.write_text(json.dumps(list(known.values()), ensure_ascii=False, indent=2))
        (ROOT / 'huons_checkpoint.json').write_text(json.dumps({'completedOffsets': completed, 'catalogProducts': len(known), 'complete': complete, 'stopReason': reason}, ensure_ascii=False, indent=2))
        if len(completed) % 5 == 0: print(f'pages={len(completed)} products={len(known)}', flush=True)
        if complete: break
        offset = min(future)
    requested = 0
    for row in known.values():
        if not (set(row['possibleItemSeqs']) & targets): continue
        if row.get('accessStatus') == 'decoded_unreviewed': continue
        ledger = json.loads((ROOT / 'requests.json').read_text())
        if row['imageUrl'] not in ledger:
            if requested >= images: break
            requested += 1
        result = fetch(row['imageUrl'])
        row['accessStatus'] = result.get('error', str(result.get('status')))
        if result.get('status') == 200:
            try:
                with Image.open(ROOT / result['file']) as im:
                    row.update(width=im.width, height=im.height, originalSha256=result['sha256'], originalFile=result['file'], accessStatus='decoded_unreviewed')
            except Exception as error:
                row['accessStatus'] = 'not_decodable_' + str(error)
        path.write_text(json.dumps(list(known.values()), ensure_ascii=False, indent=2))
        if result.get('status') != 200: break
        if requested and requested % 20 == 0: print(f'new_images={requested}', flush=True)
    print(json.dumps({'catalogProducts': len(known), 'catalogComplete': complete, 'newImageRequests': requested, 'potentialLinkedItems': len({c for row in known.values() for c in row['possibleItemSeqs']}), 'servicePotentialItems': len({c for row in known.values() for c in row['possibleItemSeqs']} & targets)}, ensure_ascii=False))


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--pages', type=int, default=30)
    parser.add_argument('--images', type=int, default=80)
    args = parser.parse_args()
    run(args.pages, args.images)
