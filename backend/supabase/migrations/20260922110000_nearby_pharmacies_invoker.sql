-- 약국 공개 SELECT 정책이 anon/authenticated에 이미 적용되므로 호출자 권한으로 조회한다.
-- SECURITY DEFINER는 공개 RPC에 필요하지 않고 보안 경고를 만든다.
alter function public.list_nearby_participating_pharmacies(
  double precision,
  double precision,
  integer,
  integer
) security invoker;
