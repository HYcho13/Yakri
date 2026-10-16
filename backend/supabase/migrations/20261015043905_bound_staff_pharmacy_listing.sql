-- Bound expensive permission checks to pharmacies relevant to the inbox.
-- Preserve approval, membership, discontinued and project-link checks in can_handle_pharmacy.
create or replace function public.list_demo_operator_pharmacies()
returns table(pharmacy_id uuid, display_name text, pending_count bigint)
language plpgsql stable security definer set search_path='' as $$
begin
  perform public.require_demo_operator();
  return query
  with candidate_ids as materialized (
    select distinct i.pharmacy_id as id
    from public.demo_inquiries i where i.status <> 'cancelled'
    union
    select p.id from public.pharmacies p where p.data_source = 'yakri_project_test'
  ), allowed_pharmacies as materialized (
    select p.id, p.display_name
    from candidate_ids c join public.pharmacies p on p.id = c.id
    where public.can_handle_pharmacy(p.id)
  )
  select p.id, p.display_name,
    count(i.id) filter(where i.status in ('queued','received') and i.expires_at > now())
  from allowed_pharmacies p
  left join public.demo_inquiries i on i.pharmacy_id = p.id and i.status <> 'cancelled'
  group by p.id, p.display_name
  order by max(i.created_at) desc nulls last, p.display_name
  limit 100;
end;
$$;
