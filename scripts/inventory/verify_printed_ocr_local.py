"""Verify reviewed OCR -> real local Auth/RPC preview/commit/list, then clean up.

Requires the existing local Supabase stack/status file from qa_inventory_local.py.
No hosted API is accepted. No real pharmacy stock or production credentials.
OCR recognition is measured separately; this checks the explicit review boundary
and server application of that controlled OCR result, not browser/native E2E.
"""
from datetime import datetime, timezone
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
from urllib.error import HTTPError
from urllib.parse import urlparse
from urllib.request import Request, urlopen
import uuid

ROOT = Path(__file__).resolve().parents[2]
FIXTURE = ROOT / 'scripts/qa_inventory_local.py'
HARNESS = ROOT / 'apps/pharmacy_portal/.inventory-local-qa.html'
STATE = Path('/private/tmp/yakri-inventory-ui-fixture.json')
METRICS = ROOT / 'data/samples/printed_inventory_20261117/web_ocr_metrics.json'
REPORT = ROOT / 'output/qa/inventory_ocr_rpc_20261117.json'


def main():
    os.umask(0o077)
    if STATE.exists() or HARNESS.exists():
        raise RuntimeError('Existing local QA fixture present; do not overwrite it')
    settings = json.loads(Path('/private/tmp/yakri-local-stack.json').read_text())
    base = settings['API_URL'].rstrip('/')
    origin = urlparse(base)
    if origin.hostname not in ('127.0.0.1', 'localhost') or origin.username or origin.password:
        raise RuntimeError('Local stack required')
    metrics = json.loads(METRICS.read_text())
    result = next(row for row in metrics['files'] if row['filename'] == 'synthetic_stock_print.png')
    image = METRICS.parent / result['filename']
    if hashlib.sha256(image.read_bytes()).hexdigest() != result['image_sha256']:
        raise RuntimeError('OCR metrics/image hash mismatch')
    drafts = result['draft_rows']
    expected = [('QA-PRINT-001', 'Synthetic stock item A', '12', 'tablets'),
                ('QA-PRINT-002', 'Synthetic stock item B', '0', 'capsules')]
    if [(r['product_code'], r['display_name'], r['quantity'], r['unit']) for r in drafts] != expected:
        raise RuntimeError('Controlled OCR rows did not match reviewed reference')
    if any(r['as_of'] for r in drafts):
        raise RuntimeError('Control should require explicit stock timestamp')
    report = {
        'scope': 'Real local Auth/PostgREST; reviewed controlled OCR rows; not production/vendor/browser/native E2E',
        'evaluated_at': datetime.now(timezone.utc).isoformat(),
        'image_sha256': result['image_sha256'],
        'source_kind': 'csv',
        'manual_review': 'Operator maps the two synthetic image IDs/names to generated local fixture catalog entries, explicitly translates tablets/capsules to 정/캡슐, and supplies the stock timestamp. No fuzzy identity or timestamp inference.',
    }
    fixture_started = False
    try:
        setup = subprocess.run([sys.executable, str(FIXTURE), 'setup'], capture_output=True, text=True)
        if setup.returncode:
            raise RuntimeError('Local fixture setup failed; sensitive output suppressed')
        fixture_started = True
        state = json.loads(STATE.read_text())
        match = re.search(r'const config=(\{[^\n]+\});', HARNESS.read_text())
        if not match:
            raise RuntimeError('Local fixture harness configuration missing')
        config = json.loads(match.group(1))
        if config['url'].rstrip('/') != base:
            raise RuntimeError('Unexpected local harness origin')

        def api(path, body, token=None):
            headers = {'apikey': config['key'], 'Content-Type': 'application/json'}
            if token:
                headers['Authorization'] = 'Bearer ' + token
            req = Request(base + path, data=json.dumps(body).encode(), method='POST', headers=headers)
            with urlopen(req, timeout=15) as response:
                return json.loads(response.read())

        token = api('/auth/v1/token?grant_type=password', {
            'email': config['email'], 'password': config['password'],
        })['access_token']

        def rpc(name, body):
            return api('/rest/v1/rpc/' + name, body, token)

        pharmacy = state['pharmacy']
        items = []
        timestamp = datetime.now(timezone.utc).isoformat()
        for index, row in enumerate(drafts):
            items.append({
                'product_code': state['codes'][index],
                'display_name': '로컬 QA 시험약 ' + ('A' if index == 0 else 'B'),
                'quantity': row['quantity'],
                'unit': ['정', '캡슐'][index],
                'as_of': timestamp,
            })
        original = [dict(row) for row in drafts]
        # Raw OCR IDs cannot be mistaken for official local products.
        invalid = rpc('inventory_prepare', {
            'selected_pharmacy_id': pharmacy, 'items': drafts, 'source_kind': 'csv',
        })
        assert invalid['batch_id'] is None and len(invalid['errors']) == 2
        blank_time = [dict(row, as_of='') for row in items]
        invalid_time = rpc('inventory_prepare', {
            'selected_pharmacy_id': pharmacy, 'items': blank_time, 'source_kind': 'csv',
        })
        assert invalid_time['batch_id'] is None and len(invalid_time['errors']) == 2
        preview = rpc('inventory_prepare', {
            'selected_pharmacy_id': pharmacy, 'items': items, 'source_kind': 'csv',
        })
        assert preview['batch_id'] and preview['count'] == 2 and not preview['errors']
        before = rpc('inventory_list', {'selected_pharmacy_id': pharmacy})
        assert before['total'] == 0
        committed = rpc('inventory_commit', {'target_batch': preview['batch_id']})
        assert committed['applied_count'] == 2 and committed['already_applied'] is False
        after = rpc('inventory_list', {'selected_pharmacy_id': pharmacy})
        observed = sorted((r['display_name'], r['quantity'], r['unit'], r['source_type'], r['version']) for r in after['rows'])
        assert after['total'] == 2
        assert observed == [('로컬 QA 시험약 A', 12, '정', 'csv', 1), ('로컬 QA 시험약 B', 0, '캡슐', 'csv', 1)]
        duplicate = rpc('inventory_prepare', {
            'selected_pharmacy_id': pharmacy, 'items': items, 'source_kind': 'csv',
        })
        duplicate_commit = rpc('inventory_commit', {'target_batch': duplicate['batch_id']})
        assert duplicate_commit['already_applied'] is True and duplicate_commit['applied_count'] == 0
        repeated = rpc('inventory_list', {'selected_pharmacy_id': pharmacy})
        assert all(r['version'] == 1 for r in repeated['rows'])
        foreign_status = None
        try:
            rpc('inventory_list', {'selected_pharmacy_id': str(uuid.uuid4())})
        except HTTPError as error:
            foreign_status = error.code
        assert foreign_status == 403
        assert drafts == original
        report.update({
            'raw_ocr_rejected': True,
            'missing_timestamp_rejected': True,
            'preview_rows': preview['count'],
            'stock_before_commit': before['total'],
            'first_commit': committed,
            'stock_after_commit': after['total'],
            'reviewed_rows': [{'name': r[0], 'quantity': r[1], 'unit': r[2], 'source_type': r[3], 'version': r[4]} for r in observed],
            'reimport_commit': duplicate_commit,
            'versions_unchanged_after_duplicate': True,
            'foreign_pharmacy_status': foreign_status,
            'raw_ocr_unchanged': True,
            'passed': True,
        })
    finally:
        if fixture_started:
            cleanup = subprocess.run([sys.executable, str(FIXTURE), 'cleanup'], capture_output=True, text=True)
            report['cleanup_passed'] = cleanup.returncode == 0 and not STATE.exists() and not HARNESS.exists()
            if not report['cleanup_passed']:
                raise RuntimeError('Generated local fixture cleanup needs attention; output suppressed')
        REPORT.parent.mkdir(parents=True, exist_ok=True)
        REPORT.write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n')
    print('Reviewed OCR -> local Auth/RPC passed: preview2, stock0 before commit, commit2, duplicate0, foreign403; fixture cleaned')
    print('Report: ' + str(REPORT.relative_to(ROOT)))


if __name__ == '__main__':
    main()
