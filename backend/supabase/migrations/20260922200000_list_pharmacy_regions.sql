-- 위치 권한을 거부한 사용자를 위한 지역 선택 대체 경로.
--
-- 주소 두 번째 토큰이 행정구역 접미사(시/군/구/읍/면)로 끝날 때만 시/도와 묶는다.
-- 세종특별자치시처럼 시/군/구 단계가 없는 주소는 두 번째 토큰이 도로명이므로 시/도만 쓴다.
-- 대표 좌표는 해당 지역 참여 약국 좌표의 평균이며, 사용자 좌표는 전혀 쓰지 않는다.
-- 공개 SELECT 정책이 이미 참여·검증 약국만 노출하므로 호출자 권한으로 조회한다.

create or replace function public.list_pharmacy_regions()
returns table (
  region_label text,
  latitude double precision,
  longitude double precision,
  pharmacy_count bigint
)
language sql
stable
security invoker
set search_path = ''
as $$
  with labelled as (
    select
      case
        when right(split_part(btrim(p.address), ' ', 2), 1) in ('시', '군', '구', '읍', '면')
          then split_part(btrim(p.address), ' ', 1) || ' ' || split_part(btrim(p.address), ' ', 2)
        else split_part(btrim(p.address), ' ', 1)
      end as region_label,
      p.location
    from public.pharmacies as p
    where p.is_participating
      and p.verified_at is not null
      and p.discontinued_at is null
      and split_part(btrim(p.address), ' ', 1) <> ''
  )
  select
    region_label,
    avg(extensions.st_y(location::extensions.geometry)) as latitude,
    avg(extensions.st_x(location::extensions.geometry)) as longitude,
    count(*) as pharmacy_count
  from labelled
  group by region_label
  order by region_label;
$$;

comment on function public.list_pharmacy_regions() is
  '위치 권한 거부 시 고를 수 있는 시/군/구 목록과 대표 좌표를 반환한다. 사용자 좌표를 쓰지 않는다.';

revoke execute on function public.list_pharmacy_regions() from public;
grant execute on function public.list_pharmacy_regions() to anon, authenticated;
