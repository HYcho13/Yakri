begin;
do $$
declare actor uuid:=gen_random_uuid();ph uuid:=gen_random_uuid();q uuid:=gen_random_uuid();failed boolean; items jsonb;
begin
 insert into auth.users(id,email,email_confirmed_at) values(actor,'four-status-'||actor||'@yakri.invalid',now());
 insert into public.profiles(id) values(actor) on conflict do nothing;
 insert into public.demo_pharmacy_operators(user_id) values(actor);
 insert into public.pharmacies(id,source_pharmacy_id,display_name,address,location,data_source,data_source_version)
 values(ph,'four-status-'||ph,'Synthetic status pharmacy','Synthetic address',extensions.st_setsrid(extensions.st_makepoint(0,0),4326)::extensions.geography,'qa','1');
 insert into public.medicines(product_code,display_name,data_source,data_source_version) select 'qa4-'||substr(actor::text,1,8)||'-'||n, 'Synthetic status medicine '||n, 'qa', '1' from generate_series(1,4) n;
 select jsonb_agg(jsonb_build_object('displayName',m.display_name,'productCode',m.product_code)) into items from public.medicines m where product_code like 'qa4-'||substr(actor::text,1,8)||'-%';
 if coalesce(jsonb_array_length(items),0)<>4 then raise exception 'fixture_needs_four_catalog_items';end if;
 insert into public.demo_inquiries(id,patient_id,pharmacy_id,pharmacy_name,medicine_items,radius_meters)
 values(q,actor,ph,'Synthetic status pharmacy',items,1000);
 perform set_config('request.jwt.claim.sub',actor::text,true);
 failed:=false;begin perform public.respond_demo_inquiry(q,'[{"item_position":0,"status":"available"}]');exception when invalid_parameter_value then failed:=true;end;
 if not failed then raise exception 'partial_response_bypass';end if;
 perform public.respond_demo_inquiry(q,'[{"item_position":0,"status":"available"},{"item_position":1,"status":"consultation_possible"},{"item_position":2,"status":"unavailable"},{"item_position":3,"status":"checking"}]');
 if not exists(select 1 from public.demo_inquiries where id=q and status='responded' and response_items->1->>'status'='consultation_possible' and response_expires_at>now()) then raise exception 'four_status_roundtrip_missing';end if;
 update public.demo_pharmacy_operators set revoked_at=now() where user_id=actor;
 failed:=false;begin perform public.respond_demo_inquiry(q,'[]');exception when insufficient_privilege then failed:=true;end;
 if not failed then raise exception 'revoked_operator_bypass';end if;
end $$;
rollback;
select 'four statuses/all items required/expiry/revocation passed; fixture rolled back' as verification;
