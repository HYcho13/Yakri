-- Region labels derive from pharmacy addresses, never patient coordinates.
create function yakri_private.pharmacy_region_parts(addr text, source text)
returns table(province text,district text) language sql immutable set search_path='' as $$
 with tokens as (select regexp_split_to_array(btrim(coalesce(addr,'')),E'\\s+') a), labelled as (
 select a,case when source='yakri_project_test' then '위치 미등록' else case a[1]
 when '서울특별시' then '서울' when '서울시' then '서울' when '서울' then '서울'
 when '부산광역시' then '부산' when '부산시' then '부산' when '부산' then '부산'
 when '대구광역시' then '대구' when '대구' then '대구'
 when '인천광역시' then '인천' when '인천' then '인천'
 when '광주광역시' then '광주' when '광주' then '광주'
 when '대전광역시' then '대전' when '대전' then '대전'
 when '울산광역시' then '울산' when '울산' then '울산'
 when '세종특별자치시' then '세종' when '세종시' then '세종' when '세종' then '세종'
 when '경기도' then '경기' when '경기' then '경기'
 when '강원특별자치도' then '강원' when '강원도' then '강원' when '강원' then '강원'
 when '충청북도' then '충북' when '충북' then '충북'
 when '충청남도' then '충남' when '충남' then '충남'
 when '전북특별자치도' then '전북' when '전라북도' then '전북' when '전북' then '전북'
 when '전라남도' then '전남' when '전남' then '전남'
 when '경상북도' then '경북' when '경북' then '경북'
 when '경상남도' then '경남' when '경남' then '경남'
 when '제주특별자치도' then '제주' when '제주도' then '제주' when '제주' then '제주'
 else '지역 미확인' end end as p from tokens)
 select p,case when p in ('위치 미등록','지역 미확인') then '' when p='세종' then '세종시'
 when right(a[2],1) in ('시','군','구') then a[2]||case when right(a[2],1)='시' and right(a[3],1)='구' then ' '||a[3] else '' end
 else '지역 미확인' end from labelled;
$$;
revoke all on function yakri_private.pharmacy_region_parts(text,text) from public,anon,authenticated;

create function public.admin_operation_regions() returns jsonb
language plpgsql stable security definer set search_path='' as $$
begin
 if not public.is_review_admin() then raise exception 'admin_required' using errcode='42501';end if;
 return (with counts as materialized (
 select pharmacy_id,count(*) as inquiries,count(*) filter(where status in ('queued','received') and expires_at>now()) as waiting
 from public.demo_inquiries group by pharmacy_id
 ), grouped as (
 select r.province,r.district,count(*) as pharmacy_count,count(*) filter(where p.is_participating and p.verified_at is not null) as participating_count,
 coalesce(sum(c.inquiries),0)::bigint as inquiry_count,coalesce(sum(c.waiting),0)::bigint as waiting_count
 from public.pharmacies p cross join lateral yakri_private.pharmacy_region_parts(p.address,p.data_source) r
 left join counts c on c.pharmacy_id=p.id where p.discontinued_at is null group by r.province,r.district
 ) select coalesce(jsonb_agg(to_jsonb(g) order by g.province,g.district),'[]'::jsonb) from grouped g);
end;$$;

create function public.admin_regional_operations(module_kind text,province_filter text default '',district_filter text default '',pharmacy_filter uuid default null,status_filter text default '',search_text text default '',page_offset integer default 0)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb;
begin
 if not public.is_review_admin() then raise exception 'admin_required' using errcode='42501';end if;
 if module_kind not in ('inquiries','pharmacies') or module_kind is null or province_filter is null or district_filter is null or status_filter is null or search_text is null
 or length(province_filter)>30 or length(district_filter)>80 or length(search_text)>100 or page_offset is null or page_offset<0 or page_offset>100000
 or (module_kind='inquiries' and status_filter not in ('','queued','received','responded','cancelled','expired'))
 or (module_kind='pharmacies' and status_filter not in ('','active','paused')) then raise exception 'invalid_admin_region_filter' using errcode='22023';end if;
 if module_kind='pharmacies' then
 with scoped as materialized (
 select p.id,p.display_name as name,p.address,p.phone_number as phone,p.is_participating,p.data_source,r.province,r.district,
 coalesce(o.pause_intake,false) as pause_intake,coalesce(o.pause_response,false) as pause_response,coalesce(o.version,0) as version,o.reason,
 (coalesce(o.pause_intake,false) or coalesce(o.pause_response,false)) as is_paused
 from public.pharmacies p cross join lateral yakri_private.pharmacy_region_parts(p.address,p.data_source) r
 left join yakri_private.pharmacy_operations o on o.pharmacy_id=p.id
 where p.discontinued_at is null and (province_filter='' or r.province=province_filter) and (district_filter='' or r.district=district_filter)
 and (pharmacy_filter is null or p.id=pharmacy_filter)
 and (btrim(search_text)='' or strpos(lower(p.display_name),lower(btrim(search_text)))>0 or strpos(lower(p.address),lower(btrim(search_text)))>0)
 and (status_filter='' or (status_filter='paused' and (coalesce(o.pause_intake,false) or coalesce(o.pause_response,false))) or (status_filter='active' and not(coalesce(o.pause_intake,false) or coalesce(o.pause_response,false))))
 ), page as (select * from scoped order by is_paused desc,name,id offset page_offset limit 50)
 select jsonb_build_object('rows',coalesce((select jsonb_agg(to_jsonb(x) order by x.is_paused desc,x.name,x.id) from page x),'[]'::jsonb),'total',(select count(*) from scoped),'offset',page_offset,'limit',50) into result;
 else
 with scoped as materialized (
 select i.id,i.pharmacy_id,i.pharmacy_name,p.address,r.province,r.district,
 case when i.status in ('queued','received') and i.expires_at<=now() then 'expired' else i.status end as status,
 i.created_at,i.expires_at,i.received_at,i.responded_at,jsonb_array_length(i.medicine_items) as medicine_count
 from public.demo_inquiries i join public.pharmacies p on p.id=i.pharmacy_id
 cross join lateral yakri_private.pharmacy_region_parts(p.address,p.data_source) r
 where (province_filter='' or r.province=province_filter) and (district_filter='' or r.district=district_filter)
 and (pharmacy_filter is null or p.id=pharmacy_filter)
 and (btrim(search_text)='' or strpos(lower(i.pharmacy_name),lower(btrim(search_text)))>0 or strpos(lower(p.address),lower(btrim(search_text)))>0)
 and (status_filter='' or case when i.status in ('queued','received') and i.expires_at<=now() then 'expired' else i.status end=status_filter)
 ), page as (select * from scoped order by created_at desc,id offset page_offset limit 50)
 select jsonb_build_object('rows',coalesce((select jsonb_agg(to_jsonb(x) order by x.created_at desc,x.id) from page x),'[]'::jsonb),'total',(select count(*) from scoped),'offset',page_offset,'limit',50) into result;
 end if;
 return result;
end;$$;
revoke all on function public.admin_operation_regions(),public.admin_regional_operations(text,text,text,uuid,text,text,integer) from public,anon;
grant execute on function public.admin_operation_regions(),public.admin_regional_operations(text,text,text,uuid,text,text,integer) to authenticated;
