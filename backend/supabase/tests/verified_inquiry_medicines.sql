begin;
do $$
declare
  patient uuid; pharmacy uuid; medicine public.medicines; parent uuid;
  payload jsonb; rejection_count integer := 0;
begin
  select id into patient from public.profiles where deleted_at is null limit 1;
  select id into pharmacy from public.pharmacies where discontinued_at is null limit 1;
  select * into medicine from public.medicines where discontinued_at is null limit 1;
  if patient is null or pharmacy is null or medicine.id is null then raise exception 'test_fixture_missing'; end if;
  for payload in select value from jsonb_array_elements(jsonb_build_array(
    jsonb_build_array(jsonb_build_object('displayName','타이레눌')),
    jsonb_build_array(jsonb_build_object('displayName',medicine.display_name,'productCode','NO-SUCH-CODE')),
    jsonb_build_array(jsonb_build_object('displayName','타이레눌','productCode',medicine.product_code))
  )) loop
    begin
      insert into public.demo_inquiries(patient_id,pharmacy_id,pharmacy_name,medicine_items,radius_meters)
      values(patient,pharmacy,'Identity test',payload,1000);
      raise exception 'invalid_payload_was_accepted';
    exception when sqlstate '22023' then
      if sqlerrm <> 'unverified_medicine' then raise; end if;
      rejection_count := rejection_count + 1;
    end;
  end loop;
  payload := jsonb_build_array(jsonb_build_object('displayName',medicine.display_name,'productCode',medicine.product_code));
  insert into public.demo_inquiries(patient_id,pharmacy_id,pharmacy_name,medicine_items,radius_meters) values(patient,pharmacy,'Identity test',payload,1000);
  update public.medicines set discontinued_at = now() where id=medicine.id;
  begin
    insert into public.demo_inquiries(patient_id,pharmacy_id,pharmacy_name,medicine_items,radius_meters) values(patient,pharmacy,'Identity test',payload,1000);
    raise exception 'inactive_payload_was_accepted';
  exception when sqlstate '22023' then rejection_count := rejection_count+1;
  end;
  update public.medicines set discontinued_at = null where id=medicine.id;
  insert into public.inquiries(user_id,radius_meters) values(patient,1000) returning id into parent;
  begin
    insert into public.inquiry_items(inquiry_id,item_position,display_name) values(parent,0,'타이레눌');
    raise exception 'live_unknown_was_accepted';
  exception when sqlstate '22023' then rejection_count := rejection_count+1;
  end;
  insert into public.inquiry_items(inquiry_id,item_position,display_name,product_code) values(parent,0,medicine.display_name,medicine.product_code);
  if rejection_count <> 5 then raise exception 'missing_rejections'; end if;
end;
$$;
rollback;
select '5 invalid/inactive cases rejected; valid demo and live insert accepted; all changes rolled back' as verification;
