create table yakri_private.staff_business_tickets (
 id uuid primary key default gen_random_uuid(), email_ciphertext bytea not null, email_hash text not null,
 business_ciphertext bytea not null, business_last4 text not null,
 pharmacy_id uuid not null references public.pharmacies(id), pharmacy_name text not null, address text not null,
 verified_at timestamptz not null default now(), expires_at timestamptz not null default now()+interval '1 hour'
);
create index staff_business_email_expiry_idx on yakri_private.staff_business_tickets(email_hash,expires_at);
alter table yakri_private.staff_business_tickets enable row level security;
revoke all on yakri_private.staff_business_tickets from public,anon,authenticated;
create table yakri_private.staff_business_rate_limits (
 actor_hash text not null, window_start timestamptz not null,
 hits integer not null, primary key(actor_hash,window_start)
);
alter table yakri_private.staff_business_rate_limits enable row level security;
revoke all on yakri_private.staff_business_rate_limits from public,anon,authenticated;
alter table public.staff_registration_requests add column business_last4 text, add column business_verified_at timestamptz;
alter table public.staff_registration_requests drop constraint staff_registration_requests_credential_kind_check;
alter table public.staff_registration_requests add constraint staff_registration_requests_credential_kind_check check(credential_kind in ('pharmacist_license','pharmacy_registration','business_registration'));
alter table yakri_private.staff_registration_proofs add column business_ciphertext bytea;

create function public.reserve_staff_business_lookup(actor_hash text, email_hash text) returns boolean language plpgsql security definer set search_path='' as $$
declare actor_count integer; email_count integer; global_count integer; bucket timestamptz:=date_trunc('hour',now());
begin
 if actor_hash !~ '^[a-f0-9]{64}$' or email_hash !~ '^[a-f0-9]{64}$' then return false; end if;
 delete from yakri_private.staff_business_tickets where expires_at<=now();
 delete from yakri_private.staff_business_rate_limits where window_start<now()-interval '1 day';
 insert into yakri_private.staff_business_rate_limits values(actor_hash,bucket,1) on conflict on constraint staff_business_rate_limits_pkey do update set hits=staff_business_rate_limits.hits+1 returning hits into actor_count;
 insert into yakri_private.staff_business_rate_limits values(email_hash,bucket,1) on conflict on constraint staff_business_rate_limits_pkey do update set hits=staff_business_rate_limits.hits+1 returning hits into email_count;
 insert into yakri_private.staff_business_rate_limits values(repeat('0',64),bucket,1) on conflict on constraint staff_business_rate_limits_pkey do update set hits=staff_business_rate_limits.hits+1 returning hits into global_count;
 return actor_count<=20 and email_count<=5 and global_count<=200;
end; $$;

create function public.match_staff_business_pharmacy(pharmacy_name text,pharmacy_address text) returns uuid language sql stable security definer set search_path='' as $$
 select p.id from public.pharmacies p where p.discontinued_at is null
 and regexp_replace(p.display_name,'[[:space:]]','','g')=regexp_replace(btrim(pharmacy_name),'[[:space:]]','','g')
 and regexp_replace(p.address,'[[:space:]]','','g')=regexp_replace(btrim(pharmacy_address),'[[:space:]]','','g') limit 1;
$$;

create function public.record_staff_business_verification(verified_email text, verified_pharmacy_id uuid, verified_business_number text) returns timestamptz language plpgsql security definer set search_path='' as $$
declare secret_key text; p public.pharmacies; expiry timestamptz:=now()+interval '1 hour';
begin
 if verified_email is null or length(verified_email)>254 or verified_email !~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$' or verified_business_number !~ '^[0-9]{10}$' then raise exception 'invalid_verification' using errcode='22023'; end if;
 select * into p from public.pharmacies where id=verified_pharmacy_id and discontinued_at is null;
 if p.id is null then raise exception 'pharmacy_not_found' using errcode='22023'; end if;
 select decrypted_secret into secret_key from vault.decrypted_secrets where name='yakri_staff_proof_key';
 if secret_key is null then raise exception 'proof_storage_unavailable'; end if;
 delete from yakri_private.staff_business_tickets where expires_at<=now();
 insert into yakri_private.staff_business_tickets(email_ciphertext,email_hash,business_ciphertext,business_last4,pharmacy_id,pharmacy_name,address,expires_at)
 values(extensions.pgp_sym_encrypt(lower(btrim(verified_email)),secret_key,'cipher-algo=aes256'),encode(extensions.hmac(lower(btrim(verified_email)),secret_key,'sha256'),'hex'),extensions.pgp_sym_encrypt(verified_business_number,secret_key,'cipher-algo=aes256'),right(verified_business_number,4),p.id,p.display_name,p.address,expiry);
 return expiry;
