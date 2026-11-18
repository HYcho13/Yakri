"""Verify synthetic Docker gateway -> local Postgres RPCs; always rollback fixtures."""
import json
import pathlib
import subprocess
import urllib.error
import urllib.request

root = pathlib.Path(__file__).resolve().parents[2]
values = dict(line.split('=', 1) for line in
              (pathlib.Path.home() / '.yakri/inventory-demo.env').read_text().splitlines()
              if '=' in line)
url = 'http://127.0.0.1:8799/v1/pharmacies/11111111-1111-4111-8111-111111111111/inventory'
try:
    urllib.request.urlopen(url, timeout=5)
    raise AssertionError('missing key accepted')
except urllib.error.HTTPError as error:
    assert error.code == 401
with urllib.request.urlopen(urllib.request.Request(url, headers={
    'X-Inventory-Key': values['INVENTORY_CONNECTOR_KEY']}), timeout=5) as response:
    body = json.load(response)
assert body['source'] == 'mysql_demo' and len(body['rows']) == 2
assert {r['quantity'] for r in body['rows']} == {'30', '0'}
assert {r['unit'] for r in body['rows']} == {'캡슐', '정'}
check = subprocess.run(['docker', 'exec', '-i', 'yakri-inventory-demo-mysql-1',
    'sh', '-c', 'MYSQL_PWD="$MYSQL_PASSWORD" mysql -u inventory_reader inventory_demo'],
    input='UPDATE inventory SET quantity=quantity;', text=True, capture_output=True)
assert check.returncode != 0 and '1142' in check.stderr, 'reader write allowed'
print('MySQL -> authenticated gateway: 2 rows, Korean units, missing-key denial, read-only user passed')
source = (root / 'backend/supabase/tests/pharmacy_inventory_step1.sql').read_text()
prefix = source.split(" code:='inv-'")[0]
rows = json.dumps(body['rows'], ensure_ascii=False).replace("'", "''")
sql = prefix + f"""
 items:='{rows}'::jsonb;
 insert into public.medicines(product_code,display_name,data_source,data_source_version)
 select x->>'product_code',x->>'display_name','qa_inventory_connector','1' from jsonb_array_elements(items)x on conflict(product_code) do nothing;
 perform set_config('request.jwt.claim.sub',actor::text,true);perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'session_id',sid)::text,true);
 p:=public.inventory_prepare(ph,items,'mysql_demo');
 if p->>'batch_id' is null then raise exception 'mysql_preview_failed: %',p->'errors';end if;
 if (public.inventory_list(ph)->>'total')::int<>0 then raise exception 'preview_mutated';end if;
 perform public.inventory_commit((p->>'batch_id')::uuid);
 if (public.inventory_list(ph)->>'total')::int<>2 then raise exception 'mysql_commit_failed';end if;
end;$$;
rollback;
"""
result = subprocess.run(['docker', 'exec', '-i', 'supabase_db_backend', 'psql',
    '-U', 'postgres', '-d', 'postgres', '-v', 'ON_ERROR_STOP=1'],
    input=sql, text=True, capture_output=True)
assert result.returncode == 0, result.stderr
print('Gateway payload -> assigned local RPC preview -> explicit commit -> query: passed; fixtures rolled back')
print('Local-only integration: Edge HTTP authentication, production catalog and app E2E are separate checks.')
