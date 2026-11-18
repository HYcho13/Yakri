"""Synthetic local-only two-connection outbox lease test; fully cleans fixtures."""
from pathlib import Path
import json
import re
import subprocess
import time
import uuid

ROOT = Path(__file__).resolve().parents[1]
CMD = ['docker','exec','-i','supabase_db_backend','psql','-U','postgres','-d','postgres','-qAt','-v','ON_ERROR_STOP=1']
run, actor, session, ph, req, device, inquiry = [str(uuid.uuid4()) for _ in range(7)]
code = 'qa-push-' + uuid.uuid4().hex[:12]
PATTERN = re.compile(r'^[a-f0-9]{8}-[a-f0-9-]{27}$', re.M)
def sql(text):
    r=subprocess.run(CMD,input=text,text=True,capture_output=True,timeout=20)
    if r.returncode: raise RuntimeError('local SQL failed')
    return r.stdout.strip()
def ensure(condition):
    if not condition: raise RuntimeError('preexisting or unexpected local objects; refusing mutation')
def concurrent(first_query, second_query):
    first=subprocess.Popen(CMD,stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True)
    first.stdin.write('begin; set local role service_role; '+first_query+' select pg_sleep(2); commit;'); first.stdin.close()
    time.sleep(.4)
    start=time.monotonic()
    second=subprocess.run(CMD,input='begin; set local role service_role; '+second_query+' commit;',text=True,capture_output=True,timeout=20)
    elapsed=time.monotonic()-start
    out=first.stdout.read(); first.stderr.read(); first.wait(timeout=20)
    if first.returncode or second.returncode: raise RuntimeError('concurrent SQL failed')
    ids=PATTERN.findall(out)
    if len(ids)!=1: raise RuntimeError('first lease not returned')
    return ids[0],second.stdout.strip(),elapsed

ensure(sql("select coalesce(to_regclass('yakri_private.staff_push_devices')::text,'absent')")=='absent')
ensure(sql("select coalesce(to_regclass('yakri_private.staff_push_outbox')::text,'absent')")=='absent')
ensure(sql("select count(*) from vault.secrets where name in ('yakri_staff_push_enabled','yakri_staff_push_token_key')")=='0')
installed=False
try:
    a=(ROOT/'backend/supabase/migrations/20261117112616_staff_push_device_registration.sql').read_text()
    b=(ROOT/'backend/supabase/migrations/20261117113843_staff_push_outbox.sql').read_text()
    sql('begin;\n'+a+'\n'+b+'\ncommit;'); installed=True
    sql(f"""begin;
      select vault.create_secret('SYNTHETIC-ONLY-KEY-01234567890123456789','yakri_staff_push_token_key','qa-{run}');
      select vault.create_secret('on','yakri_staff_push_enabled','qa-{run}');
      insert into auth.users(id,email,email_confirmed_at) values('{actor}','{actor}@yakri.invalid',now());
      insert into public.profiles(id) values('{actor}') on conflict do nothing;
      insert into auth.sessions(id,user_id) values('{session}','{actor}');
      insert into public.pharmacies(id,source_pharmacy_id,display_name,address,location,data_source,data_source_version,is_demo_participating)
       values('{ph}','outbox-{ph}','Synthetic QA pharmacy','synthetic',extensions.st_setsrid(extensions.st_makepoint(126.671,37.641),4326)::extensions.geography,'qa-outbox-concurrency','1',true);
      insert into public.staff_registration_requests(id,user_id,pharmacy_name,address,credential_kind,credential_last4,status)
       values('{req}','{actor}','Synthetic QA pharmacy','synthetic','pharmacist_license','0000','approved');
      insert into yakri_private.pharmacist_access(user_id,pharmacy_id,request_id) values('{actor}','{ph}','{req}');
      insert into public.medicines(product_code,display_name,data_source,data_source_version) values('{code}','Synthetic QA medicine','qa-outbox-concurrency','1');
      insert into yakri_private.staff_push_devices(id,owner_id,session_id,pharmacy_id,installation_id,provider,token_cipher,token_mac)
       values('{device}','{actor}','{session}','{ph}',gen_random_uuid(),'fcm',extensions.pgp_sym_encrypt('synthetic-local-fcm-token','SYNTHETIC-ONLY-KEY-01234567890123456789'),extensions.hmac('synthetic-local-fcm-token','SYNTHETIC-ONLY-KEY-01234567890123456789','sha256'));
      insert into public.demo_inquiries(id,patient_id,pharmacy_id,pharmacy_name,medicine_items,radius_meters)
       values('{inquiry}','{actor}','{ph}','Synthetic QA pharmacy',jsonb_build_array(jsonb_build_object('displayName','Synthetic QA medicine','productCode','{code}')),1000);
      commit;""")
    job=sql(f"select id from yakri_private.staff_push_outbox where inquiry_id='{inquiry}'")
    lease, second, job_time=concurrent('select job_lease from public.staff_push_worker_claim_jobs(1);','select job_lease from public.staff_push_worker_claim_jobs(1);')
    assert second=='' and job_time<1.5, 'skip locked did not skip uncommitted job lease'
    delivery, second, device_time=concurrent(f"select public.staff_push_worker_claim_delivery('{job}','{lease}','{device}');",f"select public.staff_push_worker_claim_delivery('{job}','{lease}','{device}');")
    assert second=='' and device_time>1.0, 'device lease was not serialized'
    sql(f"begin; set local role service_role; select public.staff_push_worker_finish_delivery('{job}','{lease}','{delivery}','sent'); select public.staff_push_worker_finish_job('{job}','{lease}',false); commit;")
    assert sql(f"select count(*) from yakri_private.staff_push_deliveries where job_id='{job}' and status='sent'")=='1'
    print(json.dumps({'scope':'local synthetic DB, not actual FCM','job_claim_skip_locked':True,'second_job_wait_seconds':round(job_time,2),'device_claim_serialized':True,'second_device_wait_seconds':round(device_time,2),'delivered_records':1}))
finally:
    if installed:
        ensure(sql(f"select count(*) from yakri_private.staff_push_devices where owner_id<>'{actor}'")=='0')
        ensure(sql(f"select count(*) from yakri_private.staff_push_outbox where pharmacy_id<>'{ph}'")=='0')
        ensure(sql(f"select count(*) from vault.secrets where name in ('yakri_staff_push_enabled','yakri_staff_push_token_key') and description is distinct from 'qa-{run}'")=='0')
        sql(f"""begin;
          delete from public.demo_inquiries where id='{inquiry}' and patient_id='{actor}';
          delete from yakri_private.staff_push_devices where id='{device}' and owner_id='{actor}';
          delete from yakri_private.pharmacist_access where user_id='{actor}' and pharmacy_id='{ph}';
          delete from public.staff_registration_requests where id='{req}' and user_id='{actor}';
          delete from public.pharmacies where id='{ph}' and data_source='qa-outbox-concurrency';
          delete from public.medicines where product_code='{code}' and data_source='qa-outbox-concurrency';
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
          commit;""")
        print('local fixture and temporary notification objects cleaned')
