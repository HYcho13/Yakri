alter function public.count_nearby_participating_pharmacies(
  double precision,
  double precision,
  integer
) security invoker;

create index pharmacy_response_items_inquiry_response_idx
  on public.pharmacy_response_items (inquiry_id, response_id);

