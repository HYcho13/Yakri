create function public.inquiry_public_stock_advisory(target_inquiry_id uuid)
returns jsonb
language sql stable security definer set search_path = ''
as $$
  select jsonb_build_object(
    'hours', published.hours,
    'hours_confirmed_at', published.hours_confirmed_at,
    'items', coalesce((
      select jsonb_agg(jsonb_build_object(
        'name', line.item ->> 'displayName',
        'stock_status', case
          when stock.quantity > 0 then 'recorded_available'
          when stock.quantity = 0 then 'recorded_zero'
          else 'unknown'
        end,
        'stock_as_of', stock.as_of
      ) order by line.ordinality)
      from jsonb_array_elements(q.medicine_items) with ordinality as line(item, ordinality)
      left join yakri_private.pharmacy_inventory stock
        on stock.pharmacy_id = q.pharmacy_id
        and stock.product_code = line.item ->> 'productCode'
        and stock.source_type = 'csv'
        and stock.as_of between now() - interval '6 hours' and now()
      where published.stock_enabled
    ), '[]'::jsonb)
  )
  from public.demo_inquiries q
  join public.pharmacies p on p.id = q.pharmacy_id
  join yakri_private.pharmacy_guide_publications published on published.pharmacy_id = p.id
  join public.profiles owner on owner.id = q.patient_id and owner.deleted_at is null
  where q.id = target_inquiry_id
    and q.patient_id = (select auth.uid())
    and q.status in ('queued', 'received')
    and q.expires_at > now()
    and p.discontinued_at is null
    and p.data_source is distinct from 'yakri_project_test'
    and (published.hours is not null or published.stock_enabled);
$$;

revoke all on function public.inquiry_public_stock_advisory(uuid) from public, anon, authenticated;
grant execute on function public.inquiry_public_stock_advisory(uuid) to authenticated;
