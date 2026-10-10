-- New inquiries must identify a selected active catalog item; preserve history.
create function public.validate_demo_inquiry_medicines()
returns trigger language plpgsql security invoker set search_path = '' as $$
begin
  if jsonb_typeof(new.medicine_items) is distinct from 'array' then
    raise exception 'unverified_medicine' using errcode = '22023';
  end if;
  if exists (
    select 1 from jsonb_array_elements(new.medicine_items) item
    where not exists (
      select 1 from public.medicines m
      where m.product_code = item->>'productCode'
        and m.display_name = item->>'displayName'
        and m.discontinued_at is null
    )
  ) then
    raise exception 'unverified_medicine' using errcode = '22023';
  end if;
  return new;
end;
$$;
revoke all on function public.validate_demo_inquiry_medicines() from public, anon, authenticated;
create trigger demo_inquiry_verified_medicines before insert on public.demo_inquiries
for each row execute function public.validate_demo_inquiry_medicines();

create function public.validate_live_inquiry_medicine()
returns trigger language plpgsql security invoker set search_path = '' as $$
begin
  if not exists (
    select 1 from public.medicines m where m.product_code = new.product_code
      and m.display_name = new.display_name and m.discontinued_at is null
  ) then raise exception 'unverified_medicine' using errcode = '22023'; end if;
  return new;
end;
$$;
revoke all on function public.validate_live_inquiry_medicine() from public, anon, authenticated;
create trigger live_inquiry_verified_medicine before insert on public.inquiry_items
for each row execute function public.validate_live_inquiry_medicine();
