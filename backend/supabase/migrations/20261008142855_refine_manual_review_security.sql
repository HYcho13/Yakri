create or replace function public.is_review_admin() returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from yakri_private.review_admins a join public.profiles p on p.id=a.user_id
 join auth.sessions s on s.user_id=a.user_id and s.id::text=auth.jwt()->>'session_id'
 where a.user_id=(select auth.uid()) and a.revoked_at is null and p.deleted_at is null and (s.not_after is null or s.not_after>now()))
$$;
create or replace function public.submit_pharmacist_application(pharmacy_name text,pharmacy_address text,applicant_name text,license_number text,license_object text,affiliation_object text,accepted_collection_consent boolean) returns void
language plpgsql security definer set search_path='' as $$
declare caller uuid:=(select auth.uid()); req uuid; pid uuid; key text;
begin
 if caller is null then raise exception 'active_profile_required' using errcode='42501'; end if;
 if applicant_name is null or length(btrim(applicant_name)) not between 2 and 80 or license_object is null or affiliation_object is null or license_object=affiliation_object then raise exception 'evidence_required' using errcode='22023'; end if;
 if license_object !~ ('^'||caller::text||'/[0-9a-f-]{36}-license\.(jpg|png|pdf)$') or affiliation_object !~ ('^'||caller::text||'/[0-9a-f-]{36}-affiliation\.(jpg|png|pdf)$') then raise exception 'invalid_evidence_owner' using errcode='42501'; end if;
 if (select count(*) from storage.objects where bucket_id='staff-evidence' and name in (license_object,affiliation_object))<>2 then raise exception 'evidence_required' using errcode='22023'; end if;
 select public.match_staff_business_pharmacy(pharmacy_name,pharmacy_address) into pid;
 update public.staff_registration_requests r set business_verified_at=null
 where r.user_id=caller and r.status='pending' and not exists(select 1 from yakri_private.staff_registration_proofs p where p.request_id=r.id and p.license_path is not null and p.affiliation_path is not null);
 perform public.submit_staff_registration(pharmacy_name,pharmacy_address,'pharmacist_license',license_number,accepted_collection_consent);
 select id into req from public.staff_registration_requests where user_id=caller and status='pending';
 update public.staff_registration_requests set pharmacy_id=pid,review_note=null where id=req;
 select decrypted_secret into key from vault.decrypted_secrets where name='yakri_staff_proof_key';
 update yakri_private.staff_registration_proofs set applicant_ciphertext=extensions.pgp_sym_encrypt(btrim(applicant_name),key,'cipher-algo=aes256'),license_path=license_object,affiliation_path=affiliation_object where request_id=req;
end; $$;
drop policy staff_evidence_read on storage.objects;
create policy staff_evidence_read on storage.objects for select to authenticated using(bucket_id='staff-evidence' and
 (public.is_review_admin() or ((storage.foldername(name))[1]=(select auth.uid())::text and exists(select 1 from public.profiles where id=(select auth.uid()) and deleted_at is null))));
