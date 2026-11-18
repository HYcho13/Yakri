"""Disposable QA fixture: local Supabase only. Never print or commit generated credentials.

Before use, store `supabase status --workdir backend -o json` at
/private/tmp/yakri-two-sim-supabase-status.json with mode 600.
Run `python3 scripts/qa_two_simulators_local.py setup`, then `cleanup`.
"""
from pathlib import Path
import json,secrets,subprocess,sys,urllib.request,uuid
from urllib.parse import urlparse
status=json.loads(Path('/private/tmp/yakri-two-sim-supabase-status.json').read_text())
base=status['API_URL'].rstrip('/')
assert urlparse(base).hostname in ('localhost','127.0.0.1')
statepath=Path('/private/tmp/yakri-two-sim-fixture.json')
def call(path,data=None,token=None,method='POST'):
 key=status['ANON_KEY'] if token else status['SERVICE_ROLE_KEY']
 req=urllib.request.Request(base+path,data=None if data is None else json.dumps(data).encode(),headers={'apikey':key,'Authorization':'Bearer '+(token or key),'Content-Type':'application/json'},method=method)
 with urllib.request.urlopen(req,timeout=15) as resp:
  raw=resp.read()
  return json.loads(raw) if raw else None
def sql(text):
 run=subprocess.run(['docker','exec','-i','supabase_db_backend','psql','-U','postgres','-d','postgres','-v','ON_ERROR_STOP=1','-q'],input=text,text=True,capture_output=True)
 if run.returncode: raise RuntimeError('Local SQL failed: '+run.stderr[:1000])
def save(state):
 statepath.write_text(json.dumps(state));statepath.chmod(0o600)
if sys.argv[1]=='cleanup':
 if not statepath.exists():print('No QA fixture');sys.exit(0)
 state=json.loads(statepath.read_text());ph=str(uuid.UUID(state['pharmacy']));req=str(uuid.UUID(state['request']));ids=[str(uuid.UUID(x['id'])) for x in state['accounts'].values()];codes=[state['medicine_code']]
 assert all(x.startswith('qa-sim-') for x in codes)
 idlist=','.join("'"+x+"'" for x in ids) or "'00000000-0000-0000-0000-000000000000'"
 sql("begin; delete from public.demo_inquiries where patient_id in ("+idlist+"); delete from yakri_private.pharmacist_access where request_id='"+req+"'; delete from public.staff_registration_requests where id='"+req+"'; delete from public.pharmacies where id='"+ph+"' and data_source='qa_two_sim'; delete from public.medicines where product_code='"+codes[0]+"' and data_source='qa_two_sim'; commit;")
 for a in state['accounts'].values():call('/auth/v1/admin/users/'+a['id'],method='DELETE')
 statepath.unlink()
 for name in ('/private/tmp/yakri-two-sim-patient-defines.json','/private/tmp/yakri-two-sim-staff-defines.json','/private/tmp/yakri-two-sim-send-defines.json','/private/tmp/yakri-two-sim-reply-defines.json','/private/tmp/yakri-two-sim-verify-defines.json'):
  Path(name).unlink(missing_ok=True)
 print('Unique local QA fixture removed');sys.exit(0)
assert sys.argv[1]=='setup' and not statepath.exists()
state={'pharmacy':str(uuid.uuid4()),'request':str(uuid.uuid4()),'medicine_code':'qa-sim-'+uuid.uuid4().hex[:12],'accounts':{}}
save(state)
try:
 for role in ('patient','staff'):
  email='yakri-'+role+'-'+uuid.uuid4().hex[:10]+'@example.invalid';password=secrets.token_urlsafe(20)
  result=call('/auth/v1/admin/users',{'email':email,'password':password,'email_confirm':True})
  state['accounts'][role]={'id':result['id'],'email':email,'password':password};save(state)
  session=call('/auth/v1/token?grant_type=password',{'email':email,'password':password})
  assert session['user']['id']==result['id']
 patient=state['accounts']['patient']['id'];staff=state['accounts']['staff']['id'];ph=state['pharmacy'];req=state['request'];code=state['medicine_code']
 sql(f"""begin;
 insert into public.profiles(id) values('{patient}'),('{staff}') on conflict do nothing;
 insert into public.user_agreements(user_id,document_type,document_version) values
 ('{patient}','service_terms','2026-09-17'),('{patient}','privacy_policy','2026-09-25'),
 ('{staff}','service_terms','2026-09-17'),('{staff}','privacy_policy','2026-09-25')
 on conflict(user_id,document_type,document_version) do update set withdrawn_at=null;
 insert into public.pharmacies(id,source_pharmacy_id,display_name,address,location,data_source,data_source_version,is_demo_participating)
 values('{ph}','qa-sim-{ph}','YakRi QA 가상 약국','합성 주소 - 실제 약국 아님',extensions.st_setsrid(extensions.st_makepoint(126.978,37.5665),4326)::extensions.geography,'qa_two_sim','1',true);
 insert into public.medicines(product_code,display_name,data_source,data_source_version) values('{code}','QA 합성 시험약 정','qa_two_sim','1');
 insert into public.staff_registration_requests(id,user_id,pharmacy_name,address,credential_kind,credential_last4,status)
 values('{req}','{staff}','YakRi QA 가상 약국','합성 주소 - 실제 약국 아님','pharmacist_license','0000','approved');
 insert into yakri_private.pharmacist_access(user_id,pharmacy_id,request_id) values('{staff}','{ph}','{req}');
 commit;""")
 for role in ('patient','staff'):
  data={'SUPABASE_URL':base,'SUPABASE_PUBLISHABLE_KEY':status['ANON_KEY'],'YAKRI_DEMO_MODE':'true','QA_EMAIL':state['accounts'][role]['email'],'QA_PASSWORD':state['accounts'][role]['password'],'QA_PHARMACY_ID':ph,'QA_MEDICINE_CODE':code,'QA_ROLE':role}
  path=Path('/private/tmp/yakri-two-sim-'+role+'-defines.json');path.write_text(json.dumps(data));path.chmod(0o600)
 for phase,role in (('send','patient'),('reply','staff'),('verify','patient')):
  data=json.loads(Path('/private/tmp/yakri-two-sim-'+role+'-defines.json').read_text());data['QA_PHASE']=phase
  path=Path('/private/tmp/yakri-two-sim-'+phase+'-defines.json');path.write_text(json.dumps(data));path.chmod(0o600)
 print('Two isolated local accounts, synthetic pharmacy and one medicine created; credentials withheld')
except Exception:
 subprocess.run([sys.executable,__file__,'cleanup']);raise
