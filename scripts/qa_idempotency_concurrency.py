"""Isolated local-DB concurrency regression; synthetic IDs only; removes fixtures.

Requires running local Docker container supabase_db_backend. Refuses to replace an
existing function/table. No production database, user data, or client token is used.
"""
from pathlib import Path
import json
import re
import subprocess
import time
import uuid

ROOT = Path(__file__).resolve().parents[1]
MIGRATION = ROOT / 'backend/supabase/migrations/20261117114749_inquiry_idempotent_request.sql'
CMD = ['docker', 'exec', '-i', 'supabase_db_backend', 'psql', '-U', 'postgres', '-d', 'postgres', '-qAt', '-v', 'ON_ERROR_STOP=1']

def sql(text, expected=0):
    p = subprocess.run(CMD, input=text, text=True, capture_output=True, timeout=15)
    if p.returncode != expected:
        raise RuntimeError('Local SQL command failed; verify local fixture schema and database logs')
    return p.stdout.strip()

actor, other, sid, osid, ph, key, token = [str(uuid.uuid4()) for _ in range(7)]
code = 'qa-idem-' + uuid.uuid4().hex[:12]
created = False
assert sql("select coalesce(to_regclass('yakri_private.demo_inquiry_request_keys')::text,'absent')") == 'absent'
assert sql("select coalesce(to_regprocedure('public.create_demo_inquiry_v2(jsonb,uuid,double precision,double precision,integer,uuid,uuid,uuid)')::text,'absent')") == 'absent'
assert sql("select coalesce(to_regprocedure('public.create_project_inquiry_v2(jsonb,uuid,uuid,uuid,uuid)')::text,'absent')") == 'absent'

