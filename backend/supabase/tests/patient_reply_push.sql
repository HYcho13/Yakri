begin;
do $$
declare
  patient uuid := gen_random_uuid();
  outsider uuid := gen_random_uuid();
  session_id uuid := gen_random_uuid();
  other_session uuid := gen_random_uuid();
  pharmacy uuid := gen_random_uuid();
  inquiry uuid;
  batch uuid := gen_random_uuid();
  product text := 'reply-' || left(pharmacy::text, 8);
  fid text := 'abcdefghijklmnopqrstuv';
  activity_token text := repeat('a', 64);
  job jsonb;
  advisory jsonb;
begin
  insert into auth.users(id,email,email_confirmed_at) values
    (patient, patient || '@yakri.invalid', now()),
    (outsider, outsider || '@yakri.invalid', now());
  insert into public.profiles(id) values (patient), (outsider) on conflict do nothing;
  insert into auth.sessions(id,user_id) values (session_id,patient),(other_session,outsider);
  insert into public.pharmacies(id,source_pharmacy_id,display_name,address,location,data_source,data_source_version)
  values(pharmacy,pharmacy::text,'합성 안내 약국','합성 주소',
    extensions.st_setsrid(extensions.st_makepoint(0,0),4326)::extensions.geography,'qa','1');
  insert into public.medicines(product_code,display_name,data_source,data_source_version)
  values(product,'합성 품목','qa','1');
  insert into public.demo_inquiries(patient_id,pharmacy_id,pharmacy_name,medicine_items,radius_meters)
  values(patient,pharmacy,'합성 안내 약국',jsonb_build_array(jsonb_build_object('productCode',product,'displayName','합성 품목')),1000)
  returning id into inquiry;

  perform set_config('request.jwt.claim.sub',patient::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',patient,'session_id',session_id)::text,true);
  if public.inquiry_public_stock_advisory(inquiry) is not null then raise exception 'unpublished advice'; end if;
  delete from vault.secrets where name in ('yakri_patient_reply_push_enabled','yakri_patient_reply_push_key');
  begin
    perform public.set_patient_reply_subscription(inquiry,fid,activity_token);
    raise exception 'default off registration accepted';
  exception when sqlstate 'PT503' then null;
  end;
  perform vault.create_secret('on','yakri_patient_reply_push_enabled');
  perform vault.create_secret(repeat('q',40),'yakri_patient_reply_push_key');
  perform public.set_patient_reply_subscription(inquiry,fid,activity_token);
  if not public.patient_reply_subscription_status(inquiry) then raise exception 'missing subscription'; end if;
  if exists (select 1 from yakri_private.patient_reply_subscriptions where inquiry_id=inquiry and fid_cipher = convert_to(fid,'UTF8')) then
    raise exception 'plaintext token';
  end if;
  insert into yakri_private.pharmacy_guide_publications(pharmacy_id,hours,hours_confirmed_at,stock_enabled,published_by)
  values(pharmacy,'09:00–18:00',now(),true,outsider);
  insert into yakri_private.inventory_batches(id,pharmacy_id,source_type,items,fingerprint)
  values(batch,pharmacy,'csv','[]',batch::text);
  insert into yakri_private.pharmacy_inventory(pharmacy_id,product_code,display_name,quantity,unit,as_of,source_type,import_id)
  values(pharmacy,product,'합성 품목',4,'정',now(),'csv',batch);
  advisory:=public.inquiry_public_stock_advisory(inquiry);
  if advisory->>'hours' is distinct from '09:00–18:00'
    or advisory->'items'->0->>'stock_status' is distinct from 'recorded_available'
    or (advisory->'items'->0) ? 'quantity' then raise exception 'bad stock advisory'; end if;
  update yakri_private.pharmacy_inventory set as_of=now()-interval '7 hours'
  where import_id=batch;
  if public.inquiry_public_stock_advisory(inquiry)->'items'->0->>'stock_status'
      is distinct from 'unknown' then raise exception 'stale stock shown'; end if;

  perform set_config('request.jwt.claim.sub',outsider::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',outsider,'session_id',other_session)::text,true);
  if public.inquiry_public_stock_advisory(inquiry) is not null or public.patient_reply_subscription_status(inquiry) then
    raise exception 'non-owner read';
  end if;
  begin
    perform public.set_patient_reply_subscription(inquiry,fid,activity_token);
    raise exception 'non-owner registration accepted';
  exception when insufficient_privilege then null;
  end;
  if has_function_privilege('authenticated','public.patient_reply_worker_claim()','execute') then
    raise exception 'claim available to authenticated clients';
  end if;
  if public.patient_reply_worker_claim() <> '[]'::jsonb then raise exception 'premature claim'; end if;

  update public.demo_inquiries set status='responded',responded_at=now(),response_expires_at=now()+interval '10 minutes',
    response_origin='demo_auto',response_items=jsonb_build_array(jsonb_build_object('displayName','합성 품목','status','checking'))
    where id=inquiry;
  job:=public.patient_reply_worker_claim()->0;
  if job->>'fid' is distinct from fid or job->>'activity_token' is distinct from activity_token
      or job->>'phase' is distinct from 'answered_demo' then raise exception 'wrong notification payload'; end if;
  if public.patient_reply_worker_claim() <> '[]'::jsonb then raise exception 'duplicate lease'; end if;
  if not public.patient_reply_worker_eligible((job->>'id')::uuid,(job->>'lease')::uuid) then raise exception 'valid claim rejected'; end if;
  perform public.patient_reply_worker_finish((job->>'id')::uuid,gen_random_uuid(),false);
  if not public.patient_reply_worker_eligible((job->>'id')::uuid,(job->>'lease')::uuid) then raise exception 'foreign lease altered claim'; end if;
  delete from auth.sessions where id=session_id;
  if public.patient_reply_worker_eligible((job->>'id')::uuid,(job->>'lease')::uuid) then raise exception 'logged out device eligible'; end if;
end;
$$;
rollback;
select 'patient opt-in, ownership, stale advisory, provenance, lease and logout passed' as verification;
