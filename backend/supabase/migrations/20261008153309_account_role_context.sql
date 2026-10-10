create or replace function public.get_staff_account_context() returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb; granted boolean; verified jsonb; secret_key text; email_value text;
begin
 if not exists(select 1 from public.profiles where id=(select auth.uid()) and deleted_at is null) then raise exception 'active_profile_required' using errcode='42501'; end if;
 select exists(select 1 from public.demo_pharmacy_operators where user_id=(select auth.uid()) and revoked_at is null) or exists(select 1 from yakri_private.pharmacist_access a join public.pharmacies ph on ph.id=a.pharmacy_id where a.user_id=(select auth.uid()) and a.revoked_at is null and ph.discontinued_at is null) into granted;
 select to_jsonb(q) into result from(select pharmacy_name,address,credential_kind,credential_last4,business_last4,business_verified_at,status,created_at,review_note,reviewed_at, exists(select 1 from yakri_private.staff_registration_proofs p where p.request_id=staff_registration_requests.id and p.license_path is not null and p.affiliation_path is not null) as evidence_complete from public.staff_registration_requests where user_id=(select auth.uid()) order by created_at desc limit 1) q;
 select decrypted_secret into secret_key from vault.decrypted_secrets where name='yakri_staff_proof_key';
 select lower(btrim(email)) into email_value from auth.users where id=(select auth.uid()) and email_confirmed_at is not null;
 select to_jsonb(q) into verified from(select pharmacy_name,address,business_last4,expires_at from yakri_private.staff_business_tickets t where t.expires_at>now() and t.email_hash=encode(extensions.hmac(email_value,secret_key,'sha256'),'hex') order by t.verified_at desc limit 1) q;
 return jsonb_build_object('can_respond',granted,'registration',result,'business_verification',verified, 'can_admin',public.is_review_admin(), 'account_role',case when public.is_review_admin() then 'admin' when exists(select 1 from yakri_private.pharmacist_access a where a.user_id=(select auth.uid()) and a.revoked_at is null) then 'pharmacist' when granted then 'project_operator' when result is not null then 'pharmacist_applicant' else 'user' end, 'pharmacy_names',coalesce((select jsonb_agg(ph.display_name) from yakri_private.pharmacist_access a join public.pharmacies ph on ph.id=a.pharmacy_id where a.user_id=(select auth.uid()) and a.revoked_at is null and ph.discontinued_at is null),'[]'::jsonb));
end; $$;


