-- Explicitly authorized project operators, separate from real pharmacy licensing.
create table public.demo_pharmacy_operators (
 user_id uuid primary key references auth.users(id) on delete cascade,
 approved_at timestamptz not null default now(), revoked_at timestamptz
);
alter table public.demo_pharmacy_operators enable row level security;
revoke all on public.demo_pharmacy_operators from anon,authenticated;
grant select on public.demo_pharmacy_operators to authenticated;
create policy demo_operators_read_self on public.demo_pharmacy_operators for select to authenticated using(user_id=(select auth.uid()));
alter table public.demo_inquiries drop constraint demo_inquiries_status_check;
alter table public.demo_inquiries add constraint demo_inquiries_status_check check(status in ('queued','received','responded','cancelled'));
alter table public.demo_inquiries add column response_items jsonb not null default '[]', add column responded_at timestamptz, add column response_expires_at timestamptz, add column responded_by uuid references auth.users(id) on delete set null;
create function public.require_demo_operator() returns void language plpgsql stable security definer set search_path='' as $$
begin
 if not exists(select 1 from public.demo_pharmacy_operators o join public.profiles p on p.id=o.user_id where o.user_id=(select auth.uid()) and o.revoked_at is null and p.deleted_at is null) then raise exception 'operator_approval_required' using errcode='42501'; end if;
end; $$;
revoke all on function public.require_demo_operator() from public,anon,authenticated;
create function public.list_demo_operator_pharmacies() returns table(pharmacy_id uuid,display_name text,pending_count bigint)
language plpgsql stable security definer set search_path='' as $$
begin perform public.require_demo_operator(); return query select i.pharmacy_id,max(i.pharmacy_name),count(*) filter(where i.status in ('queued','received') and i.expires_at>now()) from public.demo_inquiries i where i.status<>'cancelled' group by i.pharmacy_id order by max(i.created_at) desc limit 100; end; $$;
create function public.list_demo_operator_inquiries(selected_pharmacy_id uuid) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare result jsonb;
begin perform public.require_demo_operator(); select coalesce(jsonb_agg(to_jsonb(q) order by q.created_at desc),'[]') into result from (select id,pharmacy_name,medicine_items,status,created_at,expires_at,received_at,response_items,responded_at,response_expires_at from public.demo_inquiries where pharmacy_id=selected_pharmacy_id order by created_at desc limit 50) q; return result; end; $$;
create function public.receive_demo_operator_inquiry(target_inquiry_id uuid) returns void
language plpgsql security definer set search_path='' as $$
begin perform public.require_demo_operator(); update public.demo_inquiries set status='received',received_at=coalesce(received_at,now()) where id=target_inquiry_id and status in ('queued','received') and expires_at>now(); if not found then raise exception 'inactive_inquiry' using errcode='42501'; end if; end; $$;
create function public.respond_demo_inquiry(target_inquiry_id uuid,response_items jsonb) returns void
language plpgsql security definer set search_path='' as $$
declare q public.demo_inquiries; n integer; responses jsonb;
begin
 perform public.require_demo_operator(); select * into q from public.demo_inquiries where id=target_inquiry_id for update;
 if q.id is null or q.status='cancelled' or q.expires_at<=now() then raise exception 'inactive_inquiry' using errcode='42501'; end if;
 n:=jsonb_array_length(q.medicine_items);
 if response_items is null or jsonb_typeof(response_items)<>'array' then raise exception 'invalid_response' using errcode='22023'; end if;
 if jsonb_array_length(response_items)<>n then raise exception 'all_items_required' using errcode='22023'; end if;
 if exists(select 1 from jsonb_array_elements(response_items) v where jsonb_typeof(v)<>'object') then raise exception 'invalid_response' using errcode='22023'; end if;
 if exists(select 1 from jsonb_array_elements(response_items) v where jsonb_typeof(v->'item_position') is distinct from 'number' or (v->>'item_position') !~ '^[0-9]+$' or coalesce(v->>'status','') not in ('available','unavailable','checking')) then raise exception 'invalid_response' using errcode='22023'; end if;
 if exists(select 1 from jsonb_array_elements(response_items) v cross join lateral jsonb_object_keys(v) k where k not in ('item_position','status')) then raise exception 'invalid_response_fields' using errcode='22023'; end if;
 if (select count(distinct (v->>'item_position')::numeric) from jsonb_array_elements(response_items) v)<>n or exists(select 1 from jsonb_array_elements(response_items) v where (v->>'item_position')::numeric not between 0 and n-1) then raise exception 'invalid_item_positions' using errcode='22023'; end if;
 select jsonb_agg(jsonb_build_object('displayName',q.medicine_items->((v->>'item_position')::integer)->>'displayName','status',v->>'status') order by (v->>'item_position')::integer) into responses from jsonb_array_elements(response_items) v;
 update public.demo_inquiries set status='responded',received_at=coalesce(received_at,now()),response_items=responses,responded_at=now(),response_expires_at=now()+interval '10 minutes',responded_by=(select auth.uid()) where id=q.id;
end; $$;
revoke all on function public.list_demo_operator_pharmacies(),public.list_demo_operator_inquiries(uuid),public.receive_demo_operator_inquiry(uuid),public.respond_demo_inquiry(uuid,jsonb) from public,anon,authenticated;
grant execute on function public.list_demo_operator_pharmacies(),public.list_demo_operator_inquiries(uuid),public.receive_demo_operator_inquiry(uuid),public.respond_demo_inquiry(uuid,jsonb) to authenticated;
