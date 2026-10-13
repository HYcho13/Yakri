alter table yakri_private.consent_evidence_events
  drop constraint consent_evidence_events_action_check;
alter table yakri_private.consent_evidence_events
  add constraint consent_evidence_events_action_check
  check(action in ('created','owner_read','admin_read','admin_list','signature_deleted'));

-- The admin list now contains submitted applicant names. Record the purpose and
-- every receipt whose identity is disclosed in the same transaction as the read.
create function public.consent_evidence_admin_list(owner_id uuid,session_id uuid,reason text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare result jsonb;
begin
  perform yakri_private.assert_consent_session(owner_id,session_id);
  if not exists(select 1 from yakri_private.review_admins a
                where a.user_id=owner_id and a.revoked_at is null) then
    raise exception 'administrator_required' using errcode='42501';
  end if;
  if reason is null or length(btrim(reason)) not between 5 and 200 then
    raise exception 'review_reason_required' using errcode='22023';
  end if;
  result:=public.consent_evidence_list(owner_id,session_id,true);
  insert into yakri_private.consent_evidence_events(receipt_id,actor_id,action,reason)
  select (entry.value->>'id')::uuid,owner_id,'admin_list',btrim(reason)
  from jsonb_array_elements(result) entry;
  return result;
end $$;

revoke all on function public.consent_evidence_admin_list(uuid,uuid,text)
  from public,anon,authenticated;
grant execute on function public.consent_evidence_admin_list(uuid,uuid,text)
  to service_role;
