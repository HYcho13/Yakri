do $$
declare u uuid:=gen_random_uuid(); other_user uuid:=gen_random_uuid(); sess uuid:=gen_random_uuid(); other_sess uuid:=gen_random_uuid(); ph uuid:=gen_random_uuid(); key uuid:=gen_random_uuid(); token uuid:=gen_random_uuid(); code text:='qa-idem-'||substr(gen_random_uuid()::text,1,12); items jsonb; a public.demo_inquiries; b public.demo_inquiries; denied boolean;
begin
 insert into auth.users(id,email,email_confirmed_at) values(u,u||'@yakri.invalid',now()),(other_user,other_user||'@yakri.invalid',now());
 insert into public.profiles(id) values(u),(other_user) on conflict do nothing;
 insert into auth.sessions(id,user_id) values(sess,u),(other_sess,other_user);
 insert into public.user_agreements(user_id,document_type,document_version) values
 (u,'service_terms','2026-09-17'),(u,'privacy_policy','2026-09-25'),
 (other_user,'service_terms','2026-09-17'),(other_user,'privacy_policy','2026-09-25')
 on conflict(user_id,document_type,document_version) do update set withdrawn_at=null;
 insert into public.pharmacies(id,source_pharmacy_id,display_name,address,location,data_source,data_source_version,is_demo_participating)
 values(ph,'qa-'||ph,'Synthetic QA pharmacy','synthetic address',extensions.st_setsrid(extensions.st_makepoint(126.671,37.641),4326)::extensions.geography,'qa','1',true);
 insert into public.medicines(product_code,display_name,data_source,data_source_version) values(code,'Synthetic QA medicine','qa','1');
 items:=jsonb_build_array(jsonb_build_object('displayName','Synthetic QA medicine','productCode',code));
 perform set_config('request.jwt.claims',json_build_object('sub',u,'role','authenticated','session_id',sess)::text,true);
 a:=public.create_demo_inquiry_v2(items,ph,37.641,126.671,1000,key,token,u);
 b:=public.create_demo_inquiry_v2(items,ph,37.641,126.671,1000,key,token,u);
 if a.id<>b.id then raise exception 'retry_created_duplicate'; end if;
 b:=public.create_demo_inquiry_v2(items,ph,0,0,1000,key,token,u);
 if a.id<>b.id then raise exception 'changed_gps_retry_created_duplicate'; end if;
 denied:=false;
 begin perform public.create_demo_inquiry_v2(items,ph,37.641,126.671,2000,key,token,u); exception when unique_violation then denied:=true; end;
 if not denied then raise exception 'payload_mismatch_accepted'; end if;
 perform set_config('request.jwt.claims',json_build_object('sub',other_user,'role','authenticated','session_id',other_sess)::text,true);
 b:=public.create_demo_inquiry_v2(items,ph,37.641,126.671,1000,key,token,other_user);
 if a.id=b.id or b.patient_id<>other_user then raise exception 'cross_user_key_leak'; end if;
 perform set_config('request.jwt.claims',json_build_object('sub',u,'role','authenticated','session_id',sess)::text,true);
 update public.user_agreements set withdrawn_at=now() where user_id=u and document_type='service_terms';
 denied:=false;
 begin perform public.create_demo_inquiry_v2(items,ph,37.641,126.671,1000,key,token,u); exception when insufficient_privilege then denied:=true; end;
 if not denied then raise exception 'consent_revoked_replay_accepted'; end if;
end; $$;
select 'idempotency isolated retry, mismatch, user isolation and consent passed' as verification;
