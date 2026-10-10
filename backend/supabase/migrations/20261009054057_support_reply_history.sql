create table yakri_private.support_replies(id uuid primary key default gen_random_uuid(),ticket_id uuid not null references yakri_private.support_tickets(id) on delete cascade,actor_id uuid references auth.users(id) on delete set null,body_cipher bytea not null,status text not null,created_at timestamptz not null default now());
alter table yakri_private.support_replies enable row level security;
revoke all on yakri_private.support_replies from public,anon,authenticated;
create index support_replies_ticket_idx on yakri_private.support_replies(ticket_id,created_at desc);
create function yakri_private.support_reply_history(ticket uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare key text;result jsonb;
begin
 select decrypted_secret into key from vault.decrypted_secrets where name='yakri_support_key';
 select coalesce(jsonb_agg(jsonb_build_object('body',extensions.pgp_sym_decrypt(q.body_cipher,key),'status',q.status,'created_at',q.created_at) order by q.created_at),'[]') into result from(select body_cipher,status,created_at from yakri_private.support_replies where ticket_id=ticket order by created_at desc limit 20) q;return result;
end; $$;
revoke all on function yakri_private.support_reply_history(uuid) from public,anon,authenticated;

create or replace function public.list_own_support_tickets() returns jsonb language plpgsql stable security definer set search_path='' as $$
declare caller uuid:=(select auth.uid());key text;result jsonb;
begin
 if not exists(select 1 from public.profiles where id=caller and deleted_at is null) then raise exception 'active_profile_required' using errcode='42501';end if;
 select decrypted_secret into key from vault.decrypted_secrets where name='yakri_support_key';
 select coalesce(jsonb_agg(to_jsonb(q) order by q.created_at desc),'[]') into result from(select id,category,extensions.pgp_sym_decrypt(subject_cipher,key) as subject,extensions.pgp_sym_decrypt(body_cipher,key) as body,case when reply_cipher is not null then extensions.pgp_sym_decrypt(reply_cipher,key) end as reply,status,version,created_at,updated_at,yakri_private.support_reply_history(id) as replies from yakri_private.support_tickets where user_id=caller order by created_at desc limit 50) q;return result;
end; $$;

create or replace function public.admin_support_detail(target_ticket uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare key text;result jsonb;
begin
 if not public.is_review_admin() then raise exception 'admin_required' using errcode='42501';end if;
 select decrypted_secret into key from vault.decrypted_secrets where name='yakri_support_key';
 select jsonb_build_object('id',id,'category',category,'subject',extensions.pgp_sym_decrypt(subject_cipher,key),'body',extensions.pgp_sym_decrypt(body_cipher,key),'reply',case when reply_cipher is not null then extensions.pgp_sym_decrypt(reply_cipher,key) end,'status',status,'version',version,'created_at',created_at,'updated_at',updated_at,'replies',yakri_private.support_reply_history(id)) into result from yakri_private.support_tickets where id=target_ticket;
 if result is null then raise exception 'ticket_not_found';end if;
 insert into yakri_private.operations_events(actor_id,entity_type,entity_id,action) values((select auth.uid()),'support',target_ticket,'view');return result;
end; $$;

create or replace function public.admin_reply_support(target_ticket uuid,expected_version integer,reply_body text,next_status text) returns void language plpgsql security definer set search_path='' as $$
declare key text;current_version integer;
begin
 if not public.is_review_admin() then raise exception 'admin_required' using errcode='42501';end if;
 if next_status is null or next_status not in ('in_progress','replied','closed') or reply_body is null or length(btrim(reply_body)) not between 5 and 2000 then raise exception 'reply_required' using errcode='22023';end if;
 select version into current_version from yakri_private.support_tickets where id=target_ticket for update;
 if current_version is distinct from expected_version then raise exception 'support_state_changed' using errcode='40001';end if;
 select decrypted_secret into key from vault.decrypted_secrets where name='yakri_support_key';
 insert into yakri_private.support_replies(ticket_id,actor_id,body_cipher,status) values(target_ticket,(select auth.uid()),extensions.pgp_sym_encrypt(btrim(reply_body),key,'cipher-algo=aes256'),next_status);
 update yakri_private.support_tickets set reply_cipher=extensions.pgp_sym_encrypt(btrim(reply_body),key,'cipher-algo=aes256'),status=next_status,version=version+1,updated_at=now(),replied_at=now() where id=target_ticket;
 insert into yakri_private.operations_events(actor_id,entity_type,entity_id,action) values((select auth.uid()),'support',target_ticket,next_status);
end; $$;
