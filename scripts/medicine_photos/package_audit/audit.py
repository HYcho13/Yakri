"""Inventory every official photo-index item; discover candidates, never publish them."""
import argparse
import csv
import json
import re
import time
from collections import Counter, deque
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import urljoin, urlsplit, urldefrag, parse_qs, urlencode, urlunsplit
from urllib.request import Request, urlopen
from urllib.error import HTTPError
from urllib.robotparser import RobotFileParser

ROOT = Path(__file__).resolve().parents[3]
AGENT = 'YakRiPackageAudit/1.0'


class Page(HTMLParser):
    def __init__(self):
        super().__init__()
        self.images, self.links = [], []

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if tag == 'img':
            src = attrs.get('data-src') or attrs.get('src')
            if src:
                self.images.append((src, attrs.get('alt', '')))
        if tag == 'a' and attrs.get('href'):
            self.links.append(attrs['href'])


def read_page(url):
    with urlopen(Request(url, headers={'User-Agent': AGENT}), timeout=15) as response:
        if 'text/html' not in response.headers.get('Content-Type', ''):
            raise ValueError('not HTML')
        body = response.read(4_000_001)
        if len(body) > 4_000_000:
            raise ValueError('page too large')
        encoding = response.headers.get_content_charset() or 'utf-8'
        return response.url, body.decode(encoding, errors='replace')


