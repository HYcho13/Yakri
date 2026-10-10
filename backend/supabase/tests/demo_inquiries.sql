-- Run as database administrator. All fixtures and consent changes roll back.
begin;
insert into public.medicines(product_code,display_name,data_source,data_source_version) values
('__yakri_verify_a__','검증 약 A','test fixture','identity regression'),
('__yakri_verify_b__','검증 약 B','test fixture','identity regression');

select set_config('request.jwt.claim.sub',(select id::text from public.profiles where deleted_at is null order by created_at limit 1),true);
insert into public.user_agreements(user_id,document_type,document_version)
values(auth.uid(),'service_terms','2026-09-17'),(auth.uid(),'privacy_policy','2026-09-25')
on conflict(user_id,document_type,document_version) do update set withdrawn_at=null;
set local role authenticated;
do $$
declare p record; q public.demo_inquiries; q2 public.demo_inquiries; owner_id text:=auth.uid()::text; forbidden boolean:=false;
begin
 select * into p from public.list_demo_pharmacies(37.641,126.671,1000) limit 1;
 if p.pharmacy_id is null then raise exception 'fixture pharmacy missing'; end if;
 q:=public.create_demo_inquiry('[{"displayName":"검증 약 A","productCode":"__yakri_verify_a__"}]',p.pharmacy_id,37.641,126.671,1000);
 if q.status<>'queued' or (select count(*) from public.demo_inquiries where id=q.id)<>1 then raise exception 'create/read failed'; end if;
 perform set_config('request.jwt.claim.sub',gen_random_uuid()::text,true);
 if (select count(*) from public.demo_inquiries where id=q.id)<>0 then raise exception 'RLS leaked inquiry'; end if;
 begin perform public.receive_demo_inquiry(q.id); exception when insufficient_privilege then forbidden:=true; end;
 if not forbidden then raise exception 'nonowner could receive'; end if;
 perform set_config('request.jwt.claim.sub',owner_id,true);
 forbidden:=false;
 begin perform public.receive_demo_inquiry(q.id); exception when insufficient_privilege then forbidden:=true; end;
 if not forbidden then raise exception 'owner could mark receipt'; end if;
 forbidden:=false;
 begin perform public.receive_demo_operator_inquiry(q.id); exception when insufficient_privilege then forbidden:=true; end;
 if not forbidden then raise exception 'ordinary owner could use staff receipt'; end if;
 q2:=public.create_demo_inquiry('[{"displayName":"검증 약 A","productCode":"__yakri_verify_a__"}]',p.pharmacy_id,37.641,126.671,1000);
 q2:=public.cancel_demo_inquiry(q2.id);
 if q2.status<>'cancelled' then raise exception 'cancel failed'; end if;
 forbidden:=false;
 begin perform public.create_demo_inquiry('[{"displayName":"invalid","patientName":"PRIVATE"}]',p.pharmacy_id,37.641,126.671,1000); exception when invalid_parameter_value then forbidden:=true; end;
 if not forbidden then raise exception 'private unknown field accepted'; end if;
 forbidden:=false;
 begin perform public.create_demo_inquiry('[{"displayName":"out of radius"}]',p.pharmacy_id,0,0,1000); exception when invalid_parameter_value then forbidden:=true; end;
 if not forbidden then raise exception 'out of radius accepted'; end if;
 forbidden:=false;
 begin perform public.count_demo_pharmacies('NaN'::float8,126.671,1000); exception when invalid_parameter_value then forbidden:=true; end;
 if not forbidden then raise exception 'NaN accepted'; end if;
end $$;
reset role;
-- Direct INSERT/UPDATE denied, no anonymous inquiry access, RLS enabled.
do $$ begin
 if has_table_privilege('authenticated','public.demo_inquiries','INSERT') or has_table_privilege('authenticated','public.demo_inquiries','UPDATE') or has_table_privilege('anon','public.demo_inquiries','SELECT') then raise exception 'unsafe table grants'; end if;
 if not (select relrowsecurity from pg_class where oid='public.demo_inquiries'::regclass) then raise exception 'RLS disabled'; end if;
end $$;
rollback;
select 'demo create/read/cancel, staff-only receipt, ownership RLS, field whitelist, radius/NaN validation, table grants passed; fixtures rolled back' as verification;
