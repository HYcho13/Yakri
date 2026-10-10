"""Keep original sample bytes for review; do not publish or alter medicine imagery."""
import hashlib
import argparse
import io
import json
import time
from pathlib import Path
from urllib.request import Request, urlopen
from urllib.parse import urlsplit, quote
from urllib.error import HTTPError
from urllib.robotparser import RobotFileParser
from PIL import Image

HERE = Path(__file__).parent
AGENT = 'YakRiPackageAudit/1.0'


def missing_blob_robots(origin, status, body):
    # Azure Blob requires a container/path. /robots.txt has no blob path and
    # returns OutOfRangeInput, rather than an access-denied or crawl policy.
    return (urlsplit(origin).hostname == 'cellphhomeblob.blob.core.windows.net'
            and status == 400 and b'<Code>OutOfRangeInput</Code>' in body)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--manufacturer')
    parser.add_argument('--list-url-contains', help='Limit to an observed product-list route, e.g. OTC.')
    parser.add_argument('--checks-file', default='sample_checks.json')
    parser.add_argument('--limit', type=int, default=3)
    parser.add_argument('--max-image-mb', type=int, default=8)
    options = parser.parse_args()
    if not 1 <= options.max_image_mb <= 64:
        parser.error('max-image-mb must be between 1 and 64')
    size_limit = options.max_image_mb * 1_000_000
    if Path(options.checks_file).name != options.checks_file or not options.checks_file.endswith('.json'):
        parser.error('checks-file must be a local JSON filename')
    checks_path = HERE / options.checks_file
    images = HERE / 'original_samples'
    images.mkdir(exist_ok=True)
    rows = json.loads((HERE / 'candidates.json').read_text())
    checks = json.loads(checks_path.read_text()) if checks_path.exists() else []
    done = {r['imageUrl'] for r in checks}
    base_path = HERE / 'sample_checks.json'
    if options.checks_file != 'sample_checks.json' and base_path.exists():
        done.update(r['imageUrl'] for r in json.loads(base_path.read_text())
                    if not (r.get('httpStatus') == 400 and urlsplit(r['imageUrl']).hostname == 'cellphhomeblob.blob.core.windows.net'))
    counts, robots, stopped, failures = {}, {}, set(), {}
    for row in sorted(rows, key=lambda r: not bool(r['possibleItemSeqs'])):
        maker = row['manufacturer']
        if options.manufacturer and maker != options.manufacturer:
            continue
        if options.list_url_contains and options.list_url_contains not in row.get('listUrl', ''):
            continue
        if counts.get(maker, 0) >= options.limit:
            continue
        counts[maker] = counts.get(maker, 0) + 1
        if row['imageUrl'] in done:
            continue
        check = dict(row)
        url = row['imageUrl']
        parts = urlsplit(url)
        origin = parts.scheme + '://' + parts.netloc
        if origin in stopped:
            continue
        try:
            if origin not in robots:
                rule = RobotFileParser()
                try:
                    with urlopen(Request(origin + '/robots.txt', headers={'User-Agent': AGENT}), timeout=10) as response:
                        rule.parse(response.read(100_000).decode('utf-8', errors='replace').splitlines())
                except HTTPError as error:
                    body = error.read(100_000)
                    if error.code not in (404, 410) and not missing_blob_robots(origin, error.code, body):
                        raise
                    rule.parse([])
                    check['robotsEvidence'] = 'missing robots resource; no allow rule inferred from image response'
                robots[origin] = rule
            if not robots[origin].can_fetch(AGENT, url):
                raise ValueError('robots_disallowed')
            time.sleep(1)
            with urlopen(Request(quote(url, safe=':/?=&%+#'), headers={'User-Agent': AGENT}), timeout=20) as response:
                data = response.read(size_limit + 1)
            if len(data) > size_limit:
                raise ValueError('image_size_limit')
            image = Image.open(io.BytesIO(data))
            image.verify()
            name = hashlib.sha256(data).hexdigest()[:20] + '.' + image.format.lower()
            (images / name).write_bytes(data)
            check.update(status='valid_image', width=image.width, height=image.height, localFile='original_samples/' + name, sha256=hashlib.sha256(data).hexdigest())
            failures[origin] = 0
        except Exception as error:
            check.update(status='failed', error=type(error).__name__, reason=str(error) if isinstance(error, ValueError) else None, httpStatus=getattr(error, 'code', None))
            # A disallowed path is skipped, not a network failure for allowed paths.
            if str(error) != 'robots_disallowed':
                failures[origin] = failures.get(origin, 0) + 1
            if getattr(error, 'code', None) in (403, 429) or failures.get(origin, 0) >= 3:
                stopped.add(origin)
                check['sourcePaused'] = True
        checks.append(check)
        temporary = checks_path.with_suffix('.tmp')
        temporary.write_text(json.dumps(checks, ensure_ascii=False, indent=2) + '\n')
        temporary.replace(checks_path)
        print(maker, row['productLabel'], check['status'], flush=True)


if __name__ == '__main__':
    main()
