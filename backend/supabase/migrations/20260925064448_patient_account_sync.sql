-- Medication names are health data. A separate opt-in is required before
-- either client may store them in the shared account.
create table public.medication_sync_consents (
  user_id uuid primary key references auth.users (id) on delete cascade,
  consent_version text not null,
  consented_at timestamptz not null default now(),
  constraint medication_sync_consent_version check (consent_version = '2026-09-25-v1')
);

create table public.saved_medicines (
  user_id uuid not null references public.medication_sync_consents (user_id) on delete cascade,
  id text not null,
  display_name text not null,
  strength text,
  dosage_form text,
  created_at timestamptz not null default now(),
  primary key (user_id, id),
  constraint saved_medicines_id_length check (char_length(id) between 1 and 80),
  constraint saved_medicines_name_length check (char_length(btrim(display_name)) between 1 and 120),
  constraint saved_medicines_strength_length check (strength is null or char_length(strength) <= 40),
  constraint saved_medicines_form_length check (dosage_form is null or char_length(dosage_form) <= 40)
);

create index saved_medicines_recent_idx
  on public.saved_medicines (user_id, created_at desc);

alter table public.medication_sync_consents enable row level security;
alter table public.saved_medicines enable row level security;

revoke all on public.medication_sync_consents from anon, authenticated;
revoke all on public.saved_medicines from anon, authenticated;
grant select, insert, delete on public.medication_sync_consents to authenticated;
grant select, insert, delete on public.saved_medicines to authenticated;

create policy medication_sync_consents_select_own
  on public.medication_sync_consents for select to authenticated
  using ((select auth.uid()) = user_id);
create policy medication_sync_consents_insert_own
  on public.medication_sync_consents for insert to authenticated
  with check ((select auth.uid()) = user_id);
create policy medication_sync_consents_delete_own
  on public.medication_sync_consents for delete to authenticated
  using ((select auth.uid()) = user_id);

create policy saved_medicines_select_own
  on public.saved_medicines for select to authenticated
  using ((select auth.uid()) = user_id);
create policy saved_medicines_insert_own
  on public.saved_medicines for insert to authenticated
  with check ((select auth.uid()) = user_id);
create policy saved_medicines_delete_own
  on public.saved_medicines for delete to authenticated
  using ((select auth.uid()) = user_id);

-- One RPC replaces the list atomically, so a failed upload retains the old list.
-- SECURITY INVOKER keeps both table grants and RLS in force.
create function public.replace_own_saved_medicines(items jsonb)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
declare
  owner_id uuid := (select auth.uid());
begin
  if owner_id is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;
  if not exists (
    select 1 from public.medication_sync_consents
    where user_id = owner_id and consent_version = '2026-09-25-v1'
  ) then
    raise exception 'medication_sync_consent_required' using errcode = '42501';
  end if;
  if jsonb_typeof(items) is distinct from 'array' or jsonb_array_length(items) > 50 then
    raise exception 'invalid_saved_medicines' using errcode = '22023';
  end if;

  delete from public.saved_medicines where user_id = owner_id;
  insert into public.saved_medicines (user_id, id, display_name, strength, dosage_form)
  select owner_id, btrim(item.id), btrim(item.display_name),
         nullif(btrim(item.strength), ''), nullif(btrim(item.dosage_form), '')
  from jsonb_to_recordset(items) as item(
    id text, display_name text, strength text, dosage_form text
  );
end;
$$;

revoke all on function public.replace_own_saved_medicines(jsonb) from public, anon;
grant execute on function public.replace_own_saved_medicines(jsonb) to authenticated;
