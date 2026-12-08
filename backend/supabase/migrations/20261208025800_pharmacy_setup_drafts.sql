-- Shared setup drafts do not change the directory or operational settings.
create table yakri_private.pharmacy_setup_drafts (
  pharmacy_id uuid primary key references public.pharmacies(id),
  address text not null check (length(address) <= 240),
  phone text not null check (length(phone) <= 24),
  hours text not null check (length(hours) <= 240),
  inventory_source text not null check (inventory_source in ('csv', 'pending')),
  version integer not null check (version > 0),
  updated_at timestamptz not null,
  updated_by uuid not null
);
alter table yakri_private.pharmacy_setup_drafts enable row level security;
revoke all on yakri_private.pharmacy_setup_drafts from public, anon, authenticated;

create function public.pharmacy_setup_draft(
  selected_pharmacy_id uuid,
  expected_version integer default null,
  draft jsonb default null
) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := auth.uid();
  directory public.pharmacies%rowtype;
  saved yakri_private.pharmacy_setup_drafts%rowtype;
  clean_address text;
  clean_phone text;
  clean_hours text;
  requested_source text;
  inventory_count bigint;
begin
  if actor is null or not (coalesce(public.is_review_admin(), false)
    or coalesce(yakri_private.inventory_allowed(selected_pharmacy_id), false)) then
    raise exception 'pharmacy_setup_scope_required' using errcode = '42501';
  end if;

  select p.* into directory from public.pharmacies p
    where p.id = selected_pharmacy_id and p.discontinued_at is null;
  if not found then
    raise exception 'active_pharmacy_required' using errcode = '22023';
  end if;

  if draft is not null then
    if expected_version is null or expected_version < 0
      or jsonb_typeof(draft) is distinct from 'object' then
      raise exception 'invalid_setup_draft' using errcode = '22023';
    end if;
    if draft - array['address', 'phone', 'hours', 'inventory_source']::text[] <> '{}'::jsonb
      or jsonb_typeof(draft->'address') is distinct from 'string'
      or jsonb_typeof(draft->'phone') is distinct from 'string'
      or jsonb_typeof(draft->'hours') is distinct from 'string'
      or jsonb_typeof(draft->'inventory_source') is distinct from 'string' then
      raise exception 'invalid_setup_fields' using errcode = '22023';
    end if;
    clean_address := btrim(draft->>'address');
    clean_phone := btrim(draft->>'phone');
    clean_hours := btrim(draft->>'hours');
    requested_source := draft->>'inventory_source';
    if length(clean_address) > 240 or length(clean_hours) > 240
      or length(clean_phone) > 24 or clean_phone !~ '^[0-9+() -]*$'
      or requested_source not in ('csv', 'pending') then
      raise exception 'invalid_setup_values' using errcode = '22023';
    end if;

    if expected_version = 0 then
      insert into yakri_private.pharmacy_setup_drafts(
        pharmacy_id, address, phone, hours, inventory_source, version, updated_at, updated_by
      ) values (
        selected_pharmacy_id, clean_address, clean_phone, clean_hours, requested_source, 1, now(), actor
      ) on conflict (pharmacy_id) do nothing
      returning * into saved;
    else
      update yakri_private.pharmacy_setup_drafts d
        set address = clean_address, phone = clean_phone, hours = clean_hours,
            inventory_source = requested_source, version = d.version + 1, updated_at = now(), updated_by = actor
        where d.pharmacy_id = selected_pharmacy_id and d.version = expected_version
        returning d.* into saved;
    end if;
    if not found then
      raise exception 'setup_draft_changed' using errcode = 'PT409';
    end if;
  else
    select d.* into saved from yakri_private.pharmacy_setup_drafts d
      where d.pharmacy_id = selected_pharmacy_id;
  end if;

  select count(*) into inventory_count from yakri_private.pharmacy_inventory i
    where i.pharmacy_id = selected_pharmacy_id and i.source_type = 'csv';

  return jsonb_build_object(
    'pharmacy_name', directory.display_name,
    'address', coalesce(saved.address, left(coalesce(directory.address, ''), 240)),
    'phone', coalesce(saved.phone, left(regexp_replace(coalesce(directory.phone_number, ''), '[^0-9+() -]', '', 'g'), 24)),
    'hours', coalesce(saved.hours, ''),
    'inventory_source', coalesce(saved.inventory_source, case when inventory_count > 0 then 'csv' else 'pending' end),
    'version', coalesce(saved.version, 0),
    'updated_at', saved.updated_at,
    'inventory_count', inventory_count
  );
end;
$$;

revoke all on function public.pharmacy_setup_draft(uuid, integer, jsonb)
  from public, anon, authenticated;
grant execute on function public.pharmacy_setup_draft(uuid, integer, jsonb)
  to authenticated;
