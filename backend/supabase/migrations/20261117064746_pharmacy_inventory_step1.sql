-- Inventory is pharmacy-assigned, unlike the global demo inquiry directory.
create function yakri_private.inventory_allowed(target uuid) returns boolean
language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.profiles p join auth.users u on u.id=p.id
  join auth.sessions s on s.user_id=u.id
  where p.id=auth.uid() and p.deleted_at is null and u.email_confirmed_at is not null
   and s.id::text=auth.jwt()->>'session_id' and (s.not_after is null or s.not_after>now()))
 and exists(select 1 from public.pharmacies p where p.id=target and p.discontinued_at is null and (
  exists(select 1 from yakri_private.pharmacist_access a where a.user_id=auth.uid() and a.pharmacy_id=p.id and a.revoked_at is null)
  or (p.data_source='yakri_project_test' and exists(
   select 1 from yakri_private.project_pharmacy_members m
   join yakri_private.project_pharmacy_links l on l.pharmacy_id=m.pharmacy_id
   join public.demo_pharmacy_operators o on o.user_id=m.user_id
   where m.user_id=auth.uid() and m.pharmacy_id=p.id and m.can_receive and l.review_status='approved' and o.revoked_at is null))));
$$;
revoke all on function yakri_private.inventory_allowed(uuid) from public,anon,authenticated;
create function public.inventory_access(selected_pharmacy_id uuid) returns boolean
language plpgsql stable security definer set search_path='' as $$
begin
 if not yakri_private.inventory_allowed(selected_pharmacy_id) then raise exception 'inventory_access_required' using errcode='42501';end if;
 return true;
end;$$;

create table yakri_private.inventory_batches(
 id uuid primary key default gen_random_uuid(), pharmacy_id uuid not null references public.pharmacies(id),
 created_by uuid references auth.users(id) on delete set null,
 source_type text not null check(source_type in('csv','mysql_demo')),
 items jsonb not null, fingerprint text not null, created_at timestamptz not null default now(),
 expires_at timestamptz not null default now()+interval '20 minutes', applied_at timestamptz
);
create unique index inventory_applied_fingerprint on yakri_private.inventory_batches(pharmacy_id,fingerprint) where applied_at is not null;
create table yakri_private.pharmacy_inventory(
 pharmacy_id uuid not null references public.pharmacies(id), product_code text not null,
 display_name text not null, quantity bigint not null check(quantity between 0 and 1000000000),
 unit text not null check(length(unit) between 1 and 20), as_of timestamptz not null,
 imported_at timestamptz not null default now(), source_type text not null check(source_type in('csv','mysql_demo')),
 version integer not null default 1, import_id uuid not null references yakri_private.inventory_batches(id),
 primary key(pharmacy_id,product_code)
);
alter table yakri_private.inventory_batches enable row level security;
alter table yakri_private.pharmacy_inventory enable row level security;
revoke all on yakri_private.inventory_batches,yakri_private.pharmacy_inventory from public,anon,authenticated;

create function public.inventory_pharmacies() returns jsonb
language sql stable security definer set search_path='' as $$
 select coalesce(jsonb_agg(to_jsonb(x) order by x.display_name),'[]'::jsonb) from (
 select p.id as pharmacy_id,p.display_name from public.pharmacies p
 join (select pharmacy_id from yakri_private.pharmacist_access where user_id=auth.uid() and revoked_at is null
 union select pharmacy_id from yakri_private.project_pharmacy_members where user_id=auth.uid() and can_receive) c on c.pharmacy_id=p.id
 where yakri_private.inventory_allowed(p.id) order by p.display_name limit 100) x;
