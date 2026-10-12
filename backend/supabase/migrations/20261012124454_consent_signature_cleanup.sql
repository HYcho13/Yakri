-- Recover files left behind by process interruption before receipt finalization.
create extension if not exists pg_net with schema extensions;
-- net is not a Data API schema. Queue only short-lived, purpose-bound HMACs, never Vault keys.
do $$begin
 if not exists(select 1 from vault.secrets where name='consent_evidence_maintenance_key') then
  perform vault.create_secret('consent-maintenance.'||replace(gen_random_uuid()::text,'-','')||replace(gen_random_uuid()::text,'-',''),'consent_evidence_maintenance_key');
 end if;
end $$;
create function public.consent_evidence_maintenance_authorize(worker_token text)
returns boolean language plpgsql security definer set search_path='' as $$
declare stamp text;secret text;expected text;
begin
 if worker_token !~ '^consent-maintenance\.[0-9]{10,12}\.[a-f0-9]{64}$' then return false;end if;
 stamp:=split_part(worker_token,'.',2);
 if abs(extract(epoch from now())-stamp::bigint)>300 then return false;end if;
 select decrypted_secret into secret from vault.decrypted_secrets where name='consent_evidence_maintenance_key';
 if secret is null then return false;end if;
 expected:=encode(extensions.hmac(convert_to('consent-signature-orphan-cleanup:'||stamp,'UTF8'),convert_to(secret,'UTF8'),'sha256'),'hex');
 return split_part(worker_token,'.',3)=expected;
end $$;

create function public.consent_evidence_orphan_paths()
returns jsonb language sql security definer set search_path='' as $$
 select coalesce(jsonb_agg(t.name),'[]') from (
 select o.name from storage.objects o where o.bucket_id='consent-signatures' and o.created_at<now()-interval '1 hour'
 and not exists(select 1 from yakri_private.consent_receipts r where r.signature_path=o.name and r.signature_deleted_at is null)
 order by o.created_at limit 100) t
$$;
revoke all on function public.consent_evidence_maintenance_authorize(text),public.consent_evidence_orphan_paths() from public,anon,authenticated;
grant execute on function public.consent_evidence_maintenance_authorize(text),public.consent_evidence_orphan_paths() to service_role;
create function yakri_private.queue_consent_cleanup()
returns bigint language plpgsql security definer set search_path='' as $$
declare endpoint text;token text;stamp text;secret text;
begin
 select decrypted_secret into endpoint from vault.decrypted_secrets where name='consent_evidence_maintenance_url';
 if endpoint is null then return null;end if;
 if endpoint !~ '^https://[a-z0-9]+\.supabase\.co/functions/v1/consent-evidence$' then raise exception 'Invalid maintenance endpoint';end if;
 select decrypted_secret into secret from vault.decrypted_secrets where name='consent_evidence_maintenance_key';
 stamp:=floor(extract(epoch from now()))::bigint::text;
 token:='consent-maintenance.'||stamp||'.'||encode(extensions.hmac(convert_to('consent-signature-orphan-cleanup:'||stamp,'UTF8'),convert_to(secret,'UTF8'),'sha256'),'hex');
 return net.http_post(url:=endpoint,headers:=jsonb_build_object('Content-Type','application/json','Authorization','Bearer '||token),body:='{"action":"cleanup"}'::jsonb,timeout_milliseconds:=30000);
end $$;
revoke all on function yakri_private.queue_consent_cleanup() from public,anon,authenticated;
select cron.schedule('yakri-consent-signature-orphans','15 * * * *','select yakri_private.queue_consent_cleanup();');

-- Preserve future withdrawal/re-consent events even for legacy checkbox clients.
create table yakri_private.consent_agreement_events (
 id bigint generated always as identity primary key,
 user_id uuid not null references auth.users(id) on delete cascade,
 document_type text not null,document_version text not null,
 action text not null check(action in ('accepted','withdrawn')),
 source text not null check(source in ('authenticated_client','server')),
 occurred_at timestamptz not null default now()
);
create index consent_agreement_events_owner on yakri_private.consent_agreement_events(user_id,occurred_at);
alter table yakri_private.consent_agreement_events enable row level security;
revoke all on yakri_private.consent_agreement_events from public,anon,authenticated;
create function yakri_private.record_consent_agreement_event()
returns trigger language plpgsql security definer set search_path='' as $$
begin
 if TG_OP='INSERT' or NEW.withdrawn_at is distinct from OLD.withdrawn_at then
  insert into yakri_private.consent_agreement_events(user_id,document_type,document_version,action,source)
  values(NEW.user_id,NEW.document_type,NEW.document_version,case when NEW.withdrawn_at is null then 'accepted' else 'withdrawn' end,
   case when auth.uid()=NEW.user_id then 'authenticated_client' else 'server' end);
 end if;
 return NEW;
end $$;
revoke all on function yakri_private.record_consent_agreement_event() from public,anon,authenticated;
create trigger consent_agreement_event after insert or update of withdrawn_at on public.user_agreements
for each row execute function yakri_private.record_consent_agreement_event();

create or replace function public.consent_evidence_read(viewer_id uuid,session_id uuid,receipt_id uuid,reason text default null,for_delete boolean default false)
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
 return to_jsonb(r)||jsonb_build_object('documents',(select d.document_blob::jsonb from yakri_private.consent_document_sets d where d.hash=r.document_set_hash),
 'agreement_events',coalesce((select jsonb_agg(to_jsonb(e)) from(select a.document_type,a.document_version,a.action,a.source,a.occurred_at from yakri_private.consent_agreement_events a where a.user_id=r.user_id order by a.occurred_at,a.id) e),'[]'));
end $$;

