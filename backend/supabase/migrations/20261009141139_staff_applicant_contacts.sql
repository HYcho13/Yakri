alter table yakri_private.staff_registration_proofs add column contact_cipher bytea,add column contact_consent_at timestamptz,add column birth_consent_at timestamptz;
create function public.submit_pharmacist_application_v2(pharmacy_name text,pharmacy_address text,applicant_name text,license_number text,license_object text,affiliation_object text,accepted_collection_consent boolean,contact_phone text,birth_date date default null,accepted_birth_consent boolean default false) returns void language plpgsql security definer set search_path='' as $$
declare key text;req uuid;
begin
 if contact_phone is null or contact_phone !~ '^0[0-9]{8,10}$' then raise exception 'invalid_contact_phone' using errcode='22023';end if;
 if birth_date is not null and (accepted_birth_consent is distinct from true or birth_date>current_date or birth_date<date '1900-01-01') then raise exception 'invalid_birth_or_consent' using errcode='22023';end if;
 perform public.submit_pharmacist_application(pharmacy_name,pharmacy_address,applicant_name,license_number,license_object,affiliation_object,accepted_collection_consent);
 select id into req from public.staff_registration_requests where user_id=auth.uid() and status='pending';
 select decrypted_secret into key from vault.decrypted_secrets where name='yakri_staff_proof_key';
 update yakri_private.staff_registration_proofs set contact_cipher=extensions.pgp_sym_encrypt(jsonb_build_object('contact_phone',contact_phone,'birth_date',birth_date)::text,key,'cipher-algo=aes256'),contact_consent_at=now(),birth_consent_at=case when birth_date is not null then now() end where request_id=req;
end; $$;
revoke all on function public.submit_pharmacist_application_v2(text,text,text,text,text,text,boolean,text,date,boolean) from public,anon,authenticated;
grant execute on function public.submit_pharmacist_application_v2(text,text,text,text,text,text,boolean,text,date,boolean) to authenticated;
revoke execute on function public.submit_pharmacist_application(text,text,text,text,text,text,boolean) from authenticated;
create or replace function public.read_staff_review_proof(target_request uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare key text;result jsonb;
begin
 if not public.is_review_admin() then raise exception 'admin_required' using errcode='42501';end if;
 select decrypted_secret into key from vault.decrypted_secrets where name='yakri_staff_proof_key';
 select jsonb_build_object('applicant_name',extensions.pgp_sym_decrypt(p.applicant_ciphertext,key),'license_number',extensions.pgp_sym_decrypt(p.credential_ciphertext,key),'business_number',extensions.pgp_sym_decrypt(p.business_ciphertext,key),'account_email',u.email,'license_path',p.license_path,'affiliation_path',p.affiliation_path)||coalesce(extensions.pgp_sym_decrypt(p.contact_cipher,key)::jsonb,'{}') into result
 from yakri_private.staff_registration_proofs p join public.staff_registration_requests r on r.id=p.request_id join auth.users u on u.id=r.user_id where p.request_id=target_request;
 if result is null then raise exception 'request_not_found';end if;
 insert into yakri_private.staff_review_events(request_id,reviewer_id,action) values(target_request,auth.uid(),'proof_viewed');
 return result;
end; $$;
