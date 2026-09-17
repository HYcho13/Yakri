create schema if not exists private;

revoke all on schema private from public, anon, authenticated;

alter table public.profiles
  add column if not exists updated_at timestamptz not null default now(),
  add column if not exists deleted_at timestamptz;

alter table public.profiles
  alter column display_name drop default,
  alter column display_name drop not null;

alter table public.profiles
  drop constraint if exists profiles_display_name_check,
  drop constraint if exists profiles_display_name_length;

alter table public.profiles
  add constraint profiles_display_name_length
  check (
    display_name is null
    or char_length(btrim(display_name)) between 1 and 40
  );

comment on table public.profiles is
  '환자 최소 프로필. 비밀번호, 전화번호, 처방전 원본, 정확한 위치는 저장하지 않는다.';

create table public.user_agreements (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  document_type text not null,
  document_version text not null,
  agreed_at timestamptz not null default now(),
  withdrawn_at timestamptz,
  constraint user_agreements_document_type
    check (document_type in ('service_terms', 'privacy_policy')),
  constraint user_agreements_document_version_length
    check (char_length(btrim(document_version)) between 1 and 40),
  constraint user_agreements_user_document_version_unique
    unique (user_id, document_type, document_version)
);

comment on table public.user_agreements is
  '필수 문서 버전별 동의 기록. 서버 시각을 기준으로 기록하고 원문은 별도 문서 저장소에서 관리한다.';

insert into public.user_agreements (
  user_id,
  document_type,
  document_version,
  agreed_at
)
select
  user_id,
  case document
    when 'terms' then 'service_terms'
    when 'privacy' then 'privacy_policy'
  end,
  version,
  recorded_at
from public.consent_records
where accepted
  and document in ('terms', 'privacy')
on conflict (user_id, document_type, document_version) do nothing;

drop policy if exists consent_read_own on public.consent_records;
drop policy if exists consent_insert_own on public.consent_records;
revoke all on table public.consent_records from anon, authenticated;

alter table public.consent_records set schema private;
alter table private.consent_records rename to legacy_consent_records;

comment on table private.legacy_consent_records is
  'Yakri 표준 이관 전 동의 기록 보관본. 공개 Data API에서 접근할 수 없다.';

alter table public.profiles enable row level security;
alter table public.user_agreements enable row level security;

drop policy if exists profiles_read_own on public.profiles;
drop policy if exists profiles_insert_own on public.profiles;
drop policy if exists profiles_update_own on public.profiles;

revoke all on table public.profiles from anon, authenticated;
revoke all on table public.user_agreements from anon, authenticated;

grant select on table public.profiles to authenticated;
grant update (display_name) on table public.profiles to authenticated;
grant select, insert on table public.user_agreements to authenticated;
grant update (withdrawn_at) on table public.user_agreements to authenticated;
grant usage, select on sequence public.user_agreements_id_seq to authenticated;

create policy profiles_select_own
  on public.profiles
  for select
  to authenticated
  using ((select auth.uid()) = id);

create policy profiles_update_own
  on public.profiles
  for update
  to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

create policy user_agreements_select_own
  on public.user_agreements
  for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy user_agreements_insert_own
  on public.user_agreements
  for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy user_agreements_update_own
  on public.user_agreements
  for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create or replace function private.create_profile_for_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id)
  values (new.id)
  on conflict (id) do nothing;
  return new;
end;
$$;

revoke execute on function private.create_profile_for_new_user()
  from public, anon, authenticated;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row
  execute function private.create_profile_for_new_user();

create or replace function private.set_profile_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

revoke execute on function private.set_profile_updated_at()
  from public, anon, authenticated;

drop trigger if exists on_profile_updated on public.profiles;
create trigger on_profile_updated
  before update on public.profiles
  for each row
  execute function private.set_profile_updated_at();

insert into public.profiles (id)
select id
from auth.users
on conflict (id) do nothing;
