create table yakri_private.pharmacy_operations (
 pharmacy_id uuid primary key references public.pharmacies(id) on delete cascade,
 pause_intake boolean not null default false,pause_response boolean not null default false,
 reason text not null,version integer not null default 1,updated_at timestamptz not null default now(),
 updated_by uuid references auth.users(id) on delete set null
);
create table yakri_private.operations_events (
 id uuid primary key default gen_random_uuid(),actor_id uuid references auth.users(id) on delete set null,
 entity_type text not null,entity_id uuid not null,action text not null,reason text,created_at timestamptz not null default now()
);
create table yakri_private.support_tickets (
 id uuid primary key default gen_random_uuid(),user_id uuid not null references auth.users(id) on delete cascade,
 category text not null check(category in ('account','app','pharmacy','other')),
 subject_cipher bytea not null,body_cipher bytea not null,reply_cipher bytea,
 status text not null default 'open' check(status in ('open','in_progress','replied','closed')),
 version integer not null default 0,created_at timestamptz not null default now(),updated_at timestamptz not null default now(),
 consented_at timestamptz not null default now(),replied_at timestamptz
);
alter table yakri_private.pharmacy_operations enable row level security;
alter table yakri_private.operations_events enable row level security;
alter table yakri_private.support_tickets enable row level security;
revoke all on yakri_private.pharmacy_operations,yakri_private.operations_events,yakri_private.support_tickets from public,anon,authenticated;
create index support_tickets_owner_idx on yakri_private.support_tickets(user_id,created_at desc);
do $$ begin if not exists(select 1 from vault.decrypted_secrets where name='yakri_support_key') then perform vault.create_secret(encode(extensions.gen_random_bytes(32),'hex'),'yakri_support_key','Encrypted support content');end if;end $$;

create function public.admin_dashboard() returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 if not public.is_review_admin() then raise exception 'admin_required' using errcode='42501';end if;
 return jsonb_build_object('pending_registrations',(select count(*) from public.staff_registration_requests where status='pending'),
 'waiting_inquiries',(select count(*) from public.demo_inquiries where status in ('queued','received') and expires_at>now()),
 'paused_pharmacies',(select count(*) from yakri_private.pharmacy_operations where pause_intake or pause_response),
 'waiting_support',(select count(*) from yakri_private.support_tickets where status in ('open','in_progress')));
end; $$;
create function public.admin_inquiry_list() returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb;
begin
 if not public.is_review_admin() then raise exception 'admin_required' using errcode='42501';end if;
 select coalesce(jsonb_agg(to_jsonb(q) order by q.created_at desc),'[]') into result from(select id,pharmacy_name,status,created_at,expires_at,received_at,responded_at,jsonb_array_length(medicine_items) as medicine_count from public.demo_inquiries order by created_at desc limit 100) q;return result;
