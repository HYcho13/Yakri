-- Patient app requires sign-in before directory access.
revoke execute on function public.list_demo_pharmacies(double precision,double precision,integer), public.count_demo_pharmacies(double precision,double precision,integer) from anon;
