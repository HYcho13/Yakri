-- Default-off, private notification outbox. No medicine, patient, location or token
-- is stored in jobs or delivery records. FCM credentials are not configured here.
create table yakri_private.staff_push_outbox (
 id uuid primary key default gen_random_uuid(),
 inquiry_id uuid not null unique references public.demo_inquiries(id) on delete cascade,
 pharmacy_id uuid not null references public.pharmacies(id) on delete cascade,
 status text not null default 'pending' check(status in ('pending','leased','done','failed')),
 attempts integer not null default 0 check(attempts between 0 and 5),
 lease_id uuid unique, lease_until timestamptz,
 next_attempt_at timestamptz not null default now(), created_at timestamptz not null default now()
);
create index staff_push_outbox_due on yakri_private.staff_push_outbox(next_attempt_at) where status in ('pending','leased');
create table yakri_private.staff_push_deliveries (
 job_id uuid not null references yakri_private.staff_push_outbox(id) on delete cascade,
 device_id uuid not null references yakri_private.staff_push_devices(id) on delete cascade,
 status text not null check(status in ('leased','retry','sent','skipped','invalid_token')),
 attempts integer not null default 1 check(attempts between 1 and 5),
 lease_id uuid unique, lease_until timestamptz, next_attempt_at timestamptz not null default now(),
 primary key(job_id,device_id)
);
create table yakri_private.staff_push_health (
 singleton boolean primary key default true check(singleton),
 enqueue_failures bigint not null default 0,
 last_enqueue_failure_at timestamptz,
 last_worker_started_at timestamptz
);
insert into yakri_private.staff_push_health(singleton) values(true);
alter table yakri_private.staff_push_outbox enable row level security;
alter table yakri_private.staff_push_deliveries enable row level security;
alter table yakri_private.staff_push_health enable row level security;
revoke all on yakri_private.staff_push_outbox,yakri_private.staff_push_deliveries,yakri_private.staff_push_health from public,anon,authenticated;

create function yakri_private.staff_push_config_valid(flag_count bigint, flag_value text, key_count bigint, key_value text)
returns boolean language sql immutable set search_path='' as $$
 select coalesce(flag_count=1 and flag_value='on' and key_count=1 and length(key_value)>=32, false)
$$;
create function yakri_private.staff_push_is_enabled() returns boolean language sql stable security definer set search_path='' as $$
 select yakri_private.staff_push_config_valid(
  count(*) filter(where name='yakri_staff_push_enabled'),
  min(decrypted_secret) filter(where name='yakri_staff_push_enabled'),
  count(*) filter(where name='yakri_staff_push_token_key'),
  min(decrypted_secret) filter(where name='yakri_staff_push_token_key'))
 from vault.decrypted_secrets where name in ('yakri_staff_push_enabled','yakri_staff_push_token_key')
$$;
create function yakri_private.staff_push_enqueue() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if new.status='queued' and new.expires_at>now() and yakri_private.staff_push_is_enabled() then
  insert into yakri_private.staff_push_outbox(inquiry_id,pharmacy_id) values(new.id,new.pharmacy_id) on conflict(inquiry_id) do nothing;
 end if;
 return new;
exception when others then
 -- A notification subsystem failure must never roll back an inquiry.
 -- Aggregate metric only: no request-bearing SQL warning or identifying data.
 begin
  update yakri_private.staff_push_health set enqueue_failures=enqueue_failures+1,last_enqueue_failure_at=now() where singleton;
 exception when others then null;
 end;
 return new;
end; $$;
create trigger staff_push_enqueue after insert on public.demo_inquiries for each row execute function yakri_private.staff_push_enqueue();

