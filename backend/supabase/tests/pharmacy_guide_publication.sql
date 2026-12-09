-- Run in a transaction against a local or QA schema, then roll back.
begin;
do $$
declare
  staff_id uuid := gen_random_uuid();
  patient_id uuid := gen_random_uuid();
  session_id uuid := gen_random_uuid();
  request_id uuid := gen_random_uuid();
  pharmacy_id uuid := gen_random_uuid();
  demo_id uuid := gen_random_uuid();
  batch_id uuid := gen_random_uuid();
  guide jsonb;
  hours text := '월~금 09:00–18:00';
  pharmacy_name text := '합성 길잡이 약국 ' || left(pharmacy_id::text, 8);
  medicine_code text := '955551327';
begin
  insert into auth.users(id, email, email_confirmed_at) values
    (staff_id, staff_id || '@yakri.invalid', now()),
    (patient_id, patient_id || '@yakri.invalid', now());
  insert into public.profiles(id) values (staff_id), (patient_id) on conflict do nothing;
  insert into auth.sessions(id, user_id) values (session_id, staff_id);
  insert into public.pharmacies(id, source_pharmacy_id, display_name, address, location, data_source, data_source_version)
  values
    (pharmacy_id, pharmacy_id::text, pharmacy_name, '합성 주소',
     extensions.st_setsrid(extensions.st_makepoint(0, 0), 4326)::extensions.geography, 'qa', '1'),
    (demo_id, demo_id::text, pharmacy_name, '가상 약국 주소',
     extensions.st_setsrid(extensions.st_makepoint(0, 0), 4326)::extensions.geography, 'yakri_project_test', '1');
  insert into public.staff_registration_requests
    (id, user_id, pharmacy_name, address, credential_kind, credential_last4, status)
  values (request_id, staff_id, pharmacy_name, '합성 주소', 'pharmacist_license', '0000', 'approved');
  insert into yakri_private.pharmacist_access(user_id, pharmacy_id, request_id)
  values (staff_id, pharmacy_id, request_id);
  insert into yakri_private.pharmacy_setup_drafts
    (pharmacy_id, address, phone, hours, inventory_source, version, updated_at, updated_by)
  values (pharmacy_id, '합성 주소', '', hours, 'csv', 1, now(), staff_id);
  insert into yakri_private.inventory_batches(id, pharmacy_id, source_type, items, fingerprint)
  values (batch_id, pharmacy_id, 'csv', '[]', batch_id::text);
  insert into yakri_private.pharmacy_inventory
    (pharmacy_id, product_code, display_name, quantity, unit, as_of, source_type, import_id)
  values (pharmacy_id, medicine_code, '합성 품목', 3, '정', now(), 'csv', batch_id);

  perform set_config('request.jwt.claim.sub', staff_id::text, true);
  perform set_config('request.jwt.claims', jsonb_build_object('sub', staff_id, 'session_id', session_id)::text, true);
  if public.pharmacy_guide_lookup(pharmacy_name, medicine_code) <> '[]'::jsonb then
    raise exception 'unpublished data was visible';
  end if;
  perform public.pharmacy_guide_publication(pharmacy_id, 0, true, true, 1);
  begin
    perform public.pharmacy_guide_publication(pharmacy_id, 0, true, true, 1);
    raise exception 'stale publication writer was accepted';
  exception when sqlstate 'PT409' then null;
  end;

  perform set_config('request.jwt.claim.sub', patient_id::text, true);
  perform set_config('request.jwt.claims', jsonb_build_object('sub', patient_id)::text, true);
  guide := public.pharmacy_guide_lookup(pharmacy_name, medicine_code);
  if jsonb_array_length(guide) <> 1 or guide->0->>'hours' is distinct from hours
      or guide->0->>'stock_status' is distinct from 'recorded_available'
      or guide->0->>'stock_as_of' is null or (guide->0) ? 'quantity' then
    raise exception 'published data did not match the hours and bounded stock result';
  end if;
  begin
    perform public.pharmacy_guide_publication(pharmacy_id, 1, false, false);
    raise exception 'patient could change publication settings';
  exception when insufficient_privilege then null;
  end;

  update yakri_private.pharmacy_inventory i set quantity = 0 where i.import_id = batch_id;
  if public.pharmacy_guide_lookup(pharmacy_name, medicine_code)->0->>'stock_status'
      is distinct from 'recorded_zero' then
    raise exception 'zero stock record was incorrect';
  end if;
  update yakri_private.pharmacy_inventory i
  set as_of = now() - interval '7 hours' where i.import_id = batch_id;
  if public.pharmacy_guide_lookup(pharmacy_name, medicine_code)->0->>'stock_status'
      is distinct from 'unknown' then
    raise exception 'stale stock was visible';
  end if;
  if has_function_privilege('anon', 'public.pharmacy_guide_lookup(text,text)', 'execute')
      or has_table_privilege('authenticated', 'yakri_private.pharmacy_guide_publications', 'select') then
    raise exception 'guide grants are too broad';
  end if;

  perform set_config('request.jwt.claim.sub', staff_id::text, true);
  perform set_config('request.jwt.claims', jsonb_build_object('sub', staff_id, 'session_id', session_id)::text, true);
  perform public.pharmacy_guide_publication(pharmacy_id, 1, false, false);
  if public.pharmacy_guide_lookup(pharmacy_name, medicine_code) <> '[]'::jsonb then
    raise exception 'withdrawn data was visible';
  end if;
end;
$$;
rollback;
