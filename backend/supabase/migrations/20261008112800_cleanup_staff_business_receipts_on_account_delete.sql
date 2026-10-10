create function yakri_private.delete_staff_business_receipts_for_user() returns trigger
language plpgsql security definer set search_path='' as $$
declare secret_key text;
begin
 select decrypted_secret into secret_key from vault.decrypted_secrets where name='yakri_staff_proof_key';
 if secret_key is not null and old.email is not null then
  delete from yakri_private.staff_business_tickets where email_hash=encode(extensions.hmac(lower(btrim(old.email)),secret_key,'sha256'),'hex');
 end if;
 return old;
end; $$;
revoke all on function yakri_private.delete_staff_business_receipts_for_user() from public,anon,authenticated;
create trigger delete_staff_business_receipts before delete on auth.users for each row execute function yakri_private.delete_staff_business_receipts_for_user();
