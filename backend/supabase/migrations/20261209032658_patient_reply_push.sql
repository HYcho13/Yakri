create table yakri_private.patient_reply_subscriptions (
  id uuid primary key default gen_random_uuid(),
  inquiry_id uuid not null references public.demo_inquiries(id) on delete cascade,
  owner_id uuid not null references auth.users(id) on delete cascade,
  session_id uuid not null references auth.sessions(id) on delete cascade,
  fid_cipher bytea not null,
  activity_cipher bytea,
  expires_at timestamptz not null,
  attempts integer not null default 0,
  retry_at timestamptz,
  lease uuid,
  unique (inquiry_id, session_id)
);
create index patient_reply_due on yakri_private.patient_reply_subscriptions(retry_at)
  where retry_at is not null;
create index patient_reply_expiry on yakri_private.patient_reply_subscriptions(expires_at);
alter table yakri_private.patient_reply_subscriptions enable row level security;
revoke all on yakri_private.patient_reply_subscriptions from public, anon, authenticated;

create function yakri_private.patient_reply_key() returns text
language sql stable security definer set search_path = ''
as $$
  select min(decrypted_secret) from vault.decrypted_secrets
  where name = 'yakri_patient_reply_push_key'
  having count(*) = 1 and length(min(decrypted_secret)) >= 32
    and (select count(*) = 1 and min(decrypted_secret) = 'on' from vault.decrypted_secrets
         where name = 'yakri_patient_reply_push_enabled');
$$;
revoke all on function yakri_private.patient_reply_key() from public, anon, authenticated;

create function public.set_patient_reply_subscription(
  target_inquiry_id uuid, fcm_fid text default null, activity_token text default null
) returns boolean
language plpgsql security definer set search_path = ''
as $$
declare
  caller uuid := auth.uid();
  current_session uuid;
  inquiry_expiry timestamptz;
  encryption_key text;
begin
  select s.id into current_session
  from auth.sessions s join auth.users u on u.id = s.user_id
  join public.profiles p on p.id = u.id
  where s.user_id = caller and p.deleted_at is null and u.email_confirmed_at is not null
    and s.id::text = auth.jwt() ->> 'session_id'
    and (s.not_after is null or s.not_after > now());
  if current_session is null then raise exception 'active_session_required' using errcode = '42501'; end if;

  if fcm_fid is null then
    delete from yakri_private.patient_reply_subscriptions d
    where d.inquiry_id = target_inquiry_id and d.session_id = current_session and d.owner_id = caller;
    return true;
  end if;

  if fcm_fid !~ '^[A-Za-z0-9_-]{22}$'
    or (activity_token is not null and (length(activity_token) not between 32 and 256
      or length(activity_token) % 2 <> 0 or activity_token !~ '^[a-f0-9]+$')) then
    raise exception 'invalid_notification_endpoint' using errcode = '22023';
  end if;
  select q.expires_at into inquiry_expiry
  from public.demo_inquiries q
  where q.id = target_inquiry_id and q.patient_id = caller
    and q.status in ('queued', 'received') and q.expires_at > now()
  for update;
  if inquiry_expiry is null then
    raise exception 'pending_owned_inquiry_required' using errcode = '42501';
  end if;
  encryption_key := yakri_private.patient_reply_key();
  if encryption_key is null then
    raise exception 'patient_reply_push_unavailable' using errcode = 'PT503';
  end if;
  insert into yakri_private.patient_reply_subscriptions
    (inquiry_id, owner_id, session_id, fid_cipher, activity_cipher, expires_at)
  values (target_inquiry_id, caller, current_session,
    extensions.pgp_sym_encrypt(fcm_fid, encryption_key, 'cipher-algo=aes256'),
    extensions.pgp_sym_encrypt(activity_token, encryption_key, 'cipher-algo=aes256'),
    inquiry_expiry + interval '10 minutes')
  on conflict (inquiry_id, session_id) do update
    set fid_cipher = excluded.fid_cipher, activity_cipher = excluded.activity_cipher;
  return true;
end;
$$;

create function yakri_private.patient_reply_enqueue() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if new.status = 'responded' and old.status is distinct from 'responded' then
    update yakri_private.patient_reply_subscriptions d set retry_at = now()
    where d.inquiry_id = new.id and d.expires_at > now();
  end if;
  return new;
end;
$$;