end; $$;
revoke all on function public.reserve_staff_business_lookup(text,text),public.match_staff_business_pharmacy(text,text),public.record_staff_business_verification(text,uuid,text) from public,anon,authenticated;
grant execute on function public.reserve_staff_business_lookup(text,text),public.match_staff_business_pharmacy(text,text),public.record_staff_business_verification(text,uuid,text) to service_role;

create or replace function public.submit_staff_registration(pharmacy_name text,pharmacy_address text,credential_kind text,credential_number text,accepted_collection_consent boolean) returns void
language plpgsql security definer set search_path='' as $$
declare caller uuid:=(select auth.uid()); secret_key text; req uuid; verified_email text; ticket yakri_private.staff_business_tickets;
begin
 if caller is null or not exists(select 1 from public.profiles where id=caller and deleted_at is null) then raise exception 'active_profile_required' using errcode='42501'; end if;
 if accepted_collection_consent is distinct from true then raise exception 'proof_collection_consent_required' using errcode='22023'; end if;
 if pharmacy_name is null or length(btrim(pharmacy_name)) not between 1 and 120 or pharmacy_address is null or length(btrim(pharmacy_address)) not between 1 and 300 or credential_kind is null or credential_kind not in ('pharmacist_license','pharmacy_registration','business_registration') or credential_number is null or credential_number !~ '^[0-9][0-9-]{3,29}$' then raise exception 'invalid_registration' using errcode='22023'; end if;
 select lower(btrim(email)) into verified_email from auth.users where id=caller and email_confirmed_at is not null;
 if verified_email is null then raise exception 'confirmed_email_required' using errcode='42501'; end if;
 select decrypted_secret into secret_key from vault.decrypted_secrets where name='yakri_staff_proof_key';
 if secret_key is null then raise exception 'proof_storage_unavailable'; end if;
 select * into ticket from yakri_private.staff_business_tickets t where t.expires_at>now()
 and t.email_hash=encode(extensions.hmac(verified_email,secret_key,'sha256'),'hex')
 and regexp_replace(t.pharmacy_name,'[[:space:]]','','g')=regexp_replace(btrim(pharmacy_name),'[[:space:]]','','g')
 and regexp_replace(t.address,'[[:space:]]','','g')=regexp_replace(btrim(pharmacy_address),'[[:space:]]','','g')
 and exists(select 1 from public.pharmacies p where p.id=t.pharmacy_id and p.discontinued_at is null)
 order by t.verified_at desc limit 1 for update;
 if ticket.id is null then raise exception 'business_verification_required' using errcode='42501'; end if;
 if credential_kind='business_registration' and regexp_replace(credential_number,'-','','g')<>extensions.pgp_sym_decrypt(ticket.business_ciphertext,secret_key) then raise exception 'business_number_mismatch' using errcode='22023'; end if;
 insert into public.staff_registration_requests(user_id,pharmacy_name,address,credential_kind,credential_last4,business_last4,business_verified_at)
 values(caller,ticket.pharmacy_name,ticket.address,credential_kind,right(regexp_replace(credential_number,'-','','g'),4),ticket.business_last4,ticket.verified_at) returning id into req;
 insert into yakri_private.staff_registration_proofs(request_id,credential_ciphertext,business_ciphertext) values(req,extensions.pgp_sym_encrypt(credential_number,secret_key,'cipher-algo=aes256'),ticket.business_ciphertext);
 delete from yakri_private.staff_business_tickets where id=ticket.id;
end; $$;

create or replace function public.get_staff_account_context() returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb; granted boolean; verified jsonb; secret_key text; email_value text;
begin
 if not exists(select 1 from public.profiles where id=(select auth.uid()) and deleted_at is null) then raise exception 'active_profile_required' using errcode='42501'; end if;
 select exists(select 1 from public.demo_pharmacy_operators where user_id=(select auth.uid()) and revoked_at is null) into granted;
 select to_jsonb(q) into result from(select pharmacy_name,address,credential_kind,credential_last4,business_last4,business_verified_at,status,created_at from public.staff_registration_requests where user_id=(select auth.uid()) order by created_at desc limit 1) q;
 select decrypted_secret into secret_key from vault.decrypted_secrets where name='yakri_staff_proof_key';
 select lower(btrim(email)) into email_value from auth.users where id=(select auth.uid()) and email_confirmed_at is not null;
 select to_jsonb(q) into verified from(select pharmacy_name,address,business_last4,expires_at from yakri_private.staff_business_tickets t where t.expires_at>now() and t.email_hash=encode(extensions.hmac(email_value,secret_key,'sha256'),'hex') order by t.verified_at desc limit 1) q;
 return jsonb_build_object('can_respond',granted,'registration',result,'business_verification',verified);
end; $$;

create extension if not exists pg_cron;
select cron.schedule('yakri-staff-verification-cleanup','*/5 * * * *',
 'delete from yakri_private.staff_business_tickets where expires_at<=now(); delete from yakri_private.staff_business_rate_limits where window_start<now()-interval ''1 day'';');
