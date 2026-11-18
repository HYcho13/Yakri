"""Run actual local PostgREST -> private DB worker -> in-memory mock FCM.

Only synthetic local fixtures. Refuses preexisting objects or Vault values and
will not delete objects if it detects a different owner's data. No hosted URLs.
"""
from pathlib import Path
from urllib.parse import urlparse
import json
import os
import subprocess
import time
import uuid

ROOT = Path(__file__).resolve().parents[1]
CMD = ['docker','exec','-i','supabase_db_backend','psql','-U','postgres','-d','postgres','-qAt','-v','ON_ERROR_STOP=1']
CONFIG = Path('/private/tmp/yakri-outbox-local-worker-qa.json')
run = str(uuid.uuid4()); actor = str(uuid.uuid4()); session = str(uuid.uuid4()); ph = str(uuid.uuid4()); req = str(uuid.uuid4()); device = str(uuid.uuid4()); inquiry = str(uuid.uuid4());
code = 'qa-push-' + uuid.uuid4().hex[:12]

def sql(statement):
    result = subprocess.run(CMD,input=statement,text=True,capture_output=True,timeout=25)
    if result.returncode: raise RuntimeError('Local SQL failed; synthetic fixture or dependency issue')
    return result.stdout.strip()

def check(condition):
    if not condition: raise RuntimeError('Pre-existing local objects or secrets; not changing them')

check(not CONFIG.exists())
check(sql("select coalesce(to_regclass('yakri_private.staff_push_devices')::text,'absent')")=='absent')
check(sql("select coalesce(to_regclass('yakri_private.staff_push_outbox')::text,'absent')")=='absent')
check(sql("select count(*) from vault.secrets where name in ('yakri_staff_push_enabled','yakri_staff_push_token_key')")=='0')
result=subprocess.run(['supabase','status','--workdir','backend','-o','json'],cwd=ROOT,text=True,capture_output=True,check=True,timeout=25)
settings=json.loads(result.stdout); base=settings['API_URL'].rstrip('/');
check(urlparse(base).hostname in ('127.0.0.1','localhost') and urlparse(base).scheme=='http')
service=settings['SERVICE_ROLE_KEY']
CONFIG.touch(mode=0o600,exist_ok=False)
CONFIG.write_text(json.dumps({'url':base,'key':service})); CONFIG.chmod(0o600)
installed=False
try:
    migration_a=(ROOT/'backend/supabase/migrations/20261117112616_staff_push_device_registration.sql').read_text()
    migration_b=(ROOT/'backend/supabase/migrations/20261117113843_staff_push_outbox.sql').read_text()
    sql('begin;\n'+migration_a+'\n'+migration_b+'\ncommit;')
    installed=True
    sql(f"""begin;
      select vault.create_secret('SYNTHETIC-ONLY-KEY-01234567890123456789','yakri_staff_push_token_key','qa-{run}');
      select vault.create_secret('on','yakri_staff_push_enabled','qa-{run}');
      insert into auth.users(id,email,email_confirmed_at) values('{actor}','{actor}@yakri.invalid',now());
      insert into public.profiles(id) values('{actor}') on conflict do nothing;
      insert into auth.sessions(id,user_id) values('{session}','{actor}');
      insert into public.pharmacies(id,source_pharmacy_id,display_name,address,location,data_source,data_source_version,is_demo_participating)
       values('{ph}','outbox-{ph}','Synthetic QA pharmacy','synthetic',extensions.st_setsrid(extensions.st_makepoint(126.671,37.641),4326)::extensions.geography,'qa-outbox-local','1',true);
      insert into public.staff_registration_requests(id,user_id,pharmacy_name,address,credential_kind,credential_last4,status)
       values('{req}','{actor}','Synthetic QA pharmacy','synthetic','pharmacist_license','0000','approved');
      insert into yakri_private.pharmacist_access(user_id,pharmacy_id,request_id) values('{actor}','{ph}','{req}');
      insert into public.medicines(product_code,display_name,data_source,data_source_version) values('{code}','Synthetic QA medicine','qa-outbox-local','1');
      insert into yakri_private.staff_push_devices(id,owner_id,session_id,pharmacy_id,installation_id,provider,token_cipher,token_mac)
       values('{device}','{actor}','{session}','{ph}',gen_random_uuid(),'fcm',extensions.pgp_sym_encrypt('synthetic-local-fcm-token','SYNTHETIC-ONLY-KEY-01234567890123456789'),extensions.hmac('synthetic-local-fcm-token','SYNTHETIC-ONLY-KEY-01234567890123456789','sha256'));
      insert into public.demo_inquiries(id,patient_id,pharmacy_id,pharmacy_name,medicine_items,radius_meters)
       values('{inquiry}','{actor}','{ph}','Synthetic QA pharmacy',jsonb_build_array(jsonb_build_object('displayName','Synthetic QA medicine','productCode','{code}')),1000);
      notify pgrst,'reload schema';
      commit;""")
    # PostgREST schema cache refresh is asynchronous; bounded retry handles cache propagation.
    outcome=None
    for attempt in range(3):
        outcome=subprocess.run(['deno','run','--allow-net=127.0.0.1,localhost','--allow-read=/private/tmp',str(ROOT/'backend/notifications/db_worker_local_qa.ts'),str(CONFIG)],cwd=ROOT,text=True,capture_output=True,timeout=25)
        if outcome.returncode==0: break
        if attempt<2: time.sleep(1)
    if outcome is None or outcome.returncode!=0: raise RuntimeError('Local PostgREST worker QA failed; no provider data logged')
    assert sql(f"select count(*) from yakri_private.staff_push_outbox where inquiry_id='{inquiry}' and status='done'")=='1'
    assert sql(f"select count(*) from yakri_private.staff_push_deliveries d join yakri_private.staff_push_outbox o on o.id=d.job_id where o.inquiry_id='{inquiry}' and d.status='sent'")=='1'
    print(outcome.stdout.strip())
    print('local database recorded one completed synthetic delivery')
