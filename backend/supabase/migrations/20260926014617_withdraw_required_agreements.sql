create or replace function public.withdraw_required_agreements()
returns integer
language plpgsql
security invoker
set search_path = ''
as $$
declare
  affected integer;
begin
  if (select auth.uid()) is null then
    raise exception 'authentication_required' using errcode = '28000';
  end if;

  update public.user_agreements
  set withdrawn_at = now()
  where user_id = (select auth.uid())
    and withdrawn_at is null
    and (
      (document_type = 'service_terms' and document_version = '2026-09-17')
      or (document_type = 'privacy_policy' and document_version = '2026-09-25')
    );
  get diagnostics affected = row_count;
  return affected;
end;
$$;

revoke all on function public.withdraw_required_agreements() from public, anon;
grant execute on function public.withdraw_required_agreements() to authenticated;
