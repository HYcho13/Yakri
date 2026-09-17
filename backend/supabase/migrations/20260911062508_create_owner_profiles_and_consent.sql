-- 원격 프로젝트에 이미 적용된 초기 인증 스키마를 로컬 이력과 동기화한다.
-- 후속 마이그레이션이 이 구조를 Yakri 표준으로 안전하게 이관한다.

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade deferrable,
  display_name text not null default '',
  created_at timestamptz not null default now(),
  constraint profiles_display_name_check
    check (char_length(display_name) <= 60)
);

create table public.consent_records (
  user_id uuid not null references auth.users (id) on delete cascade deferrable,
  document text not null,
  version text not null,
  accepted boolean not null,
  recorded_at timestamptz not null default now(),
  primary key (user_id, document, version),
  constraint consent_records_document_check
    check (document in ('terms', 'privacy', 'analysis')),
  constraint consent_records_version_check
    check (version = '2026-09-11'),
  constraint consent_records_check
    check (document = 'analysis' or accepted)
);

comment on table public.consent_records is
  'Append-only versioned user consent; server timestamp, owner RLS, no metadata-based authorization.';

alter table public.profiles enable row level security;
alter table public.consent_records enable row level security;

revoke all on table public.profiles from anon, authenticated;
revoke all on table public.consent_records from anon, authenticated;

grant select on table public.profiles to authenticated;
grant insert (id) on table public.profiles to authenticated;
grant update (display_name) on table public.profiles to authenticated;

grant select on table public.consent_records to authenticated;
grant insert (user_id, document, version, accepted)
  on table public.consent_records to authenticated;

create policy profiles_read_own
  on public.profiles for select to authenticated
  using ((select auth.uid()) = id);

create policy profiles_insert_own
  on public.profiles for insert to authenticated
  with check ((select auth.uid()) = id);

create policy profiles_update_own
  on public.profiles for update to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

create policy consent_read_own
  on public.consent_records for select to authenticated
  using ((select auth.uid()) = user_id);

create policy consent_insert_own
  on public.consent_records for insert to authenticated
  with check ((select auth.uid()) = user_id);
