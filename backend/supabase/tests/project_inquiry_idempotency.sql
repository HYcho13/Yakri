do $$
declare u uuid:=gen_random_uuid(); sess uuid:=gen_random_uuid(); ph uuid:=gen_random_uuid(); claim uuid:=gen_random_uuid(); key uuid:=gen_random_uuid(); token uuid:=gen_random_uuid(); code text:='qa-proj-'||substr(gen_random_uuid()::text,1,12); items jsonb; a public.demo_inquiries; b public.demo_inquiries; denied boolean;
begin
 if has_function_privilege('anon','public.create_project_inquiry_v2(jsonb,uuid,uuid,uuid,uuid)','EXECUTE') then raise exception 'anon_can_call_v2'; end if;
 insert into auth.users(id,email,email_confirmed_at) values(u,u||'@yakri.invalid',now());
 insert into public.profiles(id) values(u) on conflict do nothing;
 insert into auth.sessions(id,user_id) values(sess,u);
 insert into public.user_agreements(user_id,document_type,document_version) values
 (u,'service_terms','2026-09-17'),(u,'privacy_policy','2026-09-25')
 on conflict(user_id,document_type,document_version) do update set withdrawn_at=null;
 insert into public.pharmacies(id,source_pharmacy_id,display_name,address,location,data_source,data_source_version)
 values(ph,'qa-project-'||ph,'Synthetic project pharmacy','synthetic address',extensions.st_setsrid(extensions.st_makepoint(0,0),4326)::extensions.geography,'yakri_project_test','1');
 insert into public.pharmacy_claim_requests(id,user_id,pharmacy_name,address) values(claim,u,'Synthetic project pharmacy','synthetic address');
 insert into yakri_private.project_pharmacy_links(claim_id,pharmacy_id,connected_by,review_status) values(claim,ph,u,'approved');
 insert into yakri_private.project_pharmacy_members(pharmacy_id,user_id,can_send) values(ph,u,true);
 insert into public.medicines(product_code,display_name,data_source,data_source_version) values(code,'Synthetic project medicine','qa','1');
 items:=jsonb_build_array(jsonb_build_object('displayName','Synthetic project medicine','productCode',code));
 perform set_config('request.jwt.claims',json_build_object('sub',u,'role','authenticated','session_id',sess)::text,true);
 a:=public.create_project_inquiry_v2(items,ph,key,token,u);
 b:=public.create_project_inquiry_v2(items,ph,key,token,u);
 if a.id<>b.id then raise exception 'project_retry_created_duplicate'; end if;
 denied:=false;
 begin perform public.create_project_inquiry_v2(items,ph,key,gen_random_uuid(),u); exception when unique_violation then denied:=true; end;
 if not denied then raise exception 'project_wrong_token_accepted'; end if;
 update yakri_private.project_pharmacy_members set can_send=false where pharmacy_id=ph and user_id=u;
 denied:=false;
 begin perform public.create_project_inquiry_v2(items,ph,key,token,u); exception when insufficient_privilege then denied:=true; end;
 if not denied then raise exception 'project_revoked_replay_accepted'; end if;
end; $$;
select 'project inquiry idempotency and membership checks passed' as verification;
