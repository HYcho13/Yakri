-- All evidence is private. Only authenticated Edge handlers use these RPCs.
create table yakri_private.consent_document_sets (
  hash text primary key check(hash ~ '^[a-f0-9]{64}$'),
  document_blob text not null check(octet_length(document_blob) <= 100000),
  created_at timestamptz not null default now(),
  check(hash = encode(sha256(convert_to(document_blob,'UTF8')),'hex'))
);
create table yakri_private.consent_receipts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  request_id uuid not null,
  document_set_hash text not null references yakri_private.consent_document_sets(hash),
  method text not null check(method in ('handwritten','consent_only')),
  signature_path text unique,
  signature_sha256 text check(signature_sha256 ~ '^[a-f0-9]{64}$'),
  signature_deleted_at timestamptz,
  received_at timestamptz not null default now(),
  unique(user_id,request_id),
  check((method='handwritten' and signature_path is not null and signature_sha256 is not null) or
        (method='consent_only' and signature_path is null and signature_sha256 is null))
);
create index consent_receipts_user_time on yakri_private.consent_receipts(user_id,received_at desc);
create table yakri_private.consent_evidence_events (
  id bigint generated always as identity primary key,
  receipt_id uuid not null references yakri_private.consent_receipts(id) on delete cascade,
  actor_id uuid references auth.users(id) on delete set null,
  action text not null check(action in ('created','owner_read','admin_read','signature_deleted')),
  reason text,
  occurred_at timestamptz not null default now()
);
create index consent_evidence_events_receipt on yakri_private.consent_evidence_events(receipt_id);
alter table yakri_private.consent_document_sets enable row level security;
alter table yakri_private.consent_receipts enable row level security;
alter table yakri_private.consent_evidence_events enable row level security;
revoke all on yakri_private.consent_document_sets,yakri_private.consent_receipts,yakri_private.consent_evidence_events from public,anon,authenticated;

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('consent-signatures','consent-signatures',false,131072,array['image/png']);
-- No client Storage policy: even owners obtain bytes only via authenticated API.

create function yakri_private.assert_consent_session(owner_id uuid, session_id uuid)
returns void language plpgsql security definer set search_path='' as $$
begin
 if not exists(select 1 from auth.users u join public.profiles p on p.id=u.id
  join auth.sessions s on s.user_id=u.id where u.id=owner_id and s.id=session_id
  and u.email_confirmed_at is not null and p.deleted_at is null
  and (s.not_after is null or s.not_after>now())) then
  raise exception 'inactive_session' using errcode='28000';
 end if;
end $$;
revoke all on function yakri_private.assert_consent_session(uuid,uuid) from public,anon,authenticated;

create function public.consent_evidence_session(owner_id uuid,session_id uuid)
returns boolean language plpgsql security definer set search_path='' as $$
begin perform yakri_private.assert_consent_session(owner_id,session_id); return true; end $$;

create function public.consent_evidence_save(owner_id uuid,session_id uuid,request_id uuid,
 document_blob text,document_hash text,signature_path text default null,signature_hash text default null)
returns jsonb language plpgsql security definer set search_path='' as $$
declare r yakri_private.consent_receipts; m text:=case when signature_path is null then 'consent_only' else 'handwritten' end;
begin
 perform yakri_private.assert_consent_session(owner_id,session_id);
 perform pg_advisory_xact_lock(hashtextextended(owner_id::text,81));
 if request_id is null or document_hash is null or document_hash<>encode(sha256(convert_to(document_blob,'UTF8')),'hex')
 or jsonb_typeof(document_blob::jsonb)<>'array' or jsonb_array_length(document_blob::jsonb)<>3 then
  raise exception 'invalid_evidence' using errcode='22023';
 end if;
 select * into r from yakri_private.consent_receipts c where c.user_id=owner_id and c.request_id=consent_evidence_save.request_id;
 if found then
  if r.document_set_hash<>document_hash or r.method<>m or r.signature_sha256 is distinct from signature_hash then
   raise exception 'idempotency_mismatch' using errcode='23505';
  end if;
  return to_jsonb(r);
 end if;
 if (select count(*) from yakri_private.consent_receipts c where c.user_id=owner_id and c.received_at>now()-interval '24 hours')>=12 then
  raise exception 'receipt_limit' using errcode='54000';
 end if;
 if signature_path is not null and (signature_hash is null or signature_path !~ ('^'||owner_id::text||'/[a-f0-9-]{36}\.png$')
 or not exists(select 1 from storage.objects o where o.bucket_id='consent-signatures' and o.name=signature_path)) then
  raise exception 'invalid_signature_object' using errcode='22023';
 end if;
 insert into yakri_private.consent_document_sets(hash,document_blob) values(document_hash,document_blob) on conflict do nothing;
 insert into yakri_private.consent_receipts(user_id,request_id,document_set_hash,method,signature_path,signature_sha256)
 values(owner_id,request_id,document_hash,m,signature_path,signature_hash) returning * into r;
 insert into public.user_agreements(user_id,document_type,document_version)
 values(owner_id,'service_terms','2026-09-17'),(owner_id,'privacy_policy','2026-09-25')
 on conflict(user_id,document_type,document_version) do update set withdrawn_at=null;
 insert into yakri_private.consent_evidence_events(receipt_id,actor_id,action) values(r.id,owner_id,'created');
 return to_jsonb(r);
