create table yakri_private.pharmacy_guide_publications (
  pharmacy_id uuid primary key references public.pharmacies(id),
  hours text,
  hours_confirmed_at timestamptz,
  stock_enabled boolean not null default false,
  version integer not null default 1,
  published_by uuid not null,
  check ((hours is null) = (hours_confirmed_at is null))
);

alter table yakri_private.pharmacy_guide_publications enable row level security;
revoke all on yakri_private.pharmacy_guide_publications from public, anon, authenticated;

create function public.pharmacy_guide_publication(
  pharmacy_id uuid,
  expected_version integer default null,
  publish_hours boolean default null,
  publish_stock boolean default null,
  hours_draft_version integer default null
) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  target_id alias for $1;
  saved yakri_private.pharmacy_guide_publications;
  approved_hours text;
begin
  if not yakri_private.inventory_allowed(target_id) or not exists (
    select 1 from public.pharmacies p
    where p.id = target_id and p.data_source is distinct from 'yakri_project_test'
  ) then
    raise exception 'pharmacy_guide_staff_required' using errcode = '42501';
  end if;

  if expected_version is null and publish_hours is null and publish_stock is null then
    select p.* into saved from yakri_private.pharmacy_guide_publications p
    where p.pharmacy_id = target_id;
  else
    if expected_version is null or expected_version < 0
        or publish_hours is null or publish_stock is null then
      raise exception 'pharmacy_guide_invalid_settings' using errcode = '22023';
    end if;

    if publish_hours then
      select nullif(btrim(d.hours), '') into approved_hours
      from yakri_private.pharmacy_setup_drafts d where d.pharmacy_id = target_id and d.version = hours_draft_version;
      if approved_hours is null then
        raise exception 'pharmacy_guide_hours_required' using errcode = '22023';
      end if;
    end if;

    if expected_version = 0 then
      insert into yakri_private.pharmacy_guide_publications
        (pharmacy_id, hours, hours_confirmed_at, stock_enabled, published_by)
      values
        (target_id, approved_hours, case when publish_hours then now() end, publish_stock, auth.uid())
      on conflict on constraint pharmacy_guide_publications_pkey do nothing
      returning * into saved;
    else
      update yakri_private.pharmacy_guide_publications p
      set hours = approved_hours,
          hours_confirmed_at = case when publish_hours then now() end,
          stock_enabled = publish_stock,
          version = p.version + 1,
          published_by = auth.uid()
      where p.pharmacy_id = target_id and p.version = expected_version
      returning * into saved;
    end if;

    if not found then
      raise exception 'pharmacy_guide_publication_changed' using errcode = 'PT409';
    end if;
  end if;

  return jsonb_build_object(
    'hours', saved.hours, 'hours_confirmed_at', saved.hours_confirmed_at,
    'stock_enabled', coalesce(saved.stock_enabled, false), 'version', coalesce(saved.version, 0)
  );
end;
$$;

create function public.pharmacy_guide_lookup(pharmacy_name text, product_code text default null)
returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare
  wanted_code text := nullif(btrim(product_code), '');
begin
  if auth.uid() is null then
    raise exception 'pharmacy_guide_sign_in_required' using errcode = '42501';
  end if;
  if pharmacy_name is null or length(btrim(pharmacy_name)) not between 2 and 100
      or (wanted_code is not null and wanted_code !~ '^[0-9]{9}$') then
    raise exception 'pharmacy_guide_invalid_query' using errcode = '22023';
  end if;

  return coalesce((
    select jsonb_agg(to_jsonb(m) order by m.address, m.id)
    from (
      select p.id, p.display_name as name, p.address,
             g.hours, g.hours_confirmed_at,
             case
               when i.quantity > 0 then 'recorded_available'
               when i.quantity = 0 then 'recorded_zero'
               else 'unknown'
             end as stock_status,
             i.as_of as stock_as_of
      from yakri_private.pharmacy_guide_publications g
      join public.pharmacies p on p.id = g.pharmacy_id
      left join yakri_private.pharmacy_inventory i
        on i.pharmacy_id = g.pharmacy_id and i.product_code = wanted_code
        and g.stock_enabled and i.source_type = 'csv'
        and i.as_of between now() - interval '6 hours' and now()
      where lower(p.display_name) = lower(btrim(pharmacy_name))
        and p.discontinued_at is null
        and p.data_source is distinct from 'yakri_project_test'
        and (g.hours is not null or g.stock_enabled)
      order by p.address, p.id
      limit 5
    ) m
  ), '[]'::jsonb);
end;
$$;

revoke all on function public.pharmacy_guide_publication(uuid, integer, boolean, boolean, integer)
  from public, anon, authenticated;
revoke all on function public.pharmacy_guide_lookup(text, text)
  from public, anon, authenticated;
grant execute on function public.pharmacy_guide_publication(uuid, integer, boolean, boolean, integer)
  to authenticated;
grant execute on function public.pharmacy_guide_lookup(text, text)
  to authenticated;