try:
    sql('begin;\n' + MIGRATION.read_text() + '\ncommit;')
    created = True
    sql(f"""begin;
      insert into auth.users(id,email,email_confirmed_at) values ('{actor}','{actor}@yakri.invalid',now()),('{other}','{other}@yakri.invalid',now());
      insert into public.profiles(id) values('{actor}'),('{other}') on conflict do nothing;
      insert into auth.sessions(id,user_id) values('{sid}','{actor}'),('{osid}','{other}');
      insert into public.user_agreements(user_id,document_type,document_version) values
        ('{actor}','service_terms','2026-09-17'),('{actor}','privacy_policy','2026-09-25'),
        ('{other}','service_terms','2026-09-17'),('{other}','privacy_policy','2026-09-25')
        on conflict(user_id,document_type,document_version) do update set withdrawn_at=null;
      insert into public.pharmacies(id,source_pharmacy_id,display_name,address,location,data_source,data_source_version,is_demo_participating)
        values('{ph}','qa-{ph}','Synthetic QA pharmacy','synthetic address',extensions.st_setsrid(extensions.st_makepoint(126.671,37.641),4326)::extensions.geography,'qa-idempotency','1',true);
      insert into public.medicines(product_code,display_name,data_source,data_source_version) values('{code}','Synthetic QA medicine','qa-idempotency','1');
      commit;""")
    def claim(owner, session):
        claims = json.dumps({'sub': owner, 'role': 'authenticated', 'session_id': session})
        return f"select set_config('request.jwt.claims','{claims}',true); set local role authenticated;"
    def call(owner, session, request_token=token, radius=1000, latitude=37.641, expected_owner=None):
        item = json.dumps([{'displayName':'Synthetic QA medicine','productCode':code}])
        expected_owner = expected_owner or owner
        return f"{claim(owner,session)} select (public.create_demo_inquiry_v2('{item}'::jsonb,'{ph}',{latitude},126.671,{radius},'{key}','{request_token}','{expected_owner}')).id;"
    first_sql = 'begin; ' + call(actor,sid) + ' select pg_sleep(2); commit;'
    other_sql = 'begin; ' + call(actor,sid) + ' commit;'
    first = subprocess.Popen(CMD, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    first.stdin.write(first_sql); first.stdin.close()
    time.sleep(.4)
    start = time.monotonic()
    second = subprocess.run(CMD,input=other_sql,text=True,capture_output=True,timeout=15)
    elapsed = time.monotonic()-start
    first_out = first.stdout.read(); first_err = first.stderr.read(); first.wait(timeout=15)
    if first.returncode or second.returncode: raise RuntimeError('Concurrent RPC failed')
    pattern = re.compile(r'^[a-f0-9]{8}-[a-f0-9-]{27}$', re.M)
    ids1,ids2 = pattern.findall(first_out),pattern.findall(second.stdout)
    assert len(ids1)==len(ids2)==1 and ids1==ids2, 'concurrent calls returned different inquiries'
    assert elapsed>1, 'second request did not demonstrably wait for uncommitted first request'
    assert sql(f"select count(*) from public.demo_inquiries where patient_id='{actor}' and pharmacy_id='{ph}'") == '1'
    assert sql('begin; '+call(actor,sid)+' commit;').splitlines()[-1] == ids1[0]
    def must_fail(statement, expected):
        failure = subprocess.run(CMD, input='begin; '+statement+' commit;', text=True, capture_output=True, timeout=15)
        assert failure.returncode != 0 and expected in failure.stderr, f'Expected rejection {expected}'
    must_fail(call(actor,sid,request_token=str(uuid.uuid4())), 'idempotency_mismatch')
    must_fail(call(actor,sid,radius=2000), 'idempotency_mismatch')
    must_fail(call(actor,sid,expected_owner=other), 'authentication_and_request_id_required')
    assert sql('begin; '+call(actor,sid,latitude=37.64101)+' commit;').splitlines()[-1] == ids1[0]
    other_id=sql('begin; '+call(other,osid)+' commit;').splitlines()[-1]
    assert other_id != ids1[0]
    def revoke_while_waiting(revoke, expected):
        lock = f"begin; select pg_advisory_xact_lock(hashtextextended('{actor}:{key}',0)); select pg_sleep(2); commit;"
        holder = subprocess.Popen(CMD, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        holder.stdin.write(lock); holder.stdin.close()
        time.sleep(.3)
        waiter = subprocess.Popen(CMD, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        waiter.stdin.write('begin; '+call(actor,sid)+' commit;'); waiter.stdin.close()
        time.sleep(.4)
        sql(revoke)
        holder_out = holder.stdout.read(); holder_err = holder.stderr.read(); holder.wait(timeout=15)
        waiter_out = waiter.stdout.read(); waiter_err = waiter.stderr.read(); waiter.wait(timeout=15)
        assert holder.returncode == 0 and waiter.returncode != 0 and expected in waiter_err
    revoke_while_waiting(f"delete from auth.sessions where id='{sid}';", 'active_session_required')
    sql(f"insert into auth.sessions(id,user_id) values('{sid}','{actor}');")
    revoke_while_waiting(f"update public.user_agreements set withdrawn_at=now() where user_id='{actor}' and document_type='service_terms';", 'active_profile_and_agreements_required')
    print(json.dumps({'scope':'local synthetic DB; fixtures removed','concurrent_same_id':True,'concurrent_wait_seconds':round(elapsed,2),'same_owner_rows':1,'replay_same_id':True,'wrong_token_rejected':True,'different_payload_rejected':True,'other_user_isolated':True,'changed_gps_replays_original':True,'wrong_owner_rejected':True,'lock_wait_revoked_session_rejected':True,'lock_wait_revoked_consent_rejected':True}))
finally:
    if created:
        # Fail closed if anything outside this synthetic fixture touched the table.
        count=sql(f"select count(*) from yakri_private.demo_inquiry_request_keys where owner_id not in ('{actor}','{other}')")
        if count != '0': raise RuntimeError('Unexpected local entries; refusing to drop test objects')
        sql(f"""begin;
          delete from public.demo_inquiries where patient_id in ('{actor}','{other}') and pharmacy_id='{ph}';
          delete from public.medicines where product_code='{code}' and data_source='qa-idempotency';
          delete from public.pharmacies where id='{ph}' and data_source='qa-idempotency';
          delete from auth.users where id in ('{actor}','{other}');
          drop function public.create_project_inquiry_v2(jsonb,uuid,uuid,uuid,uuid);
          drop function public.create_demo_inquiry_v2(jsonb,uuid,double precision,double precision,integer,uuid,uuid,uuid);
          drop table yakri_private.demo_inquiry_request_keys;
          commit;""")