-- A target must still have a live authenticated session and the exact assigned
-- pharmacy permission. Project and non-project paths match the app's boundaries.
create function yakri_private.staff_push_target_allowed(target uuid, pharmacy uuid) returns boolean
language sql stable security definer set search_path='' as $$
 select exists(
  select 1 from yakri_private.staff_push_devices d
  join auth.users u on u.id=d.owner_id
  join auth.sessions s on s.id=d.session_id and s.user_id=d.owner_id
  join public.profiles profile on profile.id=d.owner_id
  join public.pharmacies p on p.id=d.pharmacy_id
  where d.id=target and d.pharmacy_id=pharmacy and profile.deleted_at is null
    and u.email_confirmed_at is not null and (u.banned_until is null or u.banned_until<now())
    and (s.not_after is null or s.not_after>now()) and p.discontinued_at is null
    and case when p.data_source='yakri_project_test' then exists(
      select 1 from yakri_private.project_pharmacy_members m
      join yakri_private.project_pharmacy_links l on l.pharmacy_id=m.pharmacy_id
      join public.demo_pharmacy_operators o on o.user_id=m.user_id
      where m.pharmacy_id=p.id and m.user_id=d.owner_id and m.can_receive
        and l.review_status='approved' and o.revoked_at is null)
    else exists(select 1 from yakri_private.pharmacist_access a
      where a.pharmacy_id=p.id and a.user_id=d.owner_id and a.revoked_at is null) end
 )
$$;
create function yakri_private.staff_push_job_pending(job uuid) returns boolean language sql stable security definer set search_path='' as $$
 select yakri_private.staff_push_is_enabled() and exists(
  select 1 from yakri_private.staff_push_outbox o join public.demo_inquiries i on i.id=o.inquiry_id
  where o.id=job and i.pharmacy_id=o.pharmacy_id and i.status='queued'
    and i.received_at is null and i.responded_at is null and i.expires_at>now())
$$;
create function yakri_private.staff_push_has_lease(job uuid, lease uuid) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from yakri_private.staff_push_outbox o
  where o.id=job and o.status='leased' and o.lease_id=lease and o.lease_until>now())
$$;
revoke all on function yakri_private.staff_push_config_valid(bigint,text,bigint,text),yakri_private.staff_push_is_enabled(),yakri_private.staff_push_enqueue(),
 yakri_private.staff_push_target_allowed(uuid,uuid),yakri_private.staff_push_job_pending(uuid),yakri_private.staff_push_has_lease(uuid,uuid) from public,anon,authenticated;

-- Only a trusted server worker using service_role may claim/read work. Row locks
-- serialize workers; expired leases can be recovered after process failure.
create function public.staff_push_worker_enabled() returns boolean
language sql stable security definer set search_path='' as $$
 select yakri_private.staff_push_is_enabled()
$$;
create function public.staff_push_worker_begin_tick() returns boolean
language plpgsql security definer set search_path='' as $$
begin
 if not yakri_private.staff_push_is_enabled() then return false; end if;
 update yakri_private.staff_push_health set last_worker_started_at=clock_timestamp()
  where singleton and (last_worker_started_at is null or last_worker_started_at<=clock_timestamp()-interval '10 seconds');
 return found;
end; $$;
create function public.staff_push_worker_claim_jobs(max_jobs integer default 20)
returns table(job_id uuid, job_lease uuid) language plpgsql security definer set search_path='' as $$
begin
 if not yakri_private.staff_push_is_enabled() then return; end if;
 if max_jobs is null or max_jobs not between 1 and 50 then raise exception 'invalid_limit' using errcode='22023'; end if;
 update yakri_private.staff_push_outbox o set status='failed',lease_id=null,lease_until=null
  where o.status='leased' and o.lease_until<=now() and o.attempts>=5;
 update yakri_private.staff_push_outbox o set status='done',lease_id=null,lease_until=null
  where (o.status='pending' or (o.status='leased' and o.lease_until<=now()))
   and not yakri_private.staff_push_job_pending(o.id);
 return query with candidates as (
  select o.id from yakri_private.staff_push_outbox o
  where ((o.status='pending' and o.next_attempt_at<=now()) or (o.status='leased' and o.lease_until<=now()))
    and o.attempts<5 and yakri_private.staff_push_job_pending(o.id)
  order by o.created_at for update skip locked limit max_jobs
 ), claimed as (
  update yakri_private.staff_push_outbox o set status='leased',lease_id=gen_random_uuid(),
   lease_until=now()+interval '90 seconds',attempts=o.attempts+1
  from candidates c where o.id=c.id returning o.id,o.lease_id
 ) select claimed.id,claimed.lease_id from claimed;