end; $$;
create function public.admin_inquiry_detail(target_inquiry uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare result jsonb;
begin
 if not public.is_review_admin() then raise exception 'admin_required' using errcode='42501';end if;
 select jsonb_build_object('id',id,'pharmacy_name',pharmacy_name,'status',status,'created_at',created_at,'expires_at',expires_at,'medicine_items',medicine_items,'response_items',response_items,'received_at',received_at,'responded_at',responded_at) into result from public.demo_inquiries where id=target_inquiry;
 if result is null then raise exception 'inquiry_not_found';end if;
 insert into yakri_private.operations_events(actor_id,entity_type,entity_id,action) values((select auth.uid()),'inquiry',target_inquiry,'view');return result;
end; $$;
create function public.admin_cancel_inquiry(target_inquiry uuid,reason text) returns void language plpgsql security definer set search_path='' as $$
begin
 if not public.is_review_admin() then raise exception 'admin_required' using errcode='42501';end if;
 if reason is null or length(btrim(reason)) not between 5 and 500 then raise exception 'reason_required' using errcode='22023';end if;
 update public.demo_inquiries set status='cancelled' where id=target_inquiry and status in ('queued','received');
 if not found then raise exception 'inquiry_state_changed' using errcode='40001';end if;
 insert into yakri_private.operations_events(actor_id,entity_type,entity_id,action,reason) values((select auth.uid()),'inquiry',target_inquiry,'cancel',btrim(reason));
end; $$;
create function public.admin_pharmacy_list(search_text text default '') returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb;
begin
 if not public.is_review_admin() then raise exception 'admin_required' using errcode='42501';end if;
 if search_text is null or length(search_text)>100 then raise exception 'invalid_search' using errcode='22023';end if;
 select coalesce(jsonb_agg(to_jsonb(q) order by q.is_paused desc,q.name),'[]') into result from(
 select p.id,p.display_name as name,p.address,p.phone_number as phone,coalesce(o.pause_intake,false) as pause_intake,coalesce(o.pause_response,false) as pause_response,coalesce(o.version,0) as version,o.reason,
 (coalesce(o.pause_intake,false) or coalesce(o.pause_response,false)) as is_paused
 from public.pharmacies p left join yakri_private.pharmacy_operations o on o.pharmacy_id=p.id
 where p.discontinued_at is null and (btrim(search_text)='' or strpos(lower(p.display_name),lower(btrim(search_text)))>0 or strpos(lower(p.address),lower(btrim(search_text)))>0)
 order by (coalesce(o.pause_intake,false) or coalesce(o.pause_response,false)) desc,p.display_name,p.id limit 100) q;return result;
end; $$;
create function public.admin_set_pharmacy_operation(target_pharmacy uuid,expected_version integer,pause_intake boolean,pause_response boolean,reason text) returns void language plpgsql security definer set search_path='' as $$
declare current_version integer;
begin
 if not public.is_review_admin() then raise exception 'admin_required' using errcode='42501';end if;
 if reason is null or length(btrim(reason)) not between 5 and 500 or pause_intake is null or pause_response is null then raise exception 'reason_required' using errcode='22023';end if;
 perform 1 from public.pharmacies where id=target_pharmacy and discontinued_at is null for update;
 if not found then raise exception 'pharmacy_not_found';end if;
 select version into current_version from yakri_private.pharmacy_operations where pharmacy_id=target_pharmacy;
 if coalesce(current_version,0) is distinct from expected_version then raise exception 'operation_state_changed' using errcode='40001';end if;
 insert into yakri_private.pharmacy_operations(pharmacy_id,pause_intake,pause_response,reason,updated_by)
 values(target_pharmacy,pause_intake,pause_response,btrim(reason),(select auth.uid()))
 on conflict(pharmacy_id) do update set pause_intake=excluded.pause_intake,pause_response=excluded.pause_response,reason=excluded.reason,version=pharmacy_operations.version+1,updated_at=now(),updated_by=excluded.updated_by;
 insert into yakri_private.operations_events(actor_id,entity_type,entity_id,action,reason) values((select auth.uid()),'pharmacy',target_pharmacy,case when pause_intake or pause_response then 'restrict' else 'resume' end,btrim(reason));
end; $$;
create function yakri_private.assert_pharmacy_operation(target uuid,operation text) returns void language plpgsql security definer set search_path='' as $$
begin
 perform 1 from public.pharmacies where id=target for key share;
 if exists(select 1 from yakri_private.pharmacy_operations where pharmacy_id=target and ((operation='intake' and pause_intake) or (operation='response' and pause_response))) then
 raise exception '%',case operation when 'intake' then 'pharmacy_intake_paused' else 'pharmacy_response_paused' end using errcode='42501';end if;
end; $$;
revoke all on function yakri_private.assert_pharmacy_operation(uuid,text) from public,anon,authenticated;
create function yakri_private.enforce_demo_pharmacy_operation() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if tg_op='INSERT' then perform yakri_private.assert_pharmacy_operation(new.pharmacy_id,'intake');
 elsif new.status in ('received','responded') and (new.status is distinct from old.status or new.received_at is distinct from old.received_at or new.responded_at is distinct from old.responded_at) then perform yakri_private.assert_pharmacy_operation(new.pharmacy_id,'response');end if;
 return new;
end; $$;
revoke all on function yakri_private.enforce_demo_pharmacy_operation() from public,anon,authenticated;
create trigger demo_pharmacy_operation before insert or update on public.demo_inquiries for each row execute function yakri_private.enforce_demo_pharmacy_operation();

create function public.create_support_ticket(category text,subject text,body text,consent boolean) returns uuid language plpgsql security definer set search_path='' as $$
declare caller uuid:=(select auth.uid()); key text; ticket uuid;
begin
 if not exists(select 1 from public.profiles where id=caller and deleted_at is null) then raise exception 'active_profile_required' using errcode='42501';end if;
 if consent is distinct from true or category is null or category not in ('account','app','pharmacy','other') or subject is null or length(btrim(subject)) not between 2 and 120 or body is null or length(btrim(body)) not between 10 and 2000 then raise exception 'invalid_support_ticket' using errcode='22023';end if;
 perform 1 from public.profiles where id=caller for update;
 if (select count(*) from yakri_private.support_tickets where user_id=caller and created_at>now()-interval '1 hour')>=5 then raise exception 'support_rate_limit' using errcode='22023';end if;
 select decrypted_secret into key from vault.decrypted_secrets where name='yakri_support_key';
 insert into yakri_private.support_tickets(user_id,category,subject_cipher,body_cipher) values(caller,category,extensions.pgp_sym_encrypt(btrim(subject),key,'cipher-algo=aes256'),extensions.pgp_sym_encrypt(btrim(body),key,'cipher-algo=aes256')) returning id into ticket;return ticket;
end; $$;
create function public.list_own_support_tickets() returns jsonb language plpgsql stable security definer set search_path='' as $$
declare caller uuid:=(select auth.uid());key text;result jsonb;
begin
 if not exists(select 1 from public.profiles where id=caller and deleted_at is null) then raise exception 'active_profile_required' using errcode='42501';end if;
 select decrypted_secret into key from vault.decrypted_secrets where name='yakri_support_key';
 select coalesce(jsonb_agg(to_jsonb(q) order by q.created_at desc),'[]') into result from(select id,category,extensions.pgp_sym_decrypt(subject_cipher,key) as subject,extensions.pgp_sym_decrypt(body_cipher,key) as body,case when reply_cipher is not null then extensions.pgp_sym_decrypt(reply_cipher,key) end as reply,status,version,created_at,updated_at from yakri_private.support_tickets where user_id=caller order by created_at desc limit 50) q;return result;
end; $$;
create function public.admin_support_list() returns jsonb language plpgsql stable security definer set search_path='' as $$
declare key text;result jsonb;
begin
 if not public.is_review_admin() then raise exception 'admin_required' using errcode='42501';end if;
 select decrypted_secret into key from vault.decrypted_secrets where name='yakri_support_key';
 select coalesce(jsonb_agg(to_jsonb(q) order by q.created_at desc),'[]') into result from(select id,category,extensions.pgp_sym_decrypt(subject_cipher,key) as subject,status,version,created_at,updated_at from yakri_private.support_tickets order by created_at desc limit 100) q;return result;
end; $$;
create function public.admin_support_detail(target_ticket uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare key text;result jsonb;
begin
 if not public.is_review_admin() then raise exception 'admin_required' using errcode='42501';end if;
 select decrypted_secret into key from vault.decrypted_secrets where name='yakri_support_key';
 select jsonb_build_object('id',id,'category',category,'subject',extensions.pgp_sym_decrypt(subject_cipher,key),'body',extensions.pgp_sym_decrypt(body_cipher,key),'reply',case when reply_cipher is not null then extensions.pgp_sym_decrypt(reply_cipher,key) end,'status',status,'version',version,'created_at',created_at,'updated_at',updated_at) into result from yakri_private.support_tickets where id=target_ticket;
 if result is null then raise exception 'ticket_not_found';end if;
 insert into yakri_private.operations_events(actor_id,entity_type,entity_id,action) values((select auth.uid()),'support',target_ticket,'view');return result;
end; $$;
create function public.admin_reply_support(target_ticket uuid,expected_version integer,reply_body text,next_status text) returns void language plpgsql security definer set search_path='' as $$
declare key text;current_version integer;
begin
 if not public.is_review_admin() then raise exception 'admin_required' using errcode='42501';end if;
 if next_status is null or next_status not in ('in_progress','replied','closed') or reply_body is null or length(btrim(reply_body)) not between 5 and 2000 then raise exception 'reply_required' using errcode='22023';end if;
 select version into current_version from yakri_private.support_tickets where id=target_ticket for update;
 if current_version is distinct from expected_version then raise exception 'support_state_changed' using errcode='40001';end if;
 select decrypted_secret into key from vault.decrypted_secrets where name='yakri_support_key';
 update yakri_private.support_tickets set reply_cipher=extensions.pgp_sym_encrypt(btrim(reply_body),key,'cipher-algo=aes256'),status=next_status,version=version+1,updated_at=now(),replied_at=now() where id=target_ticket;
 insert into yakri_private.operations_events(actor_id,entity_type,entity_id,action) values((select auth.uid()),'support',target_ticket,next_status);
end; $$;
revoke all on function public.admin_dashboard(),public.admin_inquiry_list(),public.admin_inquiry_detail(uuid),public.admin_cancel_inquiry(uuid,text),public.admin_pharmacy_list(text),public.admin_set_pharmacy_operation(uuid,integer,boolean,boolean,text),public.create_support_ticket(text,text,text,boolean),public.list_own_support_tickets(),public.admin_support_list(),public.admin_support_detail(uuid),public.admin_reply_support(uuid,integer,text,text) from public,anon;
grant execute on function public.admin_dashboard(),public.admin_inquiry_list(),public.admin_inquiry_detail(uuid),public.admin_cancel_inquiry(uuid,text),public.admin_pharmacy_list(text),public.admin_set_pharmacy_operation(uuid,integer,boolean,boolean,text),public.create_support_ticket(text,text,text,boolean),public.list_own_support_tickets(),public.admin_support_list(),public.admin_support_detail(uuid),public.admin_reply_support(uuid,integer,text,text) to authenticated;

create function yakri_private.enforce_normal_pharmacy_operation() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if tg_table_name='inquiry_targets' then
 perform 1 from public.pharmacies where id=new.pharmacy_id for key share;
 if exists(select 1 from yakri_private.pharmacy_operations where pharmacy_id=new.pharmacy_id and pause_intake) then return null;end if;
 else perform yakri_private.assert_pharmacy_operation(new.pharmacy_id,'response');end if;
 return new;
end; $$;
revoke all on function yakri_private.enforce_normal_pharmacy_operation() from public,anon,authenticated;
create trigger normal_target_operation before insert on public.inquiry_targets for each row execute function yakri_private.enforce_normal_pharmacy_operation();
create trigger normal_response_operation before insert or update on public.pharmacy_responses for each row execute function yakri_private.enforce_normal_pharmacy_operation();

create or replace function public.list_demo_pharmacies(requested_latitude double precision, requested_longitude double precision, requested_radius_meters integer)
returns table(pharmacy_id uuid, display_name text, address text, phone_number text, distance_meters integer, latitude double precision, longitude double precision)
language plpgsql stable security definer set search_path = '' as $$
declare pt extensions.geography := public.demo_request_point(requested_latitude,requested_longitude,requested_radius_meters);
begin
 return query select p.id,p.display_name,p.address,p.phone_number,round(extensions.st_distance(p.location,pt))::integer,
 extensions.st_y(p.location::extensions.geometry),extensions.st_x(p.location::extensions.geometry)
 from public.pharmacies p where p.is_demo_participating and p.discontinued_at is null and not exists(select 1 from yakri_private.pharmacy_operations o where o.pharmacy_id=p.id and o.pause_intake) and extensions.st_dwithin(p.location,pt,requested_radius_meters)
 order by extensions.st_distance(p.location,pt),p.display_name,p.id limit 50;
end; $$;
create or replace function public.count_demo_pharmacies(requested_latitude double precision, requested_longitude double precision, requested_radius_meters integer)
returns bigint language plpgsql stable security definer set search_path = '' as $$
declare pt extensions.geography := public.demo_request_point(requested_latitude,requested_longitude,requested_radius_meters);
begin return (select count(*) from public.pharmacies p where p.is_demo_participating and p.discontinued_at is null and not exists(select 1 from yakri_private.pharmacy_operations o where o.pharmacy_id=p.id and o.pause_intake) and extensions.st_dwithin(p.location,pt,requested_radius_meters)); end; $$;

