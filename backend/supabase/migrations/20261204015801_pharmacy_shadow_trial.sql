create table yakri_private.inventory_shadow_settings (
  pharmacy_id uuid primary key references public.pharmacies(id) on delete cascade,
  enabled boolean not null default false,
  updated_at timestamptz not null default now()
);

create table yakri_private.inventory_shadow_trials (
  inquiry_id uuid primary key references public.demo_inquiries(id) on delete cascade,
  pharmacy_id uuid not null references public.pharmacies(id) on delete cascade,
  threshold integer not null check (threshold between 1 and 1000),
  outcome text not null check (outcome in (
    'allAtOrAboveThreshold','allZero','notAllowed','missing','unverified','stale','borderline','mixed','tooMany'
  )),
  evaluated_at timestamptz not null
);

create index inventory_shadow_trials_pharmacy_time
  on yakri_private.inventory_shadow_trials(pharmacy_id, evaluated_at desc);
alter table yakri_private.inventory_shadow_settings enable row level security;
alter table yakri_private.inventory_shadow_trials enable row level security;
revoke all on yakri_private.inventory_shadow_settings,yakri_private.inventory_shadow_trials
  from public,anon,authenticated;

create function public.inventory_shadow_status(
  selected_pharmacy_id uuid, enabled_value boolean default null
) returns jsonb language plpgsql security definer set search_path='' as $$
declare result jsonb;
begin
  perform public.require_demo_operator();
  perform public.inventory_access(selected_pharmacy_id);
  if not public.can_handle_pharmacy(selected_pharmacy_id) then
    raise exception 'pharmacy_access_required' using errcode='42501';
  end if;

  if enabled_value is not null then
    insert into yakri_private.inventory_shadow_settings(pharmacy_id, enabled)
    values(selected_pharmacy_id, enabled_value)
    on conflict(pharmacy_id) do update
      set enabled=excluded.enabled, updated_at=now();
  end if;

  with samples as (
    select case t.outcome
      when 'allAtOrAboveThreshold' then 'available'
      when 'allZero' then 'unavailable'
    end as expected,
    case when q.status='responded' and q.response_origin='staff_manual'
      and q.responded_at>=t.evaluated_at
      and jsonb_typeof(q.response_items)='array'
      and jsonb_array_length(q.response_items)>0
      and jsonb_array_length(q.response_items)=jsonb_array_length(q.medicine_items)
      then q.response_items end as responses
    from yakri_private.inventory_shadow_trials t
    join public.demo_inquiries q on q.id=t.inquiry_id
    where t.pharmacy_id=selected_pharmacy_id and q.pharmacy_id=selected_pharmacy_id
      and t.evaluated_at>=now()-interval '7 days'
  )
  select jsonb_build_object(
    'enabled', coalesce((select s.enabled from yakri_private.inventory_shadow_settings s
                        where s.pharmacy_id=selected_pharmacy_id),false),
    'trials',count(*),
    'compared',count(*) filter(where expected is not null and responses is not null),
    'matches',count(*) filter(where expected is not null and responses is not null and not exists (
      select 1 from pg_catalog.jsonb_array_elements(responses) r
      where (r->>'status') is distinct from expected
    ))
  ) into result from samples;
  return result;
end;
$$;

create function public.inventory_shadow_trial(
  selected_pharmacy_id uuid, target_inquiry_id uuid, allowed_positions integer[], threshold integer
) returns jsonb language plpgsql security definer set search_path='' as $$
declare
  q public.demo_inquiries;
  size integer;
  checked_at timestamptz;
  decision text;
  mode_enabled boolean;
begin
  perform public.require_demo_operator();
  perform public.inventory_access(selected_pharmacy_id);
  if not public.can_handle_pharmacy(selected_pharmacy_id) then
    raise exception 'pharmacy_access_required' using errcode='42501';
  end if;
  if allowed_positions is null or pg_catalog.cardinality(allowed_positions)>5
      or threshold is null or threshold not between 1 and 1000 then
    raise exception 'invalid_shadow_trial' using errcode='22023';
  end if;

  select s.enabled into mode_enabled
  from yakri_private.inventory_shadow_settings s
  where s.pharmacy_id=selected_pharmacy_id for share;
  if mode_enabled is distinct from true then
    raise exception 'shadow_disabled' using errcode='42501';
  end if;
  select * into q from public.demo_inquiries
    where id=target_inquiry_id and pharmacy_id=selected_pharmacy_id for update;
  checked_at := pg_catalog.clock_timestamp();
  if q.id is null or q.status not in ('queued','received') or q.expires_at<=checked_at then
    raise exception 'inactive_inquiry' using errcode='42501';
  end if;
  size := pg_catalog.jsonb_array_length(q.medicine_items);
  if size not between 1 and 5 then
    decision := 'tooMany';
  elsif pg_catalog.cardinality(allowed_positions)<>size or exists (
    select 1 from pg_catalog.generate_series(0,size-1) n
    where (n=any(allowed_positions)) is distinct from true
  ) then
    decision := 'notAllowed';
  else
    with stock as (
      select i.product_code, i.quantity, i.as_of, i.source_type
      from pg_catalog.jsonb_array_elements(q.medicine_items) m
      left join yakri_private.pharmacy_inventory i
        on i.pharmacy_id=selected_pharmacy_id
       and i.product_code=m->>'productCode'
       and i.display_name=m->>'displayName'
    )
    select case
      when bool_or(product_code is null) then 'missing'
      when bool_or(source_type<>'csv' or as_of>checked_at) then 'unverified'
      when bool_or(as_of<checked_at-interval '6 hours') then 'stale'
      when bool_or(quantity>0 and quantity<threshold) then 'borderline'
      when bool_and(quantity=0) then 'allZero'
      when bool_and(quantity>=threshold) then 'allAtOrAboveThreshold'
      else 'mixed'
    end into decision from stock;
  end if;

  insert into yakri_private.inventory_shadow_trials as t
    (inquiry_id,pharmacy_id,threshold,outcome,evaluated_at)
  values(q.id,selected_pharmacy_id,threshold,decision,checked_at)
  on conflict(inquiry_id) do update
    set threshold=excluded.threshold,outcome=excluded.outcome,evaluated_at=excluded.evaluated_at;
  return jsonb_build_object('outcome',decision,'evaluatedAt',checked_at);
end;
$$;

revoke all on function public.inventory_shadow_status(uuid,boolean) from public,anon,authenticated;
revoke all on function public.inventory_shadow_trial(uuid,uuid,integer[],integer) from public,anon,authenticated;
grant execute on function public.inventory_shadow_status(uuid,boolean) to authenticated;
grant execute on function public.inventory_shadow_trial(uuid,uuid,integer[],integer) to authenticated;