end; $$;
create function public.staff_push_worker_renew_job(job uuid, lease uuid) returns boolean
language plpgsql security definer set search_path='' as $$
begin
 if not yakri_private.staff_push_job_pending(job) then return false; end if;
 update yakri_private.staff_push_outbox o set lease_until=now()+interval '90 seconds'
  where o.id=job and o.lease_id=lease and o.status='leased' and o.lease_until>now();
 return found;
end; $$;
create function public.staff_push_worker_load_job(job uuid, lease uuid) returns jsonb
language sql stable security definer set search_path='' as $$
 select jsonb_build_object('id',o.id,'pharmacyId',o.pharmacy_id,'inquiryId',o.inquiry_id)
 from yakri_private.staff_push_outbox o where o.id=job and yakri_private.staff_push_has_lease(job,lease)
$$;
create function public.staff_push_worker_pending(job uuid, lease uuid) returns boolean
language sql stable security definer set search_path='' as $$
 select yakri_private.staff_push_has_lease(job,lease) and yakri_private.staff_push_job_pending(job)
$$;
create function public.staff_push_worker_targets(job uuid, lease uuid) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare target_ph uuid; vault_key text; vault_count bigint; result jsonb;
begin
 if not yakri_private.staff_push_has_lease(job,lease) or not yakri_private.staff_push_job_pending(job) then raise exception 'push_lease_unavailable' using errcode='42501'; end if;
 select pharmacy_id into target_ph from yakri_private.staff_push_outbox where id=job;
 select count(*),min(decrypted_secret) into vault_count,vault_key from vault.decrypted_secrets where name='yakri_staff_push_token_key';
 if vault_count<>1 or vault_key is null or length(vault_key)<32 then raise exception 'push_not_configured' using errcode='55000'; end if;
 select coalesce(jsonb_agg(jsonb_build_object('id',d.id,'ownerId',d.owner_id,'provider',d.provider,
   'token',extensions.pgp_sym_decrypt(d.token_cipher,vault_key)) order by d.id),'[]'::jsonb)
 into result from (select * from yakri_private.staff_push_devices device
   where device.pharmacy_id=target_ph and yakri_private.staff_push_target_allowed(device.id,target_ph)
   and not exists(select 1 from yakri_private.staff_push_deliveries delivery
     where delivery.job_id=job and delivery.device_id=device.id and delivery.status in ('sent','skipped','invalid_token'))
   order by device.id limit 101) d;
 return result;
end; $$;
create function public.staff_push_worker_eligible(job uuid, lease uuid, target uuid, owner uuid) returns boolean
language sql stable security definer set search_path='' as $$
 select yakri_private.staff_push_has_lease(job,lease) and yakri_private.staff_push_job_pending(job) and exists(
  select 1 from yakri_private.staff_push_outbox o join yakri_private.staff_push_devices d on d.id=target
  where o.id=job and d.owner_id=owner and yakri_private.staff_push_target_allowed(d.id,o.pharmacy_id))
$$;
create function public.staff_push_worker_claim_delivery(job uuid, lease uuid, target uuid) returns uuid
language plpgsql security definer set search_path='' as $$
declare ph uuid; result uuid;
begin
 if not yakri_private.staff_push_has_lease(job,lease) or not yakri_private.staff_push_job_pending(job) then return null; end if;
 select pharmacy_id into ph from yakri_private.staff_push_outbox where id=job;
 if not yakri_private.staff_push_target_allowed(target,ph) then return null; end if;
 insert into yakri_private.staff_push_deliveries(job_id,device_id,status,lease_id,lease_until)
  values(job,target,'leased',gen_random_uuid(),now()+interval '75 seconds')
 on conflict(job_id,device_id) do update set status='leased',lease_id=gen_random_uuid(),lease_until=now()+interval '75 seconds',attempts=staff_push_deliveries.attempts+1
 where staff_push_deliveries.attempts<5 and ((staff_push_deliveries.status='retry' and staff_push_deliveries.next_attempt_at<=now())
  or (staff_push_deliveries.status='leased' and staff_push_deliveries.lease_until<=now()))
 returning lease_id into result;
 return result;
