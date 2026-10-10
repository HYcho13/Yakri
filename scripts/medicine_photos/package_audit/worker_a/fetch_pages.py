"""Fetch an explicit list of public pages with per-host robots and checkpoints."""
import argparse
import hashlib
import json
import re
import time
from pathlib import Path
from urllib.error import HTTPError
from urllib.parse import urlsplit
from urllib.request import Request, urlopen
from urllib.robotparser import RobotFileParser

HERE = Path(__file__).parent
AGENT = 'YakRiPackageAudit/1.0'


def decode_page(data, declared=None):
    meta = re.search(br'charset\s*=\s*["\x27]?\s*([a-zA-Z0-9_-]+)', data[:8192])
    choices = [declared, meta[1].decode('ascii') if meta else None, 'utf-8', 'cp949']
    for charset in choices:
        if not charset:
            continue
        try:
            return data.decode(charset), charset
        except (UnicodeDecodeError, LookupError):
            continue
    # A legacy page can contain a few malformed bytes. Pick the decoding that
    # loses the fewest characters instead of replacing every Korean syllable.
    fallbacks = []
    for charset in choices:
        if charset:
            try:
                decoded = data.decode(charset, errors='replace')
                fallbacks.append((decoded.count('\ufffd'), decoded, charset))
            except LookupError:
                pass
    _, decoded, charset = min(fallbacks, key=lambda r:r[0])
    return decoded, charset + '-replacement'


def main():
    args = argparse.ArgumentParser()
    args.add_argument('request_file')
    options = args.parse_args()
    requests = json.loads(Path(options.request_file).read_text())
    cache = HERE / 'pages'
    cache.mkdir(exist_ok=True)
    log_file = HERE / 'fetch_log.json'
    log = json.loads(log_file.read_text()) if log_file.exists() else []
    done = {row['url'] for row in log if row['status'] == 'ok'}
    robots = {}
    stopped = set()
    for url in requests:
        if url in done:
            continue
        parts = urlsplit(url)
        origin = parts.scheme + '://' + parts.netloc
        if origin in stopped:
            continue
        row = {'url': url, 'fetchedAt': '2026-09-27'}
        try:
            if origin not in robots:
                rule = RobotFileParser()
                try:
                    with urlopen(Request(origin + '/robots.txt', headers={'User-Agent': AGENT}), timeout=10) as response:
                        rule.parse(response.read(100_000).decode('utf-8', errors='replace').splitlines())
                except HTTPError as error:
                    if error.code not in (404, 410):
                        raise
                    rule.parse([])
                robots[origin] = rule
            if not robots[origin].can_fetch(AGENT, url):
                row['status'] = 'robots_disallowed'
            else:
                time.sleep(1)
                with urlopen(Request(url, headers={'User-Agent': AGENT}), timeout=20) as response:
                    data = response.read(4_000_001)
                    if len(data) > 4_000_000:
                        raise ValueError('page_size_limit')
                    html, charset = decode_page(data, response.headers.get_content_charset())
                    filename = hashlib.sha256(url.encode()).hexdigest()[:16] + '.html'
                    (cache / filename).write_text(html)
                    row.update(status='ok', file=filename, finalUrl=response.url, bytes=len(data), sourceCharset=charset)
        except Exception as error:
            row.update(status='failed', error=type(error).__name__, httpStatus=getattr(error, 'code', None))
            if getattr(error, 'code', None) in (403, 429):
                stopped.add(origin)
        log.append(row)
        log_file.write_text(json.dumps(log, ensure_ascii=False, indent=2) + '\n')
        print(row, flush=True)


if __name__ == '__main__':
    main()
