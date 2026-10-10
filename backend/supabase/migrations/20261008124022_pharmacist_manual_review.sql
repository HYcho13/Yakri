create table yakri_private.review_admins (
 user_id uuid primary key references auth.users(id) on delete cascade,
 granted_at timestamptz not null default now(), revoked_at timestamptz
);
create table yakri_private.pharmacist_access (
 user_id uuid primary key references auth.users(id) on delete cascade,
 pharmacy_id uuid not null references public.pharmacies(id),
 request_id uuid not null references public.staff_registration_requests(id) on delete cascade,
 approved_at timestamptz not null default now(), revoked_at timestamptz
);
create table yakri_private.staff_review_events (
 id uuid primary key default gen_random_uuid(), request_id uuid references public.staff_registration_requests(id) on delete cascade,
 reviewer_id uuid references auth.users(id) on delete set null,
 action text not null, note text, created_at timestamptz not null default now()
);
alter table yakri_private.review_admins enable row level security;
alter table yakri_private.pharmacist_access enable row level security;
alter table yakri_private.staff_review_events enable row level security;
revoke all on yakri_private.review_admins,yakri_private.pharmacist_access,yakri_private.staff_review_events from public,anon,authenticated;
alter table public.staff_registration_requests add column pharmacy_id uuid references public.pharmacies(id), add column review_version integer not null default 0, add column review_note text;
alter table yakri_private.staff_registration_proofs add column applicant_ciphertext bytea, add column license_path text, add column affiliation_path text;

create function public.is_review_admin() returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from yakri_private.review_admins a join public.profiles p on p.id=a.user_id where a.user_id=(select auth.uid()) and a.revoked_at is null and p.deleted_at is null)
$$;
revoke all on function public.is_review_admin() from public,anon;
grant execute on function public.is_review_admin() to authenticated;
create function public.can_handle_pharmacy(target uuid) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.deleted_at is null) and (
 exists(select 1 from public.demo_pharmacy_operators o where o.user_id=(select auth.uid()) and o.revoked_at is null)
 or exists(select 1 from yakri_private.pharmacist_access a join public.pharmacies ph on ph.id=a.pharmacy_id where a.user_id=(select auth.uid()) and a.revoked_at is null and a.pharmacy_id=target and ph.discontinued_at is null))
$$;
revoke all on function public.can_handle_pharmacy(uuid) from public,anon,authenticated;

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values('staff-evidence','staff-evidence',false,5242880,array['image/jpeg','image/png','application/pdf']);
create function public.can_upload_staff_evidence(path text) returns boolean language sql stable security definer set search_path='' as $$
 select (select auth.uid()) is not null and path ~ ('^'||(select auth.uid())::text||'/[0-9a-f-]{36}-(license|affiliation)\.(jpg|png|pdf)$')
 and exists(select 1 from public.profiles where id=(select auth.uid()) and deleted_at is null)
 and (select count(*) from storage.objects where bucket_id='staff-evidence' and (storage.foldername(name))[1]=(select auth.uid())::text)<10
$$;
revoke all on function public.can_upload_staff_evidence(text) from public,anon;
grant execute on function public.can_upload_staff_evidence(text) to authenticated;
create policy staff_evidence_insert on storage.objects for insert to authenticated with check(bucket_id='staff-evidence' and public.can_upload_staff_evidence(name));
create policy staff_evidence_read on storage.objects for select to authenticated using(bucket_id='staff-evidence' and ((storage.foldername(name))[1]=(select auth.uid())::text or public.is_review_admin()));
create function public.staff_evidence_unattached(path text) returns boolean language sql stable security definer set search_path='' as $$
 select not exists(select 1 from yakri_private.staff_registration_proofs where license_path=path or affiliation_path=path)
$$;
revoke all on function public.staff_evidence_unattached(text) from public,anon;
grant execute on function public.staff_evidence_unattached(text) to authenticated;
create policy staff_evidence_delete_orphan on storage.objects for delete to authenticated using(bucket_id='staff-evidence' and (storage.foldername(name))[1]=(select auth.uid())::text and public.staff_evidence_unattached(name));

