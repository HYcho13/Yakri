-- Explicitly opt-in graduation simulation; never writes actual inquiries.
alter table public.demo_inquiries add column response_origin text not null default 'staff_manual'
 check(response_origin in ('staff_manual','demo_auto'));
create table yakri_private.demo_auto_reply_settings (
 singleton boolean primary key default true check(singleton), enabled boolean not null default false
);
insert into yakri_private.demo_auto_reply_settings(singleton) values(true);
create table yakri_private.demo_auto_reply_jobs (
 inquiry_id uuid primary key references public.demo_inquiries(id) on delete cascade,
 due_at timestamptz not null
);
create index demo_auto_reply_due_idx on yakri_private.demo_auto_reply_jobs(due_at);
alter table yakri_private.demo_auto_reply_settings enable row level security;
alter table yakri_private.demo_auto_reply_jobs enable row level security;
revoke all on yakri_private.demo_auto_reply_settings,yakri_private.demo_auto_reply_jobs from public,anon,authenticated;

create function yakri_private.schedule_demo_auto_reply() returns trigger
language plpgsql security definer set search_path='' as $$
begin
 if new.status='queued' and exists(select 1 from yakri_private.demo_auto_reply_settings where singleton and enabled) then
  -- Next one-second worker tick gives a nominal server delay of 5-10 seconds.
  insert into yakri_private.demo_auto_reply_jobs(inquiry_id,due_at)
  values(new.id,clock_timestamp()+make_interval(secs=>5+floor(random()*5)::integer));
 end if;
 return new;
end;$$;
revoke all on function yakri_private.schedule_demo_auto_reply() from public,anon,authenticated;
create trigger schedule_demo_auto_reply after insert on public.demo_inquiries
 for each row execute function yakri_private.schedule_demo_auto_reply();

create function yakri_private.demo_response_origin() returns trigger
language plpgsql set search_path='' as $$
begin
 if new.responded_by is not null then new.response_origin:='staff_manual'; end if;
 return new;
end;$$;
revoke all on function yakri_private.demo_response_origin() from public,anon,authenticated;
create trigger demo_response_origin before update of response_items,responded_by on public.demo_inquiries
 for each row execute function yakri_private.demo_response_origin();

create function yakri_private.process_demo_auto_replies() returns integer
language plpgsql security definer set search_path='' as $$
declare job record; q public.demo_inquiries; responses jsonb; processed integer:=0;
begin
 if not exists(select 1 from yakri_private.demo_auto_reply_settings where singleton and enabled) then return 0; end if;
 for job in select * from yakri_private.demo_auto_reply_jobs where due_at<=clock_timestamp()
 order by due_at limit 100 for update skip locked loop
  select * into q from public.demo_inquiries where id=job.inquiry_id for update;
  if q.id is not null and q.status in ('queued','received') and q.expires_at>clock_timestamp()
   and jsonb_array_length(q.medicine_items) between 1 and 20
   and exists(select 1 from public.profiles where id=q.patient_id and deleted_at is null)
   and exists(select 1 from public.pharmacies where id=q.pharmacy_id and discontinued_at is null)
   and not exists(select 1 from yakri_private.pharmacy_operations where pharmacy_id=q.pharmacy_id and (pause_intake or pause_response)) then
   select jsonb_agg(jsonb_build_object('displayName',item->>'displayName',
    'status',(array['available','consultation_possible','unavailable','checking'])[1+floor(random()*4)::integer]) order by ordinal)
   into responses from jsonb_array_elements(q.medicine_items) with ordinality as t(item,ordinal);
   update public.demo_inquiries set status='responded',received_at=coalesce(received_at,clock_timestamp()),
    response_items=responses,responded_at=clock_timestamp(),response_expires_at=clock_timestamp()+interval '10 minutes',
    responded_by=null,response_origin='demo_auto' where id=q.id;
   processed:=processed+1;
  end if;
  delete from yakri_private.demo_auto_reply_jobs where inquiry_id=job.inquiry_id;
 end loop;
 return processed;
end;$$;
revoke all on function yakri_private.process_demo_auto_replies() from public,anon,authenticated;
grant execute on function yakri_private.process_demo_auto_replies() to service_role;
select cron.schedule('yakri-demo-auto-replies','1 second','select yakri_private.process_demo_auto_replies()');
comment on column public.demo_inquiries.response_origin is 'demo_auto is synthetic graduation simulation; never actual pharmacy inventory.';
