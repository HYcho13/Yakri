-- 주변 참여 약국을 거리순 목록으로 반환한다.
-- 개수만 주던 count_nearby_participating_pharmacies와 같은 검증·권한 규칙을 따르고,
-- 정렬은 LEGAL_COMPLIANCE 3.1에 따라 서버가 계산한 거리 오름차순, 동거리는 약국명 오름차순이다.

create or replace function public.list_nearby_participating_pharmacies(
  requested_latitude double precision,
  requested_longitude double precision,
  requested_radius_meters integer,
  result_limit integer default 30
)
returns table (
  pharmacy_id uuid,
  display_name text,
  address text,
  phone_number text,
  distance_meters integer
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  request_point extensions.geography;
  capped_limit integer;
begin
  if requested_latitude is null
    or requested_latitude < -90
    or requested_latitude > 90
    or requested_longitude is null
    or requested_longitude < -180
    or requested_longitude > 180 then
    raise exception 'invalid_location' using errcode = '22023';
  end if;

  if requested_radius_meters is null
    or requested_radius_meters < 500
    or requested_radius_meters > 5000 then
    raise exception 'invalid_radius' using errcode = '22023';
  end if;

  capped_limit := least(greatest(coalesce(result_limit, 30), 1), 50);

  request_point := extensions.st_setsrid(
    extensions.st_makepoint(requested_longitude, requested_latitude),
    4326
  )::extensions.geography;

  return query
  select
    p.id,
    p.display_name,
    p.address,
    p.phone_number,
    round(extensions.st_distance(p.location, request_point))::integer
  from public.pharmacies as p
  where p.is_participating
    and p.verified_at is not null
    and p.discontinued_at is null
    and extensions.st_dwithin(p.location, request_point, requested_radius_meters)
  order by extensions.st_distance(p.location, request_point) asc, p.display_name asc
  limit capped_limit;
end;
$$;

comment on function public.list_nearby_participating_pharmacies(double precision, double precision, integer, integer) is
  '정확한 사용자 좌표를 저장하지 않고 요청 시점의 참여 약국을 거리 오름차순으로 반환한다.';

revoke execute on function public.list_nearby_participating_pharmacies(
  double precision,
  double precision,
  integer,
  integer
) from public;

grant execute on function public.list_nearby_participating_pharmacies(
  double precision,
  double precision,
  integer,
  integer
) to anon, authenticated;
