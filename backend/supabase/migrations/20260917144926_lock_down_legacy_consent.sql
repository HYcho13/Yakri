create policy legacy_consent_no_client_access
  on private.legacy_consent_records
  as restrictive
  for all
  to anon, authenticated
  using (false)
  with check (false);