-- Keep the old business verifier as an internal primitive. Clients must submit both evidence files.
revoke execute on function public.submit_staff_registration(text,text,text,text,boolean) from authenticated;
create function public.submit_pharmacist_application(pharmacy_name text,pharmacy_address text,applicant_name text,license_number text,license_object text,affiliation_object text,accepted_collection_consent boolean) returns void
language plpgsql security definer set search_path='' as $$
declare caller uuid:=(select auth.uid()); req uuid; pid uuid; key text;
begin
 if caller is null then raise exception 'active_profile_required' using errcode='42501'; end if;
 if applicant_name is null or length(btrim(applicant_name)) not between 2 and 80 or license_object is null or affiliation_object is null or license_object=affiliation_object then raise exception 'evidence_required' using errcode='22023'; end if;
 if license_object !~ ('^'||caller::text||'/[0-9a-f-]{36}-license\.(jpg|png|pdf)$') or affiliation_object !~ ('^'||caller::text||'/[0-9a-f-]{36}-affiliation\.(jpg|png|pdf)$') then raise exception 'invalid_evidence_owner' using errcode='42501'; end if;
 if (select count(*) from storage.objects where bucket_id='staff-evidence' and name in (license_object,affiliation_object))<>2 then raise exception 'evidence_required' using errcode='22023'; end if;
 select public.match_staff_business_pharmacy(pharmacy_name,pharmacy_address) into pid;
 perform public.submit_staff_registration(pharmacy_name,pharmacy_address,'pharmacist_license',license_number,accepted_collection_consent);
 select id into req from public.staff_registration_requests where user_id=caller and status='pending';
 update public.staff_registration_requests set pharmacy_id=pid,review_note=null where id=req;
 select decrypted_secret into key from vault.decrypted_secrets where name='yakri_staff_proof_key';
 update yakri_private.staff_registration_proofs set applicant_ciphertext=extensions.pgp_sym_encrypt(btrim(applicant_name),key,'cipher-algo=aes256'),license_path=license_object,affiliation_path=affiliation_object where request_id=req;
end; $$;
revoke all on function public.submit_pharmacist_application(text,text,text,text,text,text,boolean) from public,anon;
grant execute on function public.submit_pharmacist_application(text,text,text,text,text,text,boolean) to authenticated;

create function public.list_staff_reviews() returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb;
begin
 if not public.is_review_admin() then raise exception 'admin_required' using errcode='42501'; end if;
 select coalesce(jsonb_agg(to_jsonb(q) order by q.created_at desc),'[]') into result from(
 select r.id,r.pharmacy_name,r.address,r.credential_kind,r.credential_last4,r.business_last4,r.business_verified_at,r.status,r.created_at,r.reviewed_at,r.review_version,r.review_note,
 (p.license_path is not null and p.affiliation_path is not null and p.applicant_ciphertext is not null) as evidence_complete
 from public.staff_registration_requests r left join yakri_private.staff_registration_proofs p on p.request_id=r.id order by r.created_at desc limit 100) q;
 return result;