finally:
    CONFIG.unlink(missing_ok=True)
    if installed:
        # Never remove unrelated data should another local operator touch these temporary objects.
        check(sql(f"select count(*) from yakri_private.staff_push_devices where owner_id<>'{actor}'")=='0')
        check(sql(f"select count(*) from yakri_private.staff_push_outbox where pharmacy_id<>'{ph}'")=='0')
        check(sql(f"select count(*) from vault.secrets where name in ('yakri_staff_push_enabled','yakri_staff_push_token_key') and description is distinct from 'qa-{run}'")=='0')
        sql(f"""begin;
          delete from public.demo_inquiries where id='{inquiry}' and patient_id='{actor}';
          delete from yakri_private.staff_push_devices where id='{device}' and owner_id='{actor}';
          delete from yakri_private.pharmacist_access where user_id='{actor}' and pharmacy_id='{ph}';
          delete from public.staff_registration_requests where id='{req}' and user_id='{actor}';
          delete from public.pharmacies where id='{ph}' and data_source='qa-outbox-local';
          delete from public.medicines where product_code='{code}' and data_source='qa-outbox-local';
          delete from auth.users where id='{actor}';
          delete from vault.secrets where description='qa-{run}' and name in ('yakri_staff_push_enabled','yakri_staff_push_token_key');
          drop trigger staff_push_enqueue on public.demo_inquiries;
          drop function public.staff_push_worker_enabled();
          drop function public.staff_push_worker_begin_tick();
          drop function public.staff_push_worker_cleanup();
          drop function public.staff_push_worker_claim_jobs(integer);
          drop function public.staff_push_worker_renew_job(uuid,uuid);
          drop function public.staff_push_worker_load_job(uuid,uuid);
          drop function public.staff_push_worker_pending(uuid,uuid);
          drop function public.staff_push_worker_targets(uuid,uuid);
          drop function public.staff_push_worker_eligible(uuid,uuid,uuid,uuid);
          drop function public.staff_push_worker_claim_delivery(uuid,uuid,uuid);
          drop function public.staff_push_worker_finish_delivery(uuid,uuid,uuid,text);
          drop function public.staff_push_worker_finish_job(uuid,uuid,boolean);
          drop function public.register_staff_push_device(uuid,uuid,text,text,boolean,uuid);
          drop function public.unregister_staff_push_device(uuid,uuid);
          drop function yakri_private.staff_push_enqueue();
          drop function yakri_private.staff_push_has_lease(uuid,uuid);
          drop function yakri_private.staff_push_job_pending(uuid);
          drop function yakri_private.staff_push_target_allowed(uuid,uuid);
          drop function yakri_private.staff_push_is_enabled();
          drop function yakri_private.staff_push_config_valid(bigint,text,bigint,text);
          drop table yakri_private.staff_push_deliveries;
          drop table yakri_private.staff_push_outbox;
          drop table yakri_private.staff_push_devices;
          drop table yakri_private.staff_push_health;
          notify pgrst,'reload schema';
          commit;""")
        print('local synthetic fixture, Vault secrets and worker objects cleaned')