def normalize(value):
    return re.sub(r'\s+', '', value).lower().replace('밀리그람', '밀리그램')


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--crawl', action='store_true')
    parser.add_argument('--sources-file', default='sources.json')
    parser.add_argument('--pages-per-source', type=int, default=12)
    args = parser.parse_args()
    here = Path(__file__).parent
    items = json.loads((ROOT / 'apps/patient_app/assets/data/medicine_photos.json').read_text())['items']
    sources = json.loads((here / args.sources_file).read_text())
    item_names = {}
    for item in items:
        names = item_names.setdefault(item['manufacturer'], {})
        names.setdefault(normalize(item['name']), []).append(item['itemSeq'])
    by_manufacturer = {s['manufacturer']: s for s in sources}
    fields = ['itemSeq', 'name', 'manufacturer', 'insuranceCodes', 'status', 'sourceUrl', 'rightsStatus']
    with (here / 'inventory.csv').open('w', newline='') as output:
        writer = csv.DictWriter(output, fieldnames=fields)
        writer.writeheader()
        for item in items:
            source = by_manufacturer.get(item['manufacturer'], {})
            writer.writerow({**{k: item[k] for k in fields[:3]}, 'insuranceCodes': '|'.join(item['insuranceCodes']),
                             'status': 'not_yet_reviewed', 'sourceUrl': source.get('url', ''),
                             'rightsStatus': source.get('rightsStatus', 'unreviewed')})
    counts = Counter(item['manufacturer'] for item in items)
    with (here / 'manufacturers.csv').open('w', newline='') as output:
        writer = csv.writer(output)
        writer.writerow(['manufacturer', 'itemCount', 'officialSource', 'rightsStatus'])
        for manufacturer, count in counts.most_common():
            source = by_manufacturer.get(manufacturer, {})
            writer.writerow([manufacturer, count, source.get('url', ''), source.get('rightsStatus', 'unreviewed')])
    if not args.crawl:
        print(f'inventory: {len(items)} items / {len(counts)} manufacturers')
        return
    candidate_path, check_path = here / 'candidates.json', here / 'page_checks.json'
    candidates = json.loads(candidate_path.read_text()) if candidate_path.exists() else []
    checks = json.loads(check_path.read_text()) if check_path.exists() else []
    completed_sources = {}
    for entry in checks:
        if entry.get('sourceComplete'):
            base = entry.get('auditSource')
            completed_sources[base] = max(completed_sources.get(base, 0), entry.get('pageLimit', 1))
    candidate_keys = {(c['manufacturer'], c['sourceUrl'], c['imageUrl'], c['alt']) for c in candidates}

    page_cache = {}
    for source in sources:
        base = source['url']
        if source.get('identityStatus') == 'third_party_directory_not_manufacturer':
            continue
        if completed_sources.get(base, 0) >= args.pages_per_source:
            continue
        host = urlsplit(base).netloc
        robots = RobotFileParser(urljoin(base, '/robots.txt'))
        try:
            try:
                with urlopen(Request(robots.url, headers={'User-Agent': AGENT}), timeout=5) as response:
                    robots.parse(response.read(500_000).decode('utf-8', errors='replace').splitlines())
            except HTTPError as error:
                if error.code in (404, 410):
                    robots.allow_all = True
                elif error.code in (401, 403):
                    robots.disallow_all = True
                else:
                    raise
        except Exception as error:
            checks.append({'url': base, 'status': 'robots_error', 'errorType': type(error).__name__})
            continue
        queue, seen = deque([base]), set()
        while queue and len(seen) < args.pages_per_source:
            url = urldefrag(queue.popleft())[0]
            if source.get('canonicalProductQueries'):
                parts = urlsplit(url)
                query = parse_qs(parts.query, keep_blank_values=False)
                if any(query.get(key) for key in ('PRD_DIVCD', 'PRD_EFFECTCD', 'PRD_NAME', 'search_keyword', 'search_keyword1', 'search_keyword2')):
                    continue
                if query.get('Page') == ['1']:
                    query.pop('Page')
                url = urlunsplit((parts.scheme, parts.netloc, parts.path, urlencode(sorted(query.items()), doseq=True), ''))
            if url in seen or urlsplit(url).netloc != host:
                continue
            seen.add(url)
            if not robots.can_fetch(AGENT, url):
                checks.append({'url': url, 'status': 'robots_disallowed'})
                continue
            print(f"{source['manufacturer']}: {len(seen)}/{args.pages_per_source} {url}", flush=True)
            time.sleep(1)
            try:
                if url in page_cache:
                    final, html = page_cache[url]
                else:
                    final, html = read_page(url)
                    page_cache[url] = (final, html)
                page = Page()
                page.feed(html)
                from site_adapters import extract
                extra_images, extra_links = extract(final, html)
                page.images.extend(extra_images)
                page.links.extend(extra_links)
                checks.append({'url': url, 'status': 'read', 'images': len(page.images)})
                for image, alt in page.images:
                    image_url = urljoin(final, image)
                    if urlsplit(image_url).scheme != 'https':
                        continue
                    possible = item_names.get(source['manufacturer'], {}).get(normalize(alt), []) if alt.strip() else []
                    key = (source['manufacturer'], final, image_url, alt)
                    if key in candidate_keys:
                        continue
                    candidate_keys.add(key)
                    candidates.append({'manufacturer': source['manufacturer'], 'sourceUrl': final, 'imageUrl': image_url,
                                       'alt': alt, 'possibleItemSeqs': possible, 'identityStatus': 'unreviewed',
                                       'photoType': 'unreviewed', 'rightsStatus': source['rightsStatus'], 'siteIdentityStatus': source.get('identityStatus', 'known_official_source')})
                links = [urljoin(final, link) for link in page.links]
                links.sort(key=lambda link: bool(re.search(r'view|content', urlsplit(link).path, re.I)))
                queue.extend(link for link in links if urlsplit(link).netloc == host and re.search(source.get('allowedPathPattern', r'product|prd|medicine|drug'), urlsplit(link).path, re.I))
            except Exception as error:
                checks.append({'url': url, 'status': 'request_failed', 'errorType': type(error).__name__})
            (here / 'candidates.json').write_text(json.dumps(candidates, ensure_ascii=False, indent=2))
            (here / 'page_checks.json').write_text(json.dumps(checks, ensure_ascii=False, indent=2))
        checks.append({'auditSource': base, 'sourceComplete': True, 'pageLimit': args.pages_per_source, 'pagesVisited': len(seen), 'queuedLinksRemaining': len(queue), 'status': 'source_pass_complete'})
        (here / 'page_checks.json').write_text(json.dumps(checks, ensure_ascii=False, indent=2))
    print(f'pages attempted: {len(checks)} / image references: {len(candidates)}; unreviewed, not published')


if __name__ == '__main__':
    main()
