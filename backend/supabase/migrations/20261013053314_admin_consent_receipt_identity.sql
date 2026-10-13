-- Keep the owner response unchanged. Only a designated reviewer receives account
-- context; applicant names are sourced from submitted evidence, not editable metadata.
create or replace function public.consent_evidence_list(owner_id uuid, session_id uuid, as_admin boolean default false)
returns jsonb language plpgsql security definer set search_path='' as $$
declare proof_key text;
begin
  perform yakri_private.assert_consent_session(owner_id, session_id);
  if not as_admin then
    return coalesce((select jsonb_agg(to_jsonb(t)) from (
      select c.id,c.user_id,c.document_set_hash,c.method,c.received_at,c.signature_deleted_at
      from yakri_private.consent_receipts c
      where c.user_id=owner_id
      order by c.received_at desc,c.id desc limit 100
    ) t),'[]'::jsonb);
  end if;
  if not exists(select 1 from yakri_private.review_admins a
                where a.user_id=owner_id and a.revoked_at is null) then
    raise exception 'administrator_required' using errcode='42501';
  end if;
  select decrypted_secret into proof_key from vault.decrypted_secrets
    where name='yakri_staff_proof_key';
  return coalesce((select jsonb_agg(to_jsonb(t)) from (
    select c.id,c.user_id,c.document_set_hash,c.method,c.received_at,c.signature_deleted_at,
           u.email as account_email,nullif(btrim(p.display_name),'') as display_name,
           coalesce(project_proof.legal_name,staff_proof.legal_name) as legal_name,
           case
             when exists(select 1 from yakri_private.review_admins a
                         where a.user_id=c.user_id and a.revoked_at is null) then 'admin'
             when exists(select 1 from yakri_private.pharmacist_access a
                         where a.user_id=c.user_id and a.revoked_at is null) then 'pharmacy'
             when exists(select 1 from yakri_private.project_pharmacy_members m
                         join yakri_private.project_pharmacy_links l on l.pharmacy_id=m.pharmacy_id
                         where m.user_id=c.user_id and m.can_receive and l.review_status='approved') then 'pharmacy'
             when exists(select 1 from public.pharmacy_claim_requests q where q.user_id=c.user_id)
                  or exists(select 1 from public.staff_registration_requests s where s.user_id=c.user_id)
               then 'pharmacy_applicant'
             else 'user'
           end as account_type
    from (select * from yakri_private.consent_receipts
          order by received_at desc,id desc limit 100) c
    join auth.users u on u.id=c.user_id
    left join public.profiles p on p.id=c.user_id
    left join lateral (
      select extensions.pgp_sym_decrypt(pr.identity_cipher,proof_key)::jsonb->>'applicant_name' as legal_name
      from public.pharmacy_claim_requests q
      join yakri_private.project_claim_proofs pr on pr.claim_id=q.id
      where q.user_id=c.user_id order by q.created_at desc limit 1
    ) project_proof on true
    left join lateral (
      select extensions.pgp_sym_decrypt(pr.applicant_ciphertext,proof_key) as legal_name
      from public.staff_registration_requests s
      join yakri_private.staff_registration_proofs pr on pr.request_id=s.id
      where s.user_id=c.user_id and pr.applicant_ciphertext is not null
      order by s.created_at desc limit 1
    ) staff_proof on true
    order by c.received_at desc,c.id desc
  ) t),'[]'::jsonb);
end $$;

revoke all on function public.consent_evidence_list(uuid,uuid,boolean)
  from public,anon,authenticated;
grant execute on function public.consent_evidence_list(uuid,uuid,boolean)
  to service_role;
