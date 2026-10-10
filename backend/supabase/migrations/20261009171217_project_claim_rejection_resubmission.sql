alter table public.pharmacy_claim_requests add column review_note text,add column review_version integer not null default 0;
alter table yakri_private.project_claim_review_events add column note text;
alter table yakri_private.project_claim_review_events drop constraint project_claim_review_events_action_check;
alter table yakri_private.project_claim_review_events add constraint project_claim_review_events_action_check check(action in('proof_viewed','approved','rejected','resubmitted'));
create function public.admin_review_project_claim(target_claim uuid,expected_version integer,decision text,review_note text,confirm_review boolean) returns void language plpgsql security definer set search_path='' as $$
declare c public.pharmacy_claim_requests;pid uuid;
begin
 if not public.is_review_admin() then raise exception 'admin_required' using errcode='42501';end if;
 select * into c from public.pharmacy_claim_requests where id=target_claim for update;
 if c.id is null or expected_version is distinct from c.review_version or c.status<>'pending' then raise exception 'review_conflict' using errcode='40001';end if;
 if decision='approve' then
  pid:=public.admin_approve_project_pharmacy(target_claim,confirm_review);
  update public.pharmacy_claim_requests set status='approved',reviewed_at=now(),review_note=null,review_version=review_version+1 where id=target_claim;
 elsif decision='reject' then
  if review_note is null or length(btrim(review_note)) not between 5 and 500 then raise exception 'review_note_required' using errcode='22023';end if;
  update public.pharmacy_claim_requests set status='rejected',review_note=btrim(admin_review_project_claim.review_note),reviewed_at=now(),review_version=review_version+1 where id=target_claim;
  update yakri_private.project_pharmacy_links set review_status='revoked' where claim_id=target_claim;
  update yakri_private.project_pharmacy_members set can_send=false,can_receive=false where pharmacy_id in(select pharmacy_id from yakri_private.project_pharmacy_links where claim_id=target_claim);
  insert into yakri_private.project_claim_review_events(claim_id,actor_id,action,note) values(target_claim,auth.uid(),'rejected',btrim(review_note));
 else raise exception 'invalid_review_decision' using errcode='22023';end if;
end; $$;
revoke all on function public.admin_review_project_claim(uuid,integer,text,text,boolean) from public,anon,authenticated;
grant execute on function public.admin_review_project_claim(uuid,integer,text,text,boolean) to authenticated;
-- Future public approval uses the version/state guard above.
revoke execute on function public.admin_approve_project_pharmacy(uuid,boolean) from authenticated;
create function public.read_own_project_claim_application() returns jsonb language plpgsql stable security definer set search_path='' as $$
declare key text;result jsonb;
begin
 if not exists(select 1 from public.profiles where id=auth.uid() and deleted_at is null) then raise exception 'active_profile_required' using errcode='42501';end if;
 select decrypted_secret into key from vault.decrypted_secrets where name='yakri_staff_proof_key';
 select jsonb_build_object('pharmacy_name',c.pharmacy_name,'address',c.address,'note',c.note,'status',c.status,'review_note',c.review_note,'review_version',c.review_version,'license_path',p.license_path,'affiliation_path',p.affiliation_path)||coalesce(extensions.pgp_sym_decrypt(p.identity_cipher,key)::jsonb,'{}') into result
 from public.pharmacy_claim_requests c left join yakri_private.project_claim_proofs p on p.claim_id=c.id where c.user_id=auth.uid() order by c.created_at desc limit 1;
 return result;
end; $$;
revoke all on function public.read_own_project_claim_application() from public,anon,authenticated;
grant execute on function public.read_own_project_claim_application() to authenticated;
create or replace function public.own_pending_project_claim() returns jsonb language sql stable security definer set search_path='' as $$
 select to_jsonb(q) from(select c.pharmacy_name,c.address,c.status,c.created_at,c.review_note,c.review_version,exists(select 1 from yakri_private.project_claim_proofs p where p.claim_id=c.id) as proof_complete,exists(select 1 from yakri_private.project_pharmacy_links l where l.claim_id=c.id and l.review_status='approved') as project_approved from public.pharmacy_claim_requests c join public.profiles u on u.id=c.user_id where c.user_id=auth.uid() and u.deleted_at is null order by c.created_at desc limit 1)q
$$;