end; $$;
create function public.staff_push_worker_finish_delivery(job uuid, lease uuid, delivery_lease uuid, outcome text) returns void
language plpgsql security definer set search_path='' as $$
declare target uuid;
begin
 if outcome not in ('sent','invalid_token','retry','skipped') or not yakri_private.staff_push_has_lease(job,lease) then raise exception 'invalid_push_result' using errcode='42501'; end if;
 update yakri_private.staff_push_deliveries d set status=outcome,lease_id=null,lease_until=null,
  next_attempt_at=case when outcome='retry' then now()+make_interval(secs=>least(300,power(2,d.attempts)::int)) else now() end
  where d.job_id=job and d.lease_id=delivery_lease and d.status='leased' and d.lease_until>now() returning d.device_id into target;
 if target is null then raise exception 'delivery_lease_unavailable' using errcode='42501'; end if;
 if outcome='invalid_token' then delete from yakri_private.staff_push_devices where id=target; end if;
end; $$;
create function public.staff_push_worker_finish_job(job uuid, lease uuid, retry boolean) returns void
language plpgsql security definer set search_path='' as $$
declare delivery_due timestamptz;
begin
 if retry is null or not yakri_private.staff_push_has_lease(job,lease) then raise exception 'push_lease_unavailable' using errcode='42501'; end if;
 -- A worker must not accidentally mark a delivery retry or live lease as complete.
 select min(case when d.status='leased' then d.lease_until else d.next_attempt_at end)
  into delivery_due from yakri_private.staff_push_deliveries d where d.job_id=job and d.status in ('retry','leased');
 if delivery_due is not null then retry:=true; end if;
 if not yakri_private.staff_push_job_pending(job) then retry:=false; end if;
 update yakri_private.staff_push_outbox o set
  status=case when retry and o.attempts>=5 then 'failed' when retry then 'pending' else 'done' end,
  next_attempt_at=case when retry then greatest(now()+make_interval(secs=>least(300,power(2,o.attempts)::int)),coalesce(delivery_due,now())) else now() end,
  lease_id=null,lease_until=null where o.id=job;
end; $$;
create function public.staff_push_worker_cleanup() returns integer
language plpgsql security definer set search_path='' as $$
declare n integer;
begin
 delete from yakri_private.staff_push_outbox where created_at<now()-interval '7 days' and status in ('done','failed');
 get diagnostics n = row_count;
 return n;
end; $$;
revoke all on function public.staff_push_worker_enabled(),public.staff_push_worker_begin_tick(),public.staff_push_worker_cleanup(),public.staff_push_worker_claim_jobs(integer),public.staff_push_worker_renew_job(uuid,uuid),public.staff_push_worker_load_job(uuid,uuid),
 public.staff_push_worker_pending(uuid,uuid),public.staff_push_worker_targets(uuid,uuid),
 public.staff_push_worker_eligible(uuid,uuid,uuid,uuid),public.staff_push_worker_claim_delivery(uuid,uuid,uuid),
 public.staff_push_worker_finish_delivery(uuid,uuid,uuid,text),public.staff_push_worker_finish_job(uuid,uuid,boolean)
 from public,anon,authenticated;
grant execute on function public.staff_push_worker_enabled(),public.staff_push_worker_begin_tick(),public.staff_push_worker_cleanup(),public.staff_push_worker_claim_jobs(integer),public.staff_push_worker_renew_job(uuid,uuid),public.staff_push_worker_load_job(uuid,uuid),
 public.staff_push_worker_pending(uuid,uuid),public.staff_push_worker_targets(uuid,uuid),
 public.staff_push_worker_eligible(uuid,uuid,uuid,uuid),public.staff_push_worker_claim_delivery(uuid,uuid,uuid),
 public.staff_push_worker_finish_delivery(uuid,uuid,uuid,text),public.staff_push_worker_finish_job(uuid,uuid,boolean)
 to service_role;
