create schema if not exists yakri_private;
revoke all on schema yakri_private from public,anon,authenticated;
do $$ begin if not exists(select 1 from vault.decrypted_secrets where name='yakri_staff_proof_key') then perform vault.create_secret(encode(extensions.gen_random_bytes(32),'hex'),'yakri_staff_proof_key','Key for encrypted staff registration proofs'); end if; end $$;
create table public.staff_registration_requests (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 pharmacy_name text not null check(length(btrim(pharmacy_name)) between 1 and 120),
 address text not null check(length(btrim(address)) between 1 and 300),
 credential_kind text not null check(credential_kind in ('pharmacist_license','pharmacy_registration')),
 credential_last4 text not null,
 status text not null default 'pending' check(status in ('pending','approved','rejected','withdrawn')),
 collection_consented_at timestamptz not null default now(),created_at timestamptz not null default now(),reviewed_at timestamptz
);
create index staff_registration_owner_idx on public.staff_registration_requests(user_id,created_at desc);
create unique index staff_registration_one_pending_idx on public.staff_registration_requests(user_id) where status='pending';
alter table public.staff_registration_requests enable row level security;
revoke all on public.staff_registration_requests from anon,authenticated;
grant select on public.staff_registration_requests to authenticated;
create policy staff_registration_read_own on public.staff_registration_requests for select to authenticated using(user_id=(select auth.uid()));
create table yakri_private.staff_registration_proofs (
 request_id uuid primary key references public.staff_registration_requests(id) on delete cascade,
 credential_ciphertext bytea not null
);
alter table yakri_private.staff_registration_proofs enable row level security;
revoke all on yakri_private.staff_registration_proofs from public,anon,authenticated;
create function public.get_staff_account_context() returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb; granted boolean;
begin
 if not exists(select 1 from public.profiles where id=(select auth.uid()) and deleted_at is null) then raise exception 'active_profile_required' using errcode='42501'; end if;
 select exists(select 1 from public.demo_pharmacy_operators where user_id=(select auth.uid()) and revoked_at is null) into granted;
 select to_jsonb(q) into result from(select pharmacy_name,address,credential_kind,credential_last4,status,created_at from public.staff_registration_requests where user_id=(select auth.uid()) order by created_at desc limit 1) q;
 return jsonb_build_object('can_respond',granted,'registration',result);
end; $$;
create function public.submit_staff_registration(pharmacy_name text,pharmacy_address text,credential_kind text,credential_number text,accepted_collection_consent boolean) returns void
language plpgsql security definer set search_path='' as $$
declare caller uuid:=(select auth.uid()); secret_key text; req uuid;
begin
 if caller is null or not exists(select 1 from public.profiles where id=caller and deleted_at is null) then raise exception 'active_profile_required' using errcode='42501'; end if;
 if accepted_collection_consent is distinct from true then raise exception 'proof_collection_consent_required' using errcode='22023'; end if;
 if pharmacy_name is null or length(btrim(pharmacy_name)) not between 1 and 120 or pharmacy_address is null or length(btrim(pharmacy_address)) not between 1 and 300 or credential_kind is null or credential_kind not in ('pharmacist_license','pharmacy_registration') or credential_number is null or credential_number !~ '^[0-9][0-9-]{3,29}$' then raise exception 'invalid_registration' using errcode='22023'; end if;
 select decrypted_secret into secret_key from vault.decrypted_secrets where name='yakri_staff_proof_key';
 if secret_key is null then raise exception 'proof_storage_unavailable'; end if;
 insert into public.staff_registration_requests(user_id,pharmacy_name,address,credential_kind,credential_last4) values(caller,btrim(pharmacy_name),btrim(pharmacy_address),credential_kind,right(regexp_replace(credential_number,'-','','g'),4)) returning id into req;
 insert into yakri_private.staff_registration_proofs(request_id,credential_ciphertext) values(req,extensions.pgp_sym_encrypt(credential_number,secret_key,'cipher-algo=aes256'));
end; $$;
revoke all on function public.get_staff_account_context(),public.submit_staff_registration(text,text,text,text,boolean) from public,anon,authenticated;
grant execute on function public.get_staff_account_context(),public.submit_staff_registration(text,text,text,text,boolean) to authenticated;
