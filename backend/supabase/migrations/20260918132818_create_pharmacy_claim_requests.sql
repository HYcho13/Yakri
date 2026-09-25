create table public.pharmacy_claim_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  pharmacy_name text not null,
  address text not null,
  phone_number text,
  note text,
  status text not null default 'pending',
  created_at timestamptz not null default now(),
  reviewed_at timestamptz,
  constraint pharmacy_claim_requests_pharmacy_name_length
    check (char_length(btrim(pharmacy_name)) between 1 and 120),
  constraint pharmacy_claim_requests_address_length
    check (char_length(btrim(address)) between 1 and 300),
  constraint pharmacy_claim_requests_phone_length
    check (phone_number is null or char_length(btrim(phone_number)) between 1 and 30),
  constraint pharmacy_claim_requests_note_length
    check (note is null or char_length(btrim(note)) between 1 and 500),
  constraint pharmacy_claim_requests_status
    check (status in ('pending', 'approved', 'rejected'))
);

comment on table public.pharmacy_claim_requests is
  '약국 계정이 스스로 pharmacy_members에 연결되지 않도록, 사용자가 제출한 약국 연결 요청을 운영자가 수동 검토할 때까지 보관한다.';

create index pharmacy_claim_requests_status_created_idx
  on public.pharmacy_claim_requests (status, created_at);
create unique index pharmacy_claim_requests_one_pending_per_user_idx
  on public.pharmacy_claim_requests (user_id)
  where status = 'pending';

alter table public.pharmacy_claim_requests enable row level security;

revoke all on table public.pharmacy_claim_requests from anon, authenticated;
grant select, insert on table public.pharmacy_claim_requests to authenticated;

create policy pharmacy_claim_requests_select_own
  on public.pharmacy_claim_requests
  for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy pharmacy_claim_requests_insert_own
  on public.pharmacy_claim_requests
  for insert
  to authenticated
  with check ((select auth.uid()) = user_id);