end $$;

create function public.consent_evidence_list(owner_id uuid,session_id uuid,as_admin boolean default false)
returns jsonb language plpgsql security definer set search_path='' as $$
begin
 perform yakri_private.assert_consent_session(owner_id,session_id);
 if as_admin and not exists(select 1 from yakri_private.review_admins a where a.user_id=owner_id and a.revoked_at is null) then
  raise exception 'administrator_required' using errcode='42501';
 end if;
 return coalesce((select jsonb_agg(to_jsonb(t)) from (select c.id,c.user_id,c.document_set_hash,c.method,c.received_at,c.signature_deleted_at
 from yakri_private.consent_receipts c where (as_admin or c.user_id=owner_id) order by c.received_at desc,c.id desc limit 100) t),'[]');
end $$;

create function public.consent_evidence_read(viewer_id uuid,session_id uuid,receipt_id uuid,reason text default null,for_delete boolean default false)
returns jsonb language plpgsql security definer set search_path='' as $$
declare r yakri_private.consent_receipts;
begin
 perform yakri_private.assert_consent_session(viewer_id,session_id);
 select * into r from yakri_private.consent_receipts c where c.id=receipt_id;
 if not found then return null; end if;
 if r.user_id<>viewer_id then
  if for_delete or not exists(select 1 from yakri_private.review_admins a where a.user_id=viewer_id and a.revoked_at is null) then return null; end if;
  if reason is null or length(trim(reason)) not between 5 and 200 then raise exception 'review_reason_required' using errcode='22023'; end if;
 end if;
 if not for_delete then
  insert into yakri_private.consent_evidence_events(receipt_id,actor_id,action,reason)
  values(r.id,viewer_id,case when r.user_id=viewer_id then 'owner_read' else 'admin_read' end,case when r.user_id<>viewer_id then trim(reason) else null end);
 end if;
 return to_jsonb(r)||jsonb_build_object('documents',(select d.document_blob::jsonb from yakri_private.consent_document_sets d where d.hash=r.document_set_hash));
end $$;

create function public.consent_evidence_signature_deleted(owner_id uuid,session_id uuid,receipt_id uuid)
returns void language plpgsql security definer set search_path='' as $$
begin
 perform yakri_private.assert_consent_session(owner_id,session_id);
 update yakri_private.consent_receipts c set signature_deleted_at=now() where c.id=receipt_id and c.user_id=owner_id and c.method='handwritten' and c.signature_deleted_at is null;
 if found then insert into yakri_private.consent_evidence_events(receipt_id,actor_id,action) values(receipt_id,owner_id,'signature_deleted'); end if;
end $$;

revoke all on function public.consent_evidence_session(uuid,uuid),public.consent_evidence_save(uuid,uuid,uuid,text,text,text,text),public.consent_evidence_list(uuid,uuid,boolean),public.consent_evidence_read(uuid,uuid,uuid,text,boolean),public.consent_evidence_signature_deleted(uuid,uuid,uuid) from public,anon,authenticated;
grant execute on function public.consent_evidence_session(uuid,uuid),public.consent_evidence_save(uuid,uuid,uuid,text,text,text,text),public.consent_evidence_list(uuid,uuid,boolean),public.consent_evidence_read(uuid,uuid,uuid,text,boolean),public.consent_evidence_signature_deleted(uuid,uuid,uuid) to service_role;
