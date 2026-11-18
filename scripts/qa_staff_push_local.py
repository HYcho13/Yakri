"""Local-only GoTrue/PostgREST registration smoke test. Never targets hosted DB.

Requires local Supabase stack and docker. Creates isolated synthetic fixtures and
one ephemeral Vault key, then removes exactly those fixtures in finally. Prints no
passwords, JWTs, service keys, device tokens or encryption keys.
"""
import json
import secrets
import subprocess
import time
import urllib.error
import urllib.request
import uuid
from pathlib import Path
from urllib.parse import urlparse

ROOT = Path(__file__).resolve().parents[1]
settings = json.loads(subprocess.run(['supabase', 'status', '--workdir', 'backend', '-o', 'json'],cwd=ROOT,capture_output=True,text=True,check=True).stdout)
base = settings['API_URL'].rstrip('/')
assert urlparse(base).hostname in ('127.0.0.1', 'localhost'), 'local stack required'
service, anon = settings['SERVICE_ROLE_KEY'], settings['ANON_KEY']

def sql(statement):
 result=subprocess.run(['docker','exec','-i','supabase_db_backend','psql','-X','-qAt','-U','postgres','-d','postgres','-v','ON_ERROR_STOP=1'],input=statement,text=True,capture_output=True)
 if result.returncode: raise RuntimeError('local SQL failed: '+result.stderr[-600:])
 return result.stdout.strip()

def api(path, body=None, *, bearer=None, admin=False):
 key=service if admin else anon
 request=urllib.request.Request(base+path,data=None if body is None else json.dumps(body).encode(),
  headers={'apikey':key,'Authorization':'Bearer '+(bearer or key),'Content-Type':'application/json'},method='POST')
 try:
  with urllib.request.urlopen(request,timeout=12) as res:
   raw=res.read(); return res.status, json.loads(raw) if raw else None
 except urllib.error.HTTPError as e:
  raw=e.read(); return e.code,json.loads(raw) if raw else None

check=sql("select to_regclass('yakri_private.staff_push_devices') is null and not exists(select 1 from vault.secrets where name='yakri_staff_push_token_key')")
assert check=='t', 'local push objects or key already exist; refusing to replace them'
actor, outsider, pharmacy, other_pharmacy, request_id, installation = [str(uuid.uuid4()) for _ in range(6)]
password='YakriLocal-'+secrets.token_urlsafe(18)+'!aA1'
created_users=[]
installed=False
vault_id=None
try:
 migration=(ROOT/'backend/supabase/migrations/20261117112616_staff_push_device_registration.sql').read_text()
 vault_id = sql('begin;\n'+migration+"\nselect vault.create_secret('local-synthetic-key-123456789012345678901234567890','yakri_staff_push_token_key');\ncommit;")
 uuid.UUID(vault_id)
 installed=True
 for identity in (actor,outsider):
  status,body=api('/auth/v1/admin/users',{'id':identity,'email':f'qa-push-{identity}@yakri.invalid','password':password,'email_confirm':True},admin=True)
  if status not in (200,201): raise RuntimeError(f'local synthetic user creation failed: {status}')
  created_users.append(identity)
 sql(f"""begin;
 insert into public.profiles(id) values('{actor}'),('{outsider}') on conflict do nothing;
 insert into public.pharmacies(id,source_pharmacy_id,display_name,address,location,data_source,data_source_version)
 values('{pharmacy}','qa-push-{pharmacy}','Synthetic push QA','Synthetic address',extensions.st_setsrid(extensions.st_makepoint(0,0),4326)::extensions.geography,'qa','1'),
 ('{other_pharmacy}','qa-push-{other_pharmacy}','Other QA','Synthetic address',extensions.st_setsrid(extensions.st_makepoint(0,0),4326)::extensions.geography,'qa','1');
 insert into public.staff_registration_requests(id,user_id,pharmacy_name,address,credential_kind,credential_last4,status)
 values('{request_id}','{actor}','Synthetic push QA','Synthetic address','pharmacist_license','0000','approved');
 insert into yakri_private.pharmacist_access(user_id,pharmacy_id,request_id) values('{actor}','{pharmacy}','{request_id}');
 commit; notify pgrst,'reload schema';""")
 sessions=[]
 for identity in (actor,outsider):
  status,body=api('/auth/v1/token?grant_type=password',{'email':f'qa-push-{identity}@yakri.invalid','password':password})
  if status!=200: raise RuntimeError(f'local login failed: {status}')
  sessions.append(body['access_token'])
 payload={'selected_pharmacy_id':pharmacy,'installation_id':installation,'provider':'fcm','push_token':'synthetic-FID-not-a-real-device','consent':True,'expected_owner_id':actor}
 # Give the local PostgREST listener time to observe the explicit schema reload.
 for _ in range(20):
  status,body=api('/rest/v1/rpc/register_staff_push_device',payload,bearer=sessions[0])
  if status!=404: break
  time.sleep(.2)
 assert status==200 and isinstance(body,str), f'authorized registration failed: {status}'
 payload_other={**payload,'expected_owner_id':outsider,'installation_id':str(uuid.uuid4())}
 status,_=api('/rest/v1/rpc/register_staff_push_device',payload_other,bearer=sessions[1]); assert status==403
 status,_=api('/rest/v1/rpc/unregister_staff_push_device',{'installation_id':installation,'expected_owner_id':actor},bearer=sessions[1]); assert status==403
 assert sql(f"select count(*) from yakri_private.staff_push_devices where owner_id='{actor}' and pharmacy_id='{pharmacy}' and token_cipher is not null")=='1'
 status,_=api('/auth/v1/logout?scope=global',{},bearer=sessions[0]); assert status in (200,204)
 assert sql(f"select count(*) from yakri_private.staff_push_devices where owner_id='{actor}'")=='0'
 status,_=api('/rest/v1/rpc/register_staff_push_device',payload,bearer=sessions[0]); assert status in (401,403)
 print('Local GoTrue/PostgREST: allowed staff registration; foreign user denied; logout cascades; revoked session denied.')
finally:
 for identity in created_users:
  request=urllib.request.Request(base+'/auth/v1/admin/users/'+identity,headers={'apikey':service,'Authorization':'Bearer '+service},method='DELETE')
  try:
   with urllib.request.urlopen(request,timeout=12): pass
  except Exception: pass
 if installed:
  sql(f"""begin;
  do $$ begin if exists(select 1 from yakri_private.staff_push_devices where owner_id not in ('{actor}','{outsider}')) then raise exception 'unexpected_device_fixture'; end if; end $$;
  delete from yakri_private.pharmacist_access where user_id in ('{actor}','{outsider}');
  delete from public.staff_registration_requests where id='{request_id}';
  delete from public.pharmacies where id in ('{pharmacy}','{other_pharmacy}') and source_pharmacy_id in ('qa-push-{pharmacy}','qa-push-{other_pharmacy}');
  delete from auth.users where id in ('{actor}','{outsider}') and email in ('qa-push-{actor}@yakri.invalid','qa-push-{outsider}@yakri.invalid');
  drop function public.register_staff_push_device(uuid,uuid,text,text,boolean,uuid);
  drop function public.unregister_staff_push_device(uuid,uuid);
  drop table yakri_private.staff_push_devices;
  delete from vault.secrets where id='{vault_id}' and name='yakri_staff_push_token_key';
  commit; notify pgrst,'reload schema';""")
 assert sql(f"select count(*) from auth.users where id in ('{actor}','{outsider}')") == '0', 'synthetic users remain'
 print('Local synthetic fixture and temporary push objects cleaned.')
