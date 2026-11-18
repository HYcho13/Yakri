begin;
do $$
declare actor uuid:=gen_random_uuid();outsider uuid:=gen_random_uuid();sid uuid:=gen_random_uuid();prefix text;ph uuid;gyeonggi uuid;project uuid:=gen_random_uuid();page1 jsonb;page2 jsonb;v jsonb;failed boolean;
begin
 if has_function_privilege('anon','public.admin_operation_regions()','execute') or not has_function_privilege('authenticated','public.admin_operation_regions()','execute') then raise exception 'region_execute_privileges_wrong';end if;
 prefix:='region-'||substr(actor::text,1,8);
 insert into auth.users(id,email,email_confirmed_at) values(actor,prefix||'@yakri.invalid',now()),(outsider,'outsider-'||prefix||'@yakri.invalid',now());
 insert into public.profiles(id) values(actor),(outsider) on conflict do nothing;
 insert into yakri_private.review_admins(user_id) values(actor);
 insert into auth.sessions(id,user_id) values(sid,actor);
 insert into public.pharmacies(source_pharmacy_id,display_name,address,location,data_source,data_source_version)
 select prefix||'-'||n,prefix||' pharmacy '||n,case when n%2=0 then '서울 종로구 테스트로 1' else '서울특별시 종로구 테스트로 1' end,extensions.st_setsrid(extensions.st_makepoint(0,0),4326)::extensions.geography,'qa','1' from generate_series(1,65)n;
 select id into ph from public.pharmacies where source_pharmacy_id=prefix||'-1';
 insert into public.pharmacies(source_pharmacy_id,display_name,address,location,data_source,data_source_version)
 values(prefix||'-g',prefix||' 경기 약국','경기도 수원시 영통구 테스트로 1',extensions.st_setsrid(extensions.st_makepoint(0,0),4326)::extensions.geography,'qa','1') returning id into gyeonggi;
 insert into public.pharmacies(id,source_pharmacy_id,display_name,address,location,data_source,data_source_version)
 values(project,prefix||'-project',prefix||' 프로젝트 약국','프로젝트 가상 약국 · 실제 위치 없음',extensions.st_setsrid(extensions.st_makepoint(0,0),4326)::extensions.geography,'yakri_project_test','1');
 insert into public.demo_inquiries(patient_id,pharmacy_id,pharmacy_name,medicine_items,radius_meters,status,expires_at)
 values(actor,ph,prefix||' pharmacy 1','[]',1000,'queued',now()+interval '10 minutes'),(actor,ph,prefix||' pharmacy 1','[]',1000,'responded',now()+interval '10 minutes'),(actor,ph,prefix||' pharmacy 1','[]',1000,'queued',now()-interval '1 minute'),(actor,gyeonggi,prefix||' 경기 약국','[]',1000,'queued',now()+interval '10 minutes');
 insert into yakri_private.pharmacy_operations(pharmacy_id,pause_intake,reason) values(ph,true,'Synthetic pause reason');
 perform set_config('request.jwt.claim.sub',actor::text,true);
 perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated','session_id',sid)::text,true);
 page1:=public.admin_regional_operations('pharmacies','서울','종로구',null,'',prefix,0);
 page2:=public.admin_regional_operations('pharmacies','서울','종로구',null,'',prefix,50);
 if (page1->>'total')::int<>65 or jsonb_array_length(page1->'rows')<>50 or jsonb_array_length(page2->'rows')<>15 then raise exception 'regional_pagination_failed';end if;
 if exists(select 1 from jsonb_array_elements(page1->'rows')a join jsonb_array_elements(page2->'rows')b on a->>'id'=b->>'id') then raise exception 'pagination_duplicate';end if;
 v:=public.admin_regional_operations('pharmacies','서울','종로구',null,'paused',prefix,0);if (v->>'total')::int<>1 then raise exception 'paused_filter_failed';end if;
 v:=public.admin_regional_operations('pharmacies','경기','수원시 영통구',null,'',prefix,0);if (v->>'total')::int<>1 then raise exception 'district_filter_failed';end if;
 v:=public.admin_regional_operations('inquiries','서울','종로구',ph,'',prefix,0);if (v->>'total')::int<>3 then raise exception 'pharmacy_inquiries_filter_failed';end if;
 if exists(select 1 from jsonb_array_elements(v->'rows')x where x ? 'patient_id' or x ? 'medicine_items') then raise exception 'sensitive_header_leak';end if;
 v:=public.admin_regional_operations('inquiries','서울','종로구',ph,'expired',prefix,0);if (v->>'total')::int<>1 then raise exception 'expiry_filter_failed';end if;
 if not exists(select 1 from jsonb_array_elements(public.admin_operation_regions())x where x->>'province'='서울' and x->>'district'='종로구' and (x->>'pharmacy_count')::int>=65) then raise exception 'region_summary_failed';end if;
 if not exists(select 1 from jsonb_array_elements(public.admin_operation_regions())x where x->>'province'='위치 미등록') then raise exception 'unlocated_project_missing';end if;
 failed:=false;begin perform public.admin_regional_operations('pharmacies','','',null,'','',-1);exception when invalid_parameter_value then failed:=true;end;if not failed then raise exception 'offset_validation_bypass';end if;
 perform set_config('request.jwt.claim.sub',outsider::text,true);
 failed:=false;begin perform public.admin_operation_regions();exception when insufficient_privilege then failed:=true;end;if not failed then raise exception 'region_admin_bypass';end if;
 failed:=false;begin perform public.admin_regional_operations('inquiries');exception when insufficient_privilege then failed:=true;end;if not failed then raise exception 'regional_list_admin_bypass';end if;
end $$;
rollback;
select 'region normalization/server filters/50-row pages/counts/status/privacy/admin isolation passed; rolled back' as verification;
