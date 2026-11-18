"""Set up/clean up a localhost-only real Auth/RPC inventory UI fixture.

Read local Supabase status from /private/tmp/yakri-local-stack.json (mode600).
Run `supabase status --workdir backend -o json` into that file privately first.
Never use this script with a hosted project. No production credentials or data.
"""
from pathlib import Path
import argparse
import csv
import io
import json
import secrets
import subprocess
import sys
import urllib.request
from urllib.parse import urlparse
import uuid
from datetime import datetime, timezone

ROOT = Path(__file__).resolve().parents[1]
STATE = Path('/private/tmp/yakri-inventory-ui-fixture.json')
HARNESS = ROOT / 'apps/pharmacy_portal/.inventory-local-qa.html'
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('action', choices=('setup', 'cleanup'))
args = parser.parse_args()
settings = json.loads(Path('/private/tmp/yakri-local-stack.json').read_text())
base = settings['API_URL'].rstrip('/')
assert urlparse(base).hostname in ('127.0.0.1', 'localhost'), 'Local stack required'

def api(path, data=None, method='POST', token=None):
    request = urllib.request.Request(base+path, method=method,
        data=None if data is None else json.dumps(data).encode(),
        headers={'apikey': settings['ANON_KEY'] if token else settings['SERVICE_ROLE_KEY'],
                 'Authorization': 'Bearer '+(token or settings['SERVICE_ROLE_KEY']),
                 'Content-Type': 'application/json'})
    with urllib.request.urlopen(request, timeout=15) as response:
        raw=response.read()
        return json.loads(raw) if raw else None

def sql(command):
    result = subprocess.run(['docker','exec','-i','supabase_db_backend','psql',
        '-U','postgres','-d','postgres','-v','ON_ERROR_STOP=1'],
        input=command, text=True, capture_output=True)
    if result.returncode: raise RuntimeError(result.stderr)

def cleanup():
    if STATE.exists():
        state=json.loads(STATE.read_text())
        user=str(uuid.UUID(state['user']))
        ph=str(uuid.UUID(state['pharmacy']))
        request=str(uuid.UUID(state['request']))
        # UUID-bound fixture only; no global user/catalog cleanup.
        codes=','.join("'"+code+"'" for code in state['codes'])
        assert all(code.startswith('qa-inv-') and len(code)==19 for code in state['codes'])
        sql(f"""begin;
delete from yakri_private.pharmacy_inventory where pharmacy_id='{ph}';
delete from yakri_private.inventory_batches where pharmacy_id='{ph}';
delete from yakri_private.pharmacist_access where user_id='{user}' and pharmacy_id='{ph}';
delete from public.staff_registration_requests where id='{request}' and user_id='{user}';
delete from public.pharmacies where id='{ph}' and data_source='qa_inventory';
delete from public.medicines where product_code in ({codes}) and data_source='qa_inventory';
commit;""")
        api('/auth/v1/admin/users/'+user,method='DELETE')
        STATE.unlink()
    HARNESS.unlink(missing_ok=True)
    Path("/private/tmp/yakri-inventory-ui.csv").unlink(missing_ok=True)
    print('Local fixture and temporary QA page cleaned up')

if args.action=='cleanup':
    cleanup(); sys.exit()
assert not STATE.exists() and not HARNESS.exists(), 'Clean previous fixture first'
suffix=secrets.token_hex(5)
email=f'inventory-{suffix}@yakri.invalid'
password=secrets.token_urlsafe(24)
user=api('/auth/v1/admin/users',{'email':email,'password':password,'email_confirm':True})['id']
ph,req=str(uuid.uuid4()),str(uuid.uuid4())
codes=['qa-inv-'+suffix+'-a','qa-inv-'+suffix+'-b']
STATE.write_text(json.dumps({'user':user,'pharmacy':ph,'request':req,'codes':codes}))
STATE.chmod(0o600)
try:
    sql(f"""begin;
insert into public.profiles(id) values('{user}') on conflict do nothing;
insert into public.pharmacies(id,source_pharmacy_id,display_name,address,location,data_source,data_source_version)
values('{ph}','qa-inventory-{suffix}','재고 연동 QA 약국','합성 QA 주소 - 실제 약국 아님',extensions.st_setsrid(extensions.st_makepoint(0,0),4326)::extensions.geography,'qa_inventory','1');
insert into public.staff_registration_requests(id,user_id,pharmacy_name,address,credential_kind,credential_last4,status)
values('{req}','{user}','재고 연동 QA 약국','합성 QA 주소','pharmacist_license','0000','approved');
insert into yakri_private.pharmacist_access(user_id,pharmacy_id,request_id) values('{user}','{ph}','{req}');
insert into public.medicines(product_code,display_name,data_source,data_source_version)
values('{codes[0]}','로컬 QA 시험약 A','qa_inventory','1'),('{codes[1]}','로컬 QA 시험약 B','qa_inventory','1');
commit;""")
    # Real GoTrue session plus live-session-gated PostgREST RPC, not a forged JWT.
    session=api('/auth/v1/token?grant_type=password',{'email':email,'password':password})
    scope=api('/rest/v1/rpc/inventory_pharmacies',{},token=session['access_token'])
    assert len(scope)==1 and scope[0]['pharmacy_id']==ph
    rows=api('/rest/v1/rpc/inventory_list',{'selected_pharmacy_id':ph},token=session['access_token'])
    assert rows['total']==0
    stream=io.StringIO(newline='')
    writer=csv.writer(stream)
    writer.writerow(['약품코드','약품명','재고수량','단위','재고기준시각'])
    stamp=datetime.now(timezone.utc).isoformat()
    for code,name,quantity in [(codes[0],'로컬 QA 시험약 A',12),(codes[1],'로컬 QA 시험약 B',0)]:
        writer.writerow([code,name,quantity,'정',stamp])
    Path('/private/tmp/yakri-inventory-ui.csv').write_text('\ufeff'+stream.getvalue())
    public_config=json.dumps({'url':base,'key':settings['ANON_KEY'],'email':email,'password':password},ensure_ascii=False)
    HARNESS.write_text('''<!doctype html><html lang="ko"><meta charset="UTF-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>YakRi 재고 로컬 QA</title><div id="root"></div><script type="module">
import React from 'react';
import {createRoot} from 'react-dom/client';
import {createClient} from '@supabase/supabase-js';
import {InventoryPanel} from '/src/features/inventory/InventoryPanel.tsx';
import {SupabaseInventoryRepository} from '/src/features/inventory/inventoryRepository.ts';
import '/src/styles/global.css';
const config='''+public_config+''';
const client=createClient(config.url,config.key,{auth:{persistSession:false,autoRefreshToken:false}});
const {error}=await client.auth.signInWithPassword({email:config.email,password:config.password});
createRoot(document.getElementById('root')).render(React.createElement('main',{className:'portalPage contentWidth'},React.createElement('h1',null,'약국 재고 관리'),React.createElement('p',null,'로컬 QA 전용 · 합성 계정과 합성 재고 · 운영 데이터 아님'),error?React.createElement('p',{role:'alert'},'로컬 QA 인증 실패'):React.createElement(InventoryPanel,{repository:new SupabaseInventoryRepository(client)})));
</script></html>''')
    print('Real local Auth and scoped RPC passed. QA page: http://127.0.0.1:4187/.inventory-local-qa.html')
    print('Synthetic CSV: /private/tmp/yakri-inventory-ui.csv; clean up with this script cleanup')
except Exception:
    cleanup(); raise
