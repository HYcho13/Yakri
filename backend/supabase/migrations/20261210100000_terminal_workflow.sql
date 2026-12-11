-- Full presentation workflow, also available to explicitly assigned QA staff.
-- Private tables have no client policies; every RPC repeats session/scope checks.
alter table public.demo_inquiries add column response_memos jsonb not null default '[]';
create table yakri_private.terminal_requests (
 actor uuid not null references auth.users(id) on delete cascade, inquiry_id uuid not null references public.demo_inquiries(id) on delete cascade,
 request_key text not null, action_name text not null, details jsonb not null,
 created_at timestamptz not null default now(), primary key(actor,inquiry_id,request_key)
);
create table yakri_private.terminal_intake (
 pharmacy_id uuid primary key references public.pharmacies(id), receiving boolean not null default true,
 pause_until timestamptz, updated_by uuid references auth.users(id) on delete set null, updated_at timestamptz not null default now()
);
alter table yakri_private.terminal_requests enable row level security;
alter table yakri_private.terminal_intake enable row level security;
revoke all on yakri_private.terminal_requests,yakri_private.terminal_intake from public,anon,authenticated;

create function public.terminal_response_action(target_inquiry_id uuid,action_name text,request_key text,details jsonb)
returns jsonb language plpgsql security definer set search_path='' as $$
declare q public.demo_inquiries; previous yakri_private.terminal_requests; responses jsonb; mins integer;
begin
 perform public.require_demo_operator();
 select * into q from public.demo_inquiries where id=target_inquiry_id for update;
 if q.id is null or not public.can_handle_pharmacy(q.pharmacy_id) then raise exception 'pharmacy_access_required' using errcode='42501'; end if;
 if request_key is null or length(request_key) not between 1 and 500 or details is null or jsonb_typeof(details)<>'object'
 or action_name is null or action_name not in ('respond','extend','withdraw','dismiss') then raise exception 'invalid_terminal_action' using errcode='22023'; end if;
 select * into previous from yakri_private.terminal_requests r where r.actor=auth.uid() and r.inquiry_id=q.id and r.request_key=terminal_response_action.request_key;
 if found then
  if previous.action_name<>action_name or previous.details<>details then raise exception 'request_key_reused' using errcode='PT409'; end if;
  return jsonb_build_object('already_applied',true);
 end if;
 if action_name<>'respond' and details<>'{}'::jsonb then raise exception 'unexpected_action_details' using errcode='22023'; end if;
 if action_name='respond' then
  if q.status not in ('queued','received') or q.expires_at<=now() then raise exception 'inactive_inquiry' using errcode='PT409'; end if;
  if exists(select 1 from jsonb_object_keys(details) k where k not in ('statuses','valid_minutes','memo_codes'))
   or jsonb_typeof(details->'statuses') is distinct from 'array' or jsonb_typeof(details->'memo_codes') is distinct from 'array'
   or coalesce(details->>'valid_minutes','') not in ('15','30','60') then raise exception 'invalid_response' using errcode='22023'; end if;
  if jsonb_array_length(details->'statuses')<>jsonb_array_length(q.medicine_items)
   or exists(select 1 from jsonb_array_elements(details->'statuses') v where jsonb_typeof(v)<>'string' or v#>>'{}' not in ('available','consultation_possible','unavailable','checking'))
   or exists(select 1 from jsonb_array_elements(details->'memo_codes') v where v::text not in ('0','1','2','3'))
   or jsonb_array_length(details->'memo_codes')>4 or jsonb_array_length(details->'memo_codes')<>(select count(distinct v) from jsonb_array_elements(details->'memo_codes')v) then raise exception 'all_items_required' using errcode='22023'; end if;
  mins:=(details->>'valid_minutes')::integer;
  select jsonb_agg(jsonb_build_object('item_position',ordinal-1,'status',v#>>'{}') order by ordinal) into responses
   from jsonb_array_elements(details->'statuses') with ordinality x(v,ordinal);
  perform public.respond_demo_inquiry(q.id,responses);
  update public.demo_inquiries set response_expires_at=now()+make_interval(mins=>mins),response_memos=details->'memo_codes' where id=q.id;
 elsif action_name='extend' then
  if q.status<>'responded' or q.response_expires_at<=now() then raise exception 'inactive_response' using errcode='PT409'; end if;
  update public.demo_inquiries set response_expires_at=response_expires_at+interval '15 minutes' where id=q.id;
 elsif action_name='withdraw' then
  if q.status<>'responded' then raise exception 'inactive_response' using errcode='PT409'; end if;
  update public.demo_inquiries set status='received',response_items='[]',response_memos='[]',responded_at=null,response_expires_at=null,responded_by=null,
   expires_at=greatest(expires_at,now()+interval '15 minutes') where id=q.id;
 else
  if q.status not in ('queued','received') or q.expires_at<=now() then raise exception 'inactive_inquiry' using errcode='PT409'; end if;
  update public.demo_inquiries set expires_at=now() where id=q.id;
 end if;
 insert into yakri_private.terminal_requests(actor,inquiry_id,request_key,action_name,details)
 values(auth.uid(),q.id,terminal_response_action.request_key,terminal_response_action.action_name,terminal_response_action.details);
 return jsonb_build_object('already_applied',false);
end;$$;

create function public.terminal_intake(selected_pharmacy_id uuid,pause_minutes integer default 0,resume_intake boolean default null)
returns jsonb language plpgsql security definer set search_path='' as $$
declare r yakri_private.terminal_intake;
begin
 perform public.require_demo_operator();
 if not public.can_handle_pharmacy(selected_pharmacy_id) then raise exception 'pharmacy_access_required' using errcode='42501'; end if;
 if resume_intake is not null then
  if pause_minutes is null or pause_minutes not in (0,30,60) then raise exception 'invalid_pause' using errcode='22023'; end if;
  insert into yakri_private.terminal_intake(pharmacy_id,receiving,pause_until,updated_by)
   values(selected_pharmacy_id,resume_intake,case when not resume_intake and pause_minutes>0 then now()+make_interval(mins=>pause_minutes) end,auth.uid())
  on conflict(pharmacy_id) do update set receiving=excluded.receiving,pause_until=excluded.pause_until,updated_by=excluded.updated_by,updated_at=now();
 end if;
 select * into r from yakri_private.terminal_intake where pharmacy_id=selected_pharmacy_id;
 return jsonb_build_object('receiving',r.pharmacy_id is null or r.receiving or coalesce(r.pause_until<=now(),false),'pause_until',r.pause_until);
end;$$;
create function yakri_private.check_terminal_intake() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if exists(select 1 from yakri_private.terminal_intake t where t.pharmacy_id=new.pharmacy_id and not t.receiving and (t.pause_until is null or t.pause_until>now())) then
  raise exception 'pharmacy_intake_paused' using errcode='PT409';
 end if;
 return new;
end;$$;
revoke all on function yakri_private.check_terminal_intake() from public,anon,authenticated;
create trigger enforce_terminal_intake before insert on public.demo_inquiries for each row execute function yakri_private.check_terminal_intake();
create or replace function public.list_demo_operator_inquiries(selected_pharmacy_id uuid) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare result jsonb;
begin perform public.require_demo_operator(); if not public.can_handle_pharmacy(selected_pharmacy_id) then raise exception 'pharmacy_access_required' using errcode='42501'; end if; select coalesce(jsonb_agg(to_jsonb(q) order by q.created_at desc),'[]') into result from (select id,pharmacy_name,medicine_items,status,created_at,expires_at,received_at,response_items,responded_at,response_expires_at,response_memos from public.demo_inquiries where pharmacy_id=selected_pharmacy_id order by created_at desc limit 50) q; return result; end; $$;

alter table yakri_private.pharmacy_inventory add column safety_stock bigint not null default 0 check(safety_stock between 0 and 1000000000);
alter table yakri_private.pharmacy_inventory drop constraint pharmacy_inventory_source_type_check;
alter table yakri_private.pharmacy_inventory add constraint pharmacy_inventory_source_type_check check(source_type in ('csv','mysql_demo','manual'));
create table yakri_private.inventory_history (
 batch_id uuid primary key references yakri_private.inventory_batches(id) on delete cascade,
 before_rows jsonb not null, applied_versions jsonb not null, reverted_at timestamptz
);
create table yakri_private.inventory_adjustments (
 id uuid primary key default gen_random_uuid(),pharmacy_id uuid not null references public.pharmacies(id),product_code text not null,
 actor uuid references auth.users(id) on delete set null,reason text not null,before_quantity bigint not null,after_quantity bigint not null,version integer not null,at timestamptz not null default now()
);
alter table yakri_private.inventory_history enable row level security;
alter table yakri_private.inventory_adjustments enable row level security;
revoke all on yakri_private.inventory_history,yakri_private.inventory_adjustments from public,anon,authenticated;
create or replace function public.inventory_prepare(selected_pharmacy_id uuid,items jsonb,source_kind text default 'csv') returns jsonb
language plpgsql security definer set search_path='' as $$
declare v jsonb;clean jsonb:='[]';errors jsonb:='[]';seen text[]:='{}';code text;n integer:=0;name text;q bigint;stamp timestamptz;rev integer;err text;bid uuid;
begin
 perform public.inventory_access(selected_pharmacy_id);
 if (select count(*) from yakri_private.inventory_batches where created_by=auth.uid() and created_at>now()-interval '1 hour')>=60 then raise exception 'inventory_import_rate_limit' using errcode='54000';end if;
 if source_kind is null or source_kind not in('csv','mysql_demo') or items is null or jsonb_typeof(items)<>'array'
 or jsonb_array_length(items) not between 1 and 5000 or octet_length(items::text)>5242880 then raise exception 'invalid_inventory_import' using errcode='22023';end if;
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
    elsif exists(select 1 from yakri_private.pharmacy_inventory i where i.pharmacy_id=selected_pharmacy_id and i.product_code=code and i.unit<>btrim(v->>'unit')) then err:='기존 재고와 단위가 달라요. 자동 환산하지 않아요';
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

create or replace function public.inventory_commit(target_batch uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
declare b yakri_private.inventory_batches;v jsonb;rev integer;existing uuid;before_rows jsonb;applied_versions jsonb;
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
  if coalesce(rev,0)<>(v->>'base_version')::integer then raise exception 'inventory_import_conflict' using errcode='PT409';end if;
  if not exists(select 1 from public.medicines where product_code=v->>'product_code' and display_name=v->>'display_name' and discontinued_at is null) then raise exception 'inventory_catalog_changed' using errcode='22023';end if;
 end loop;
 select coalesce(jsonb_object_agg(x->>'product_code',coalesce((select to_jsonb(i) from yakri_private.pharmacy_inventory i where i.pharmacy_id=b.pharmacy_id and i.product_code=x->>'product_code'),'null'::jsonb)),'{}') into before_rows from jsonb_array_elements(b.items)x;
 insert into yakri_private.pharmacy_inventory(pharmacy_id,product_code,display_name,quantity,unit,as_of,source_type,import_id)
 select b.pharmacy_id,x->>'product_code',x->>'display_name',(x->>'quantity')::bigint,x->>'unit',(x->>'as_of')::timestamptz,b.source_type,b.id from jsonb_array_elements(b.items)x
 on conflict(pharmacy_id,product_code) do update set display_name=excluded.display_name,quantity=excluded.quantity,unit=excluded.unit,as_of=excluded.as_of,
 imported_at=now(),source_type=excluded.source_type,import_id=excluded.import_id,version=yakri_private.pharmacy_inventory.version+1;
 select jsonb_object_agg(i.product_code,i.version) into applied_versions from yakri_private.pharmacy_inventory i where i.pharmacy_id=b.pharmacy_id and i.import_id=b.id;
 insert into yakri_private.inventory_history(batch_id,before_rows,applied_versions) values(b.id,before_rows,applied_versions);
 update yakri_private.inventory_batches set applied_at=now() where id=b.id;
 return jsonb_build_object('applied_count',jsonb_array_length(b.items),'already_applied',false);
end;$$;


create function public.inventory_adjust(selected_pharmacy_id uuid,selected_code text,expected_version integer,new_quantity bigint,new_safety_stock bigint,reason_text text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare r yakri_private.pharmacy_inventory;
begin
 perform public.inventory_access(selected_pharmacy_id);
 if new_quantity is null or new_quantity not between 0 and 1000000000 or new_safety_stock is null or new_safety_stock not between 0 and 1000000000
  or reason_text is null or length(btrim(reason_text)) not between 1 and 200 then raise exception 'invalid_adjustment' using errcode='22023'; end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(selected_pharmacy_id::text,17));
 select * into r from yakri_private.pharmacy_inventory where pharmacy_id=selected_pharmacy_id and product_code=selected_code for update;
 if r.product_code is null or expected_version is null or r.version<>expected_version then raise exception 'inventory_adjust_conflict' using errcode='PT409'; end if;
 update yakri_private.pharmacy_inventory set quantity=new_quantity,safety_stock=new_safety_stock,version=version+1,as_of=now(),imported_at=now(),source_type='manual'
  where pharmacy_id=selected_pharmacy_id and product_code=selected_code;
 insert into yakri_private.inventory_adjustments(pharmacy_id,product_code,actor,reason,before_quantity,after_quantity,version)
 values(selected_pharmacy_id,selected_code,auth.uid(),btrim(reason_text),r.quantity,new_quantity,r.version+1);
 return jsonb_build_object('version',r.version+1);
end;$$;
create function public.inventory_revert(target_batch uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
declare b yakri_private.inventory_batches;h yakri_private.inventory_history;k text;v jsonb;rev integer;changed integer:=0;skipped jsonb:='[]';r yakri_private.pharmacy_inventory;
begin
 select * into b from yakri_private.inventory_batches where id=target_batch and created_by=auth.uid() for update;
 if b.id is null then raise exception 'inventory_batch_unavailable' using errcode='42501'; end if;
 perform public.inventory_access(b.pharmacy_id);
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(b.pharmacy_id::text,17));
 select * into h from yakri_private.inventory_history where batch_id=b.id for update;
 if h.batch_id is null or b.applied_at<now()-interval '24 hours' then raise exception 'inventory_revert_unavailable' using errcode='22023'; end if;
 if h.reverted_at is not null then return jsonb_build_object('reverted_count',0,'skipped_codes','[]'::jsonb,'already_reverted',true); end if;
 for k,v in select key,value from jsonb_each(h.before_rows) loop
  select * into r from yakri_private.pharmacy_inventory where pharmacy_id=b.pharmacy_id and product_code=k for update;
  if r.product_code is null or r.version<>(h.applied_versions->>k)::integer or r.import_id<>b.id then skipped:=skipped||to_jsonb(k);continue; end if;
  if v='null'::jsonb then delete from yakri_private.pharmacy_inventory where pharmacy_id=b.pharmacy_id and product_code=k;
  else
   update yakri_private.pharmacy_inventory set display_name=v->>'display_name',quantity=(v->>'quantity')::bigint,unit=v->>'unit',as_of=(v->>'as_of')::timestamptz,
    imported_at=now(),source_type=v->>'source_type',import_id=(v->>'import_id')::uuid,safety_stock=coalesce((v->>'safety_stock')::bigint,0),version=r.version+1
   where pharmacy_id=b.pharmacy_id and product_code=k;
  end if;
  changed:=changed+1;
 end loop;
 update yakri_private.inventory_history set reverted_at=now() where batch_id=b.id;
 return jsonb_build_object('reverted_count',changed,'skipped_codes',skipped,'already_reverted',false);
end;$$;
revoke all on function public.terminal_response_action(uuid,text,text,jsonb),public.terminal_intake(uuid,integer,boolean),public.inventory_adjust(uuid,text,integer,bigint,bigint,text),public.inventory_revert(uuid) from public,anon;
grant execute on function public.terminal_response_action(uuid,text,text,jsonb),public.terminal_intake(uuid,integer,boolean),public.inventory_adjust(uuid,text,integer,bigint,bigint,text),public.inventory_revert(uuid) to authenticated;