create or replace function public.submit_project_claim_application(pharmacy_name text,pharmacy_address text,applicant_name text,contact_phone text,business_number text,license_number text,license_object text,affiliation_object text,accepted_collection_consent boolean,birth_date date default null,accepted_birth_consent boolean default false,application_note text default '') returns uuid
language plpgsql security definer set search_path='' as $$
declare caller uuid:=auth.uid(); cid uuid; key text; identity jsonb;
begin
 perform 1 from public.profiles where id=caller and deleted_at is null for update;
 if not found then raise exception 'active_profile_required' using errcode='42501';end if;
 if accepted_collection_consent is distinct from true then raise exception 'collection_consent_required' using errcode='22023';end if;
 if applicant_name is null or length(btrim(applicant_name)) not between 2 and 80 or contact_phone is null or contact_phone !~ '^0[0-9]{8,10}$' or business_number is null or business_number !~ '^[0-9]{10}$' or license_number is null or license_number !~ '^[0-9]{4,12}$' then raise exception 'invalid_applicant_information' using errcode='22023';end if;
 if pharmacy_name is null or length(btrim(pharmacy_name)) not between 1 and 120 or pharmacy_address is null or length(btrim(pharmacy_address)) not between 1 and 300 or length(coalesce(application_note,''))>500 then raise exception 'invalid_pharmacy_information' using errcode='22023';end if;
 if birth_date is not null and (accepted_birth_consent is distinct from true or birth_date>current_date or birth_date<date '1900-01-01') then raise exception 'invalid_birth_or_consent' using errcode='22023';end if;
 if license_object is null or affiliation_object is null or license_object=affiliation_object or license_object !~ ('^'||caller::text||'/[0-9a-f-]{36}-license\.(jpg|png|pdf)$') or affiliation_object !~ ('^'||caller::text||'/[0-9a-f-]{36}-affiliation\.(jpg|png|pdf)$') then raise exception 'invalid_evidence_owner' using errcode='42501';end if;
 if (select count(*) from storage.objects where bucket_id='staff-evidence' and name in(license_object,affiliation_object))<>2 then raise exception 'evidence_required' using errcode='22023';end if;
 select id into cid from public.pharmacy_claim_requests where user_id=caller and status in('pending','rejected') order by created_at desc limit 1 for update;
 if cid is not null and exists(select 1 from yakri_private.project_pharmacy_links where claim_id=cid and review_status='approved') and exists(select 1 from yakri_private.project_claim_proofs where claim_id=cid) then raise exception 'approved_claim_cannot_be_replaced' using errcode='42501';end if;
 if cid is null then
  insert into public.pharmacy_claim_requests(user_id,pharmacy_name,address,note) values(caller,btrim(pharmacy_name),btrim(pharmacy_address),nullif(btrim(application_note),'')) returning id into cid;
 else update public.pharmacy_claim_requests set status='pending',review_version=review_version+1,pharmacy_name=btrim(submit_project_claim_application.pharmacy_name),address=btrim(pharmacy_address),phone_number=null,note=nullif(btrim(application_note),'') where id=cid;end if;
 select decrypted_secret into key from vault.decrypted_secrets where name='yakri_staff_proof_key';
 identity:=jsonb_build_object('applicant_name',btrim(applicant_name),'contact_phone',contact_phone,'business_number',business_number,'license_number',license_number,'birth_date',birth_date);
 insert into yakri_private.project_claim_proofs(claim_id,identity_cipher,license_path,affiliation_path,birth_consent_at)
 values(cid,extensions.pgp_sym_encrypt(identity::text,key,'cipher-algo=aes256'),license_object,affiliation_object,case when birth_date is not null then now() end)
 on conflict(claim_id) do update set identity_cipher=excluded.identity_cipher,license_path=excluded.license_path,affiliation_path=excluded.affiliation_path,collection_consent_at=now(),birth_consent_at=excluded.birth_consent_at,updated_at=now();
 update yakri_private.project_pharmacy_links set review_status='pending',approved_by=null,approved_at=null where claim_id=cid;
 insert into yakri_private.project_claim_review_events(claim_id,actor_id,action) values(cid,caller,'resubmitted');
 return cid;
end; $$;

create or replace function public.admin_project_claims() returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 if not public.is_review_admin() then raise exception 'admin_required' using errcode='42501';end if;
 return(select coalesce(jsonb_agg(to_jsonb(q)),'[]') from(
 select c.id,c.pharmacy_name,c.created_at,c.address,c.note,c.status as claim_status,c.review_note,c.review_version,
 case when l.review_status='approved' and ph.discontinued_at is null then l.pharmacy_id else null end as pharmacy_id,
 coalesce(l.review_status,'pending') as project_status,l.approved_at,exists(select 1 from yakri_private.project_claim_proofs p where p.claim_id=c.id) as proof_complete
 from public.pharmacy_claim_requests c left join yakri_private.project_pharmacy_links l on l.claim_id=c.id left join public.pharmacies ph on ph.id=l.pharmacy_id order by c.created_at desc limit 100)q);
end; $$;
