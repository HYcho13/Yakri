create or replace function public.submit_staff_registration(pharmacy_name text,pharmacy_address text,credential_kind text,credential_number text,accepted_collection_consent boolean) returns void
language plpgsql security definer set search_path='' as $$
declare caller uuid:=(select auth.uid()); secret_key text; req uuid; verified_email text; ticket yakri_private.staff_business_tickets;
begin
 if caller is null or not exists(select 1 from public.profiles where id=caller and deleted_at is null) then raise exception 'active_profile_required' using errcode='42501'; end if;
 if accepted_collection_consent is distinct from true then raise exception 'proof_collection_consent_required' using errcode='22023'; end if;
 if pharmacy_name is null or length(btrim(submit_staff_registration.pharmacy_name)) not between 1 and 120 or pharmacy_address is null or length(btrim(pharmacy_address)) not between 1 and 300 or credential_kind is null or credential_kind not in ('pharmacist_license','pharmacy_registration','business_registration') or credential_number is null or credential_number !~ '^[0-9][0-9-]{3,29}$' then raise exception 'invalid_registration' using errcode='22023'; end if;
 select lower(btrim(email)) into verified_email from auth.users where id=caller and email_confirmed_at is not null;
 if verified_email is null then raise exception 'confirmed_email_required' using errcode='42501'; end if;
 select decrypted_secret into secret_key from vault.decrypted_secrets where name='yakri_staff_proof_key';
 if secret_key is null then raise exception 'proof_storage_unavailable'; end if;
 select * into ticket from yakri_private.staff_business_tickets t where t.expires_at>now()
 and t.email_hash=encode(extensions.hmac(verified_email,secret_key,'sha256'),'hex')
 and regexp_replace(t.pharmacy_name,'[[:space:]]','','g')=regexp_replace(btrim(submit_staff_registration.pharmacy_name),'[[:space:]]','','g')
 and regexp_replace(t.address,'[[:space:]]','','g')=regexp_replace(btrim(pharmacy_address),'[[:space:]]','','g')
 and exists(select 1 from public.pharmacies p where p.id=t.pharmacy_id and p.discontinued_at is null)
 order by t.verified_at desc limit 1 for update;
 if ticket.id is null then raise exception 'business_verification_required' using errcode='42501'; end if;
 if credential_kind='business_registration' and regexp_replace(credential_number,'-','','g')<>extensions.pgp_sym_decrypt(ticket.business_ciphertext,secret_key) then raise exception 'business_number_mismatch' using errcode='22023'; end if;
 insert into public.staff_registration_requests(user_id,pharmacy_name,address,credential_kind,credential_last4,business_last4,business_verified_at)
 values(caller,ticket.pharmacy_name,ticket.address,credential_kind,right(regexp_replace(credential_number,'-','','g'),4),ticket.business_last4,ticket.verified_at)
 on conflict(user_id) where status='pending' do update set pharmacy_name=excluded.pharmacy_name,address=excluded.address,credential_kind=excluded.credential_kind,credential_last4=excluded.credential_last4,business_last4=excluded.business_last4,business_verified_at=excluded.business_verified_at,collection_consented_at=now()
 where staff_registration_requests.business_verified_at is null returning id into req;
 if req is null then raise exception 'registration_already_pending' using errcode='42501'; end if;
 insert into yakri_private.staff_registration_proofs(request_id,credential_ciphertext,business_ciphertext) values(req,extensions.pgp_sym_encrypt(credential_number,secret_key,'cipher-algo=aes256'),ticket.business_ciphertext) on conflict(request_id) do update set credential_ciphertext=excluded.credential_ciphertext,business_ciphertext=excluded.business_ciphertext;
 delete from yakri_private.staff_business_tickets where id=ticket.id;
end; $$;