$$;
create function public.inventory_list(selected_pharmacy_id uuid,search_text text default '',page_offset integer default 0) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare result jsonb;
begin
 perform public.inventory_access(selected_pharmacy_id);
 if search_text is null or length(search_text)>100 or page_offset is null or page_offset not between 0 and 100000 then raise exception 'invalid_inventory_filter' using errcode='22023';end if;
 with scoped as materialized(select i.*,i.as_of<now()-interval '24 hours' as is_stale
  from yakri_private.pharmacy_inventory i where pharmacy_id=selected_pharmacy_id
   and (btrim(search_text)='' or strpos(lower(i.display_name),lower(btrim(search_text)))>0 or strpos(i.product_code,btrim(search_text))>0)),
 page as(select * from scoped order by display_name,product_code offset page_offset limit 50)
 select jsonb_build_object('rows',coalesce((select jsonb_agg(to_jsonb(x)) from page x),'[]'::jsonb),
 'total',(select count(*) from scoped),'limit',50) into result;
 return result;
end;$$;

create function public.inventory_prepare(selected_pharmacy_id uuid,items jsonb,source_kind text default 'csv') returns jsonb
language plpgsql security definer set search_path='' as $$
declare v jsonb;clean jsonb:='[]';errors jsonb:='[]';seen text[]:='{}';code text;n integer:=0;name text;q bigint;stamp timestamptz;rev integer;err text;bid uuid;
begin
 perform public.inventory_access(selected_pharmacy_id);
 if (select count(*) from yakri_private.inventory_batches where created_by=auth.uid() and created_at>now()-interval '1 hour')>=60 then raise exception 'inventory_import_rate_limit' using errcode='54000';end if;
 if source_kind is null or source_kind not in('csv','mysql_demo') or items is null or jsonb_typeof(items)<>'array'
 or jsonb_array_length(items) not between 1 and 500 or octet_length(items::text)>1048576 then raise exception 'invalid_inventory_import' using errcode='22023';end if;
 for v in select value from jsonb_array_elements(items) loop
  n:=n+1;err:=null;code:=null;stamp:=null;name:=null;rev:=0;
  if jsonb_typeof(v)<>'object' then err:='행 형식이 올바르지 않아요';
  elsif exists(select 1 from jsonb_object_keys(v) k where k not in('product_code','display_name','quantity','unit','as_of')) then err:='허용되지 않은 열이 있어요. 개인정보 열은 업로드하지 마세요';
  else
   code:=btrim(v->>'product_code');
   if code is null or length(code) not between 1 and 40 then err:='약품코드를 확인해 주세요';
   elsif code=any(seen) then err:='같은 약품코드가 중복됐어요';
   else
    seen:=array_append(seen,code);
    select display_name into name from public.medicines where product_code=code and discontinued_at is null;
    if name is null then err:='현재 기준정보에 없는 약품코드예요';
    elsif jsonb_typeof(v->'display_name') is distinct from 'string' or btrim(v->>'display_name')<>name then err:='공식 제품명·함량과 일치하지 않아요';
    elsif coalesce(v->>'quantity','') !~ '^[0-9]{1,10}$' then err:='수량은0 이상의 정수로 입력해 주세요';
    elsif (v->>'quantity')::bigint>1000000000 then err:='수량 범위를 초과했어요';
    elsif jsonb_typeof(v->'unit') is distinct from 'string' or btrim(v->>'unit') not in('정','캡슐','병','상자','포','개','앰플','바이알','튜브','팩','mL','g') then err:='수량 단위를 확인해 주세요';
    elsif coalesce(v->>'as_of','') !~ '^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}(:\d{2}(\.\d+)?)?(Z|[+-]\d{2}:\d{2})$' then err:='재고 기준시각과 시간대가 필요해요';
    else
     begin stamp:=(v->>'as_of')::timestamptz;exception when others then err:='기준시각이 올바르지 않아요';end;
     if err is null then
      if stamp>now()+interval '5 minutes' then err:='미래의 기준시각은 반영할 수 없어요';
      elsif exists(select 1 from yakri_private.pharmacy_inventory i where i.pharmacy_id=selected_pharmacy_id and i.product_code=code and i.as_of>stamp) then err:='이미 저장된 재고보다 오래된 자료예요';
      else
       select version into rev from yakri_private.pharmacy_inventory i where i.pharmacy_id=selected_pharmacy_id and i.product_code=code;
       clean:=clean||jsonb_build_array(jsonb_build_object('product_code',code,'display_name',name,'quantity',(v->>'quantity')::bigint,'unit',btrim(v->>'unit'),'as_of',stamp,'base_version',coalesce(rev,0)));
      end if;
     end if;
    end if;
   end if;
  end if;
  if err is not null then errors:=errors||jsonb_build_array(jsonb_build_object('row',n,'message',err));end if;
 end loop;
 if jsonb_array_length(errors)=0 then
  insert into yakri_private.inventory_batches(pharmacy_id,created_by,source_type,items,fingerprint)
  values(selected_pharmacy_id,auth.uid(),source_kind,clean,
   encode(extensions.digest(source_kind||coalesce((select jsonb_agg(x-'base_version' order by x->>'product_code')::text from jsonb_array_elements(clean)x),''),'sha256'),'hex')) returning id into bid;
 end if;
 return jsonb_build_object('batch_id',bid,'rows',clean,'errors',errors,'count',jsonb_array_length(clean),'source_type',source_kind);