end; $$;
create function public.read_staff_review_proof(target_request uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare key text; result jsonb;
begin
 if not public.is_review_admin() then raise exception 'admin_required' using errcode='42501'; end if;
 select decrypted_secret into key from vault.decrypted_secrets where name='yakri_staff_proof_key';
 select jsonb_build_object('applicant_name',extensions.pgp_sym_decrypt(applicant_ciphertext,key),'license_number',extensions.pgp_sym_decrypt(credential_ciphertext,key),'license_path',license_path,'affiliation_path',affiliation_path) into result from yakri_private.staff_registration_proofs where request_id=target_request;
 if result is null then raise exception 'request_not_found'; end if;
 insert into yakri_private.staff_review_events(request_id,reviewer_id,action) values(target_request,(select auth.uid()),'proof_viewed');
 return result;
end; $$;
create function public.review_staff_application(target_request uuid,expected_version integer,decision text,review_note text,license_verified boolean,identity_verified boolean,affiliation_verified boolean) returns void language plpgsql security definer set search_path='' as $$
declare r public.staff_registration_requests; p yakri_private.staff_registration_proofs;
begin
 if not public.is_review_admin() then raise exception 'admin_required' using errcode='42501'; end if;
 select * into r from public.staff_registration_requests where id=target_request for update;
 if r.id is null or r.user_id=(select auth.uid()) then raise exception 'cannot_review_self_or_missing' using errcode='42501'; end if;
 if expected_version is distinct from r.review_version then raise exception 'review_conflict' using errcode='40001'; end if;
 if decision is null or decision not in ('approve','reject','revoke') or review_note is null or length(btrim(review_note)) not between 5 and 500 then raise exception 'review_note_required' using errcode='22023'; end if;
 if (decision in ('approve','reject') and r.status<>'pending') or (decision='revoke' and r.status<>'approved') then raise exception 'review_conflict' using errcode='40001'; end if;
 if decision='approve' then
 select * into p from yakri_private.staff_registration_proofs where request_id=r.id;
 if license_verified is distinct from true or identity_verified is distinct from true or affiliation_verified is distinct from true or r.credential_kind<>'pharmacist_license' or r.business_verified_at is null or r.pharmacy_id is null or p.license_path is null or p.affiliation_path is null or p.applicant_ciphertext is null or not exists(select 1 from auth.users u join public.profiles pr on pr.id=u.id where u.id=r.user_id and u.email_confirmed_at is not null and pr.deleted_at is null) or not exists(select 1 from public.pharmacies where id=r.pharmacy_id and discontinued_at is null) then raise exception 'verification_incomplete' using errcode='22023'; end if;
 if (select count(*) from storage.objects where bucket_id='staff-evidence' and name in(p.license_path,p.affiliation_path))<>2 then raise exception 'evidence_required' using errcode='22023'; end if;
 insert into yakri_private.pharmacist_access(user_id,pharmacy_id,request_id) values(r.user_id,r.pharmacy_id,r.id) on conflict(user_id) do update set pharmacy_id=excluded.pharmacy_id,request_id=excluded.request_id,approved_at=now(),revoked_at=null;
 else
 update yakri_private.pharmacist_access set revoked_at=now() where request_id=r.id;
 end if;
 update public.staff_registration_requests set status=case decision when 'approve' then 'approved' when 'reject' then 'rejected' else 'withdrawn' end,review_note=btrim(review_staff_application.review_note),reviewed_at=now(),review_version=review_version+1 where id=r.id;
 insert into yakri_private.staff_review_events(request_id,reviewer_id,action,note) values(r.id,(select auth.uid()),decision,btrim(review_note));
end; $$;
revoke all on function public.list_staff_reviews(),public.read_staff_review_proof(uuid),public.review_staff_application(uuid,integer,text,text,boolean,boolean,boolean) from public,anon;
grant execute on function public.list_staff_reviews(),public.read_staff_review_proof(uuid),public.review_staff_application(uuid,integer,text,text,boolean,boolean,boolean) to authenticated;

create or replace function public.get_staff_account_context() returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb; granted boolean; verified jsonb; secret_key text; email_value text;
begin
 if not exists(select 1 from public.profiles where id=(select auth.uid()) and deleted_at is null) then raise exception 'active_profile_required' using errcode='42501'; end if;
 select exists(select 1 from public.demo_pharmacy_operators where user_id=(select auth.uid()) and revoked_at is null) or exists(select 1 from yakri_private.pharmacist_access a join public.pharmacies ph on ph.id=a.pharmacy_id where a.user_id=(select auth.uid()) and a.revoked_at is null and ph.discontinued_at is null) into granted;
 select to_jsonb(q) into result from(select pharmacy_name,address,credential_kind,credential_last4,business_last4,business_verified_at,status,created_at,review_note,reviewed_at, exists(select 1 from yakri_private.staff_registration_proofs p where p.request_id=staff_registration_requests.id and p.license_path is not null and p.affiliation_path is not null) as evidence_complete from public.staff_registration_requests where user_id=(select auth.uid()) order by created_at desc limit 1) q;
 select decrypted_secret into secret_key from vault.decrypted_secrets where name='yakri_staff_proof_key';
 select lower(btrim(email)) into email_value from auth.users where id=(select auth.uid()) and email_confirmed_at is not null;
 select to_jsonb(q) into verified from(select pharmacy_name,address,business_last4,expires_at from yakri_private.staff_business_tickets t where t.expires_at>now() and t.email_hash=encode(extensions.hmac(email_value,secret_key,'sha256'),'hex') order by t.verified_at desc limit 1) q;
 return jsonb_build_object('can_respond',granted,'registration',result,'business_verification',verified);
end; $$;


create or replace function public.require_demo_operator() returns void language plpgsql stable security definer set search_path='' as $$
begin
 if not exists(select 1 from public.demo_pharmacy_operators o join public.profiles p on p.id=o.user_id where o.user_id=(select auth.uid()) and o.revoked_at is null and p.deleted_at is null) and not exists(select 1 from yakri_private.pharmacist_access a join public.profiles p on p.id=a.user_id where a.user_id=(select auth.uid()) and a.revoked_at is null and p.deleted_at is null) then raise exception 'operator_approval_required' using errcode='42501'; end if;
end; $$;
revoke all on function public.require_demo_operator() from public,anon,authenticated;
create or replace function public.list_demo_operator_pharmacies() returns table(pharmacy_id uuid,display_name text,pending_count bigint)
language plpgsql stable security definer set search_path='' as $$
begin perform public.require_demo_operator(); return query select i.pharmacy_id,max(i.pharmacy_name),count(*) filter(where i.status in ('queued','received') and i.expires_at>now()) from public.demo_inquiries i where public.can_handle_pharmacy(i.pharmacy_id) and i.status<>'cancelled' group by i.pharmacy_id order by max(i.created_at) desc limit 100; end; $$;
create or replace function public.list_demo_operator_inquiries(selected_pharmacy_id uuid) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare result jsonb;
begin perform public.require_demo_operator(); if not public.can_handle_pharmacy(selected_pharmacy_id) then raise exception 'pharmacy_access_required' using errcode='42501'; end if; select coalesce(jsonb_agg(to_jsonb(q) order by q.created_at desc),'[]') into result from (select id,pharmacy_name,medicine_items,status,created_at,expires_at,received_at,response_items,responded_at,response_expires_at from public.demo_inquiries where pharmacy_id=selected_pharmacy_id order by created_at desc limit 50) q; return result; end; $$;
create or replace function public.receive_demo_operator_inquiry(target_inquiry_id uuid) returns void
language plpgsql security definer set search_path='' as $$
begin perform public.require_demo_operator(); update public.demo_inquiries set status='received',received_at=coalesce(received_at,now()) where id=target_inquiry_id and public.can_handle_pharmacy(pharmacy_id) and status in ('queued','received') and expires_at>now(); if not found then raise exception 'inactive_inquiry' using errcode='42501'; end if; end; $$;
create or replace function public.respond_demo_inquiry(target_inquiry_id uuid,response_items jsonb) returns void
language plpgsql security definer set search_path='' as $$
declare q public.demo_inquiries; n integer; responses jsonb;
begin
 perform public.require_demo_operator(); select * into q from public.demo_inquiries where id=target_inquiry_id for update;
 if q.id is null or not public.can_handle_pharmacy(q.pharmacy_id) or q.status='cancelled' or q.expires_at<=now() then raise exception 'inactive_inquiry' using errcode='42501'; end if;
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
