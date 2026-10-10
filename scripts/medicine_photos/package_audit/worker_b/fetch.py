"""Public GET cache. No login, retry or access-limit workaround."""
import hashlib
import json
import time
import urllib.error
import urllib.request
from datetime import datetime, timezone
from pathlib import Path
from urllib.parse import urlparse
from urllib.robotparser import RobotFileParser

ROOT = Path(__file__).resolve().parent
ROOT.joinpath('cache').mkdir(exist_ok=True)

def fetch(url):
    ledger_path = ROOT / 'requests.json'
    ledger = json.loads(ledger_path.read_text()) if ledger_path.exists() else {}
    if url in ledger and 'nodename nor servname' not in ledger[url].get('error', ''):
        return ledger[url]
    host = urlparse(url).netloc
    stopped = ROOT / 'stopped_hosts.json'
    if stopped.exists() and host in json.loads(stopped.read_text()):
        return {'url': url, 'host': host, 'status': None, 'error': 'host_stopped_manual_evidence'}
    robots_url = f'{urlparse(url).scheme}://{host}/robots.txt'
    if not url.endswith('/robots.txt'):
        robot = ledger.get(robots_url)
        if robot is None: robot = fetch(robots_url)
        if robot.get('status') == 200:
            rules = RobotFileParser()
            rules.parse((ROOT / robot['file']).read_text(errors='replace').splitlines())
            if not rules.can_fetch('YakRi-PhotoResearch', url):
                return {'url': url, 'host': host, 'status': None, 'error': 'robots_disallow'}
            delay = rules.crawl_delay('YakRi-PhotoResearch') or 1
            last = max((datetime.fromisoformat(row['checkedAt'].replace('Z','+00:00')).timestamp() for row in ledger.values() if row['host'] == host and row.get('checkedAt')), default=0)
            if delay > 1 and time.time() - last < delay:
                return {'url':url, 'host':host, 'status':None, 'error':'robots_crawl_delay_deferred', 'retryAfterSeconds':round(delay - (time.time() - last))}
        elif robot.get('status') not in (404, 410):
            return {'url': url, 'host': host, 'status': None, 'error': 'robots_unverified'}
    previous = [row for row in ledger.values() if row['host'] == host and 'nodename nor servname' not in row.get('error', '')]
    failures = [row for row in previous if not row['url'].endswith('/robots.txt') and (row.get('status', 0) == 0 or (row.get('status') or 0) >= 400)]
    if any(row.get('status') in (401, 403, 429) for row in previous) or len(failures) >= 2:
        return {'url': url, 'host': host, 'status': None, 'error': 'host_stopped_access_limit_or_repeated_failure'}
    time.sleep(1)
    path = ROOT / 'cache' / hashlib.sha256(url.encode()).hexdigest()
    result = {'url': url, 'host': host, 'checkedAt': time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime())}
    try:
        request = urllib.request.Request(url, headers={'User-Agent': 'YakRi-PhotoResearch/1.0', 'Accept': '*/*'})
        with urllib.request.urlopen(request, timeout=20) as response:
            data = response.read(8 * 1024 * 1024 + 1)
            if len(data) > 8 * 1024 * 1024: raise ValueError('response_size_limit')
            result.update(status=response.status, finalUrl=response.url, contentType=response.headers.get('Content-Type'), bytes=len(data), sha256=hashlib.sha256(data).hexdigest(), file=str(path.relative_to(ROOT)))
            path.write_bytes(data)
    except urllib.error.HTTPError as error:
        result.update(status=error.code, error=str(error))
    except Exception as error:
        result.update(status=0, error=str(error))
    ledger[url] = result
    ledger_path.write_text(json.dumps(ledger, ensure_ascii=False, indent=2))
    return result

if __name__ == '__main__':
    import sys
    for url in sys.argv[1:]: print(json.dumps(fetch(url), ensure_ascii=False))