end;$$;

create function public.inventory_commit(target_batch uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
declare b yakri_private.inventory_batches;v jsonb;rev integer;existing uuid;
begin
 select * into b from yakri_private.inventory_batches where id=target_batch and created_by=auth.uid() for update;
 if b.id is null then raise exception 'inventory_batch_unavailable' using errcode='42501';end if;
 perform public.inventory_access(b.pharmacy_id);
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(b.pharmacy_id::text,17));
 if b.applied_at is not null then return jsonb_build_object('applied_count',jsonb_array_length(b.items),'already_applied',true);end if;
 if b.expires_at<=now() then raise exception 'inventory_preview_expired' using errcode='22023';end if;
 select id into existing from yakri_private.inventory_batches where pharmacy_id=b.pharmacy_id and fingerprint=b.fingerprint and applied_at is not null;
 if existing is not null then return jsonb_build_object('applied_count',0,'already_applied',true);end if;
 for v in select value from jsonb_array_elements(b.items) loop
  select version into rev from yakri_private.pharmacy_inventory where pharmacy_id=b.pharmacy_id and product_code=v->>'product_code';
  if coalesce(rev,0)<>(v->>'base_version')::integer then raise exception 'inventory_import_conflict' using errcode='40001';end if;
  if not exists(select 1 from public.medicines where product_code=v->>'product_code' and display_name=v->>'display_name' and discontinued_at is null) then raise exception 'inventory_catalog_changed' using errcode='22023';end if;
 end loop;
 insert into yakri_private.pharmacy_inventory(pharmacy_id,product_code,display_name,quantity,unit,as_of,source_type,import_id)
 select b.pharmacy_id,x->>'product_code',x->>'display_name',(x->>'quantity')::bigint,x->>'unit',(x->>'as_of')::timestamptz,b.source_type,b.id from jsonb_array_elements(b.items)x
 on conflict(pharmacy_id,product_code) do update set display_name=excluded.display_name,quantity=excluded.quantity,unit=excluded.unit,as_of=excluded.as_of,
 imported_at=now(),source_type=excluded.source_type,import_id=excluded.import_id,version=yakri_private.pharmacy_inventory.version+1;
 update yakri_private.inventory_batches set applied_at=now() where id=b.id;
 return jsonb_build_object('applied_count',jsonb_array_length(b.items),'already_applied',false);
end;$$;
revoke all on function public.inventory_access(uuid),public.inventory_pharmacies(),public.inventory_list(uuid,text,integer),public.inventory_prepare(uuid,jsonb,text),public.inventory_commit(uuid) from public,anon;
grant execute on function public.inventory_access(uuid),public.inventory_pharmacies(),public.inventory_list(uuid,text,integer),public.inventory_prepare(uuid,jsonb,text),public.inventory_commit(uuid) to authenticated;

select cron.schedule('yakri-inventory-preview-cleanup','35 3 * * *', $job$delete from yakri_private.inventory_batches where applied_at is null and expires_at<now()-interval '1 day'$job$);