create trigger patient_reply_enqueue after update of status on public.demo_inquiries
for each row when (new.status = 'responded' and old.status is distinct from new.status)
execute function yakri_private.patient_reply_enqueue();

create function public.patient_reply_worker_claim()
returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  encryption_key text := yakri_private.patient_reply_key();
  claimed jsonb;
begin
  if encryption_key is null then return '[]'::jsonb; end if;
  delete from yakri_private.patient_reply_subscriptions where expires_at <= now();
  with due as (
    select d.id, q.response_origin, q.responded_at, q.response_expires_at
    from yakri_private.patient_reply_subscriptions d
    join public.demo_inquiries q on q.id = d.inquiry_id and q.patient_id = d.owner_id
    join auth.sessions s on s.id = d.session_id and s.user_id = d.owner_id
    join public.profiles p on p.id = d.owner_id and p.deleted_at is null
    where d.retry_at <= now() and d.attempts < 5
      and q.status = 'responded' and q.response_expires_at > now()
      and (s.not_after is null or s.not_after > now())
    order by d.retry_at
    limit 8 for update of d skip locked
  ), leased as (
    update yakri_private.patient_reply_subscriptions d
    set lease = gen_random_uuid(), retry_at = now() + interval '2 minutes',
        attempts = attempts + 1
    from due where d.id = due.id
    returning d.id, d.lease, d.fid_cipher, d.activity_cipher,
      due.response_origin, due.responded_at, due.response_expires_at
  )
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', id, 'lease', lease,
    'fid', extensions.pgp_sym_decrypt(fid_cipher, encryption_key),
    'activity_token', extensions.pgp_sym_decrypt(activity_cipher, encryption_key),
    'phase', case when response_origin = 'demo_auto' then 'answered_demo' else 'answered' end,
    'responded_at', responded_at, 'expires_at', response_expires_at
  )), '[]'::jsonb)
  into claimed from leased;
  return claimed;
end;
$$;

create function public.patient_reply_worker_finish(target_id uuid, target_lease uuid, retry boolean)
returns void
language sql security definer set search_path = ''
as $$
  with completed as (
    delete from yakri_private.patient_reply_subscriptions
    where id = target_id and lease = target_lease and (retry is false or attempts >= 5)
  )
  update yakri_private.patient_reply_subscriptions
  set lease = null
  where id = target_id and lease = target_lease and retry is true and attempts < 5;
$$;

revoke all on function yakri_private.patient_reply_enqueue() from public, anon, authenticated;
revoke all on function public.set_patient_reply_subscription(uuid,text,text),
  public.patient_reply_worker_claim(), public.patient_reply_worker_finish(uuid,uuid,boolean)
  from public, anon, authenticated;
grant execute on function public.set_patient_reply_subscription(uuid,text,text) to authenticated;
grant execute on function public.patient_reply_worker_claim(), public.patient_reply_worker_finish(uuid,uuid,boolean)
  to service_role;

create function public.patient_reply_worker_eligible(target_id uuid, target_lease uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select yakri_private.patient_reply_key() is not null and exists (
    select 1
    from yakri_private.patient_reply_subscriptions d
    join auth.sessions s on s.id = d.session_id and s.user_id = d.owner_id
    join public.profiles p on p.id = d.owner_id and p.deleted_at is null
    join public.demo_inquiries q on q.id = d.inquiry_id and q.patient_id = d.owner_id
    where d.id = target_id and d.lease = target_lease and d.expires_at > now()
      and (s.not_after is null or s.not_after > now())
      and q.status = 'responded' and q.response_expires_at > now()
  );
$$;
revoke all on function public.patient_reply_worker_eligible(uuid,uuid) from public, anon, authenticated;
grant execute on function public.patient_reply_worker_eligible(uuid,uuid) to service_role;

create function public.patient_reply_subscription_status(target_inquiry_id uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1
    from yakri_private.patient_reply_subscriptions d
    join auth.sessions s on s.id = d.session_id and s.user_id = d.owner_id
    where d.inquiry_id = target_inquiry_id and d.owner_id = (select auth.uid())
      and s.id::text = auth.jwt() ->> 'session_id'
      and (s.not_after is null or s.not_after > now()) and d.expires_at > now()
  );
$$;
revoke all on function public.patient_reply_subscription_status(uuid) from public, anon, authenticated;
grant execute on function public.patient_reply_subscription_status(uuid) to authenticated;
