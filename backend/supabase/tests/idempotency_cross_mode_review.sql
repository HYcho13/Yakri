-- Synthetic fixtures only; caller supplies transaction/rollback.
do $$
declare
  u uuid:=gen_random_uuid(); sess uuid:=gen_random_uuid(); ph uuid:=gen_random_uuid(); demo_ph uuid:=gen_random_uuid();
  claim_id uuid:=gen_random_uuid(); project_key uuid:=gen_random_uuid(); demo_key uuid:=gen_random_uuid(); token uuid:=gen_random_uuid();
  saved_key jsonb;
  code text:='qa-cross-'||substr(gen_random_uuid()::text,1,12); items jsonb; project_inquiry public.demo_inquiries; demo_inquiry public.demo_inquiries; denied boolean;
begin
 if not (select relrowsecurity from pg_class where oid='yakri_private.demo_inquiry_request_keys'::regclass) then raise exception 'request_keys_rls_disabled'; end if;
 if has_table_privilege('authenticated','yakri_private.demo_inquiry_request_keys','SELECT') or has_table_privilege('anon','yakri_private.demo_inquiry_request_keys','SELECT') then raise exception 'private_table_select_allowed'; end if;
 if has_function_privilege('anon','public.create_demo_inquiry_v2(jsonb,uuid,double precision,double precision,integer,uuid,uuid,uuid)','EXECUTE') or has_function_privilege('anon','public.create_project_inquiry_v2(jsonb,uuid,uuid,uuid,uuid)','EXECUTE') then raise exception 'anon_rpc_allowed'; end if;
 if not has_function_privilege('authenticated','public.create_demo_inquiry_v2(jsonb,uuid,double precision,double precision,integer,uuid,uuid,uuid)','EXECUTE') or not has_function_privilege('authenticated','public.create_project_inquiry_v2(jsonb,uuid,uuid,uuid,uuid)','EXECUTE') then raise exception 'authenticated_rpc_denied'; end if;
 insert into auth.users(id,email,email_confirmed_at) values(u,u||'@yakri.invalid',now());
 insert into public.profiles(id) values(u) on conflict do nothing;
 insert into auth.sessions(id,user_id) values(sess,u);
 insert into public.user_agreements(user_id,document_type,document_version) values
 (u,'service_terms','2026-09-17'),(u,'privacy_policy','2026-09-25')
 on conflict(user_id,document_type,document_version) do update set withdrawn_at=null;
 insert into public.pharmacies(id,source_pharmacy_id,display_name,address,location,data_source,data_source_version,is_demo_participating) values
 (ph,'qa-project-'||ph,'Synthetic project pharmacy','synthetic address',extensions.st_setsrid(extensions.st_makepoint(0,0),4326)::extensions.geography,'yakri_project_test','1',false),
 (demo_ph,'qa-demo-'||demo_ph,'Synthetic demo pharmacy','synthetic address',extensions.st_setsrid(extensions.st_makepoint(126.671,37.641),4326)::extensions.geography,'qa-cross','1',true);
 insert into public.pharmacy_claim_requests(id,user_id,pharmacy_name,address) values(claim_id,u,'Synthetic project pharmacy','synthetic address');
 insert into yakri_private.project_pharmacy_links(claim_id,pharmacy_id,connected_by,review_status) values(claim_id,ph,u,'approved');
 insert into yakri_private.project_pharmacy_members(pharmacy_id,user_id,can_send) values(ph,u,true);
 insert into public.medicines(product_code,display_name,data_source,data_source_version) values(code,'Synthetic cross-mode medicine','qa-cross','1');
 items:=jsonb_build_array(jsonb_build_object('displayName','Synthetic cross-mode medicine','productCode',code));
 perform set_config('request.jwt.claims',json_build_object('sub',u,'role','authenticated','session_id',sess)::text,true);
 project_inquiry:=public.create_project_inquiry_v2(items,ph,project_key,token,u);
 select to_jsonb(k) into saved_key from yakri_private.demo_inquiry_request_keys k where k.owner_id=u and k.request_id=project_key;
 if saved_key is null or position(token::text in saved_key::text)>0 or position('Synthetic cross-mode medicine' in saved_key::text)>0 then raise exception 'request_secret_or_payload_retained'; end if;
 denied:=false;
 begin perform public.create_demo_inquiry_v2(items,ph,37.641,126.671,1000,project_key,token,u); exception when unique_violation then denied:=true; end;
 if not denied then raise exception 'project_key_accepted_in_demo'; end if;
 demo_inquiry:=public.create_demo_inquiry_v2(items,demo_ph,37.641,126.671,1000,demo_key,token,u);
 select to_jsonb(k) into saved_key from yakri_private.demo_inquiry_request_keys k where k.owner_id=u and k.request_id=demo_key;
 if saved_key is null or position('37.641' in saved_key::text)>0 or position('126.671' in saved_key::text)>0 or position(token::text in saved_key::text)>0 then raise exception 'location_or_secret_retained'; end if;
 denied:=false;
 begin perform public.create_project_inquiry_v2(items,ph,demo_key,token,u); exception when unique_violation then denied:=true; end;
 if not denied then raise exception 'demo_key_accepted_in_project'; end if;
 update yakri_private.project_pharmacy_members set can_send=false where pharmacy_id=ph and user_id=u;
 denied:=false;
 begin perform public.create_project_inquiry_v2(items,ph,project_key,token,u); exception when insufficient_privilege then denied:=true; end;
 if not denied then raise exception 'revoked_send_accepted'; end if;
 update yakri_private.project_pharmacy_members set can_send=true where pharmacy_id=ph and user_id=u;
 update yakri_private.project_pharmacy_links set review_status='revoked' where pharmacy_id=ph;
 denied:=false;
 begin perform public.create_project_inquiry_v2(items,ph,project_key,token,u); exception when insufficient_privilege then denied:=true; end;
 if not denied then raise exception 'revoked_approval_accepted'; end if;
 update yakri_private.project_pharmacy_links set review_status='approved' where pharmacy_id=ph;
 update public.pharmacies set discontinued_at=now() where id=ph;
 denied:=false;
 begin perform public.create_project_inquiry_v2(items,ph,project_key,token,u); exception when insufficient_privilege then denied:=true; end;
 if not denied then raise exception 'discontinued_project_accepted'; end if;
 if project_inquiry.id=demo_inquiry.id then raise exception 'different_requests_returned_same_inquiry'; end if;
end; $$;
select 'cross-mode key isolation, revoked membership/approval and discontinued pharmacy checks passed' as verification;
