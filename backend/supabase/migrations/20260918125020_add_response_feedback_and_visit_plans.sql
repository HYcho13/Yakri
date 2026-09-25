create table public.response_feedback (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  response_id uuid not null references public.pharmacy_responses (id) on delete cascade,
  reason text not null,
  memo text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint response_feedback_reason
    check (reason in ('unavailable', 'closed', 'other')),
  constraint response_feedback_memo_length
    check (memo is null or char_length(btrim(memo)) between 1 and 500),
  constraint response_feedback_user_response_unique
    unique (user_id, response_id)
);

comment on table public.response_feedback is
  '환자가 본인 문의의 약국 응답이 실제와 달랐음을 신고하거나 정정한 기록.';

create table public.visit_plans (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  response_id uuid not null references public.pharmacy_responses (id) on delete cascade,
  planned_at timestamptz not null,
  status text not null default 'planned',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint visit_plans_status
    check (status in ('planned', 'completed', 'cancelled')),
  constraint visit_plans_user_response_unique
    unique (user_id, response_id)
);

comment on table public.visit_plans is
  '환자 기기 간 방문 준비 상태 동기화. 연락처와 환자의 정확한 위치는 저장하거나 약국에 공개하지 않는다.';

create index response_feedback_response_idx
  on public.response_feedback (response_id);
create index visit_plans_response_idx
  on public.visit_plans (response_id);

alter table public.response_feedback enable row level security;
alter table public.visit_plans enable row level security;

revoke all on table public.response_feedback from anon, authenticated;
revoke all on table public.visit_plans from anon, authenticated;
grant select on table public.response_feedback to authenticated;
grant select on table public.visit_plans to authenticated;

create policy response_feedback_select_own
  on public.response_feedback
  for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy visit_plans_select_own
  on public.visit_plans
  for select
  to authenticated
  using ((select auth.uid()) = user_id);

create or replace function private.owns_pharmacy_response(target_response_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select
    (select auth.uid()) is not null
    and exists (
      select 1
      from public.pharmacy_responses response
      join public.inquiries inquiry on inquiry.id = response.inquiry_id
      where response.id = target_response_id
        and inquiry.user_id = (select auth.uid())
    );
$$;

revoke execute on function private.owns_pharmacy_response(uuid)
  from public, anon, authenticated;

create or replace function public.submit_response_feedback(
  target_response_id uuid,
  feedback_reason text,
  feedback_memo text default null
)
returns public.response_feedback
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  normalized_memo text := nullif(btrim(feedback_memo), '');
  saved_feedback public.response_feedback;
begin
  if caller_id is null then
    raise exception 'authentication_required' using errcode = '28000';
  end if;

  if not (select private.owns_pharmacy_response(target_response_id)) then
    raise exception 'owned_response_not_found' using errcode = 'P0002';
  end if;

  if feedback_reason is null
    or feedback_reason not in ('unavailable', 'closed', 'other') then
    raise exception 'invalid_feedback_reason' using errcode = '22023';
  end if;

  if normalized_memo is not null and char_length(normalized_memo) > 500 then
    raise exception 'feedback_memo_too_long' using errcode = '22023';
  end if;

  insert into public.response_feedback (
    user_id,
    response_id,
    reason,
    memo
  )
  values (
    caller_id,
    target_response_id,
    feedback_reason,
    normalized_memo
  )
  on conflict (user_id, response_id)
  do update set
    reason = excluded.reason,
    memo = excluded.memo,
    updated_at = now()
  returning * into saved_feedback;

  return saved_feedback;
end;
$$;

comment on function public.submit_response_feedback(uuid, text, text) is
  '본인 문의에 달린 약국 직접 응답만 신고·정정할 수 있다.';

revoke execute on function public.submit_response_feedback(uuid, text, text)
  from public, anon;
grant execute on function public.submit_response_feedback(uuid, text, text)
  to authenticated;

create or replace function public.plan_own_pharmacy_visit(
  target_response_id uuid,
  visit_after_minutes integer
)
returns public.visit_plans
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  saved_plan public.visit_plans;
begin
  if caller_id is null then
    raise exception 'authentication_required' using errcode = '28000';
  end if;

  if not (select private.owns_pharmacy_response(target_response_id)) then
    raise exception 'owned_response_not_found' using errcode = 'P0002';
  end if;

  if visit_after_minutes is null or visit_after_minutes not in (10, 20, 30, 60) then
    raise exception 'invalid_visit_delay' using errcode = '22023';
  end if;

  insert into public.visit_plans (
    user_id,
    response_id,
    planned_at,
    status
  )
  values (
    caller_id,
    target_response_id,
    now() + make_interval(mins => visit_after_minutes),
    'planned'
  )
  on conflict (user_id, response_id)
  do update set
    planned_at = excluded.planned_at,
    status = 'planned',
    updated_at = now()
  returning * into saved_plan;

  return saved_plan;
end;
$$;

comment on function public.plan_own_pharmacy_visit(uuid, integer) is
  '본인 방문 준비 시각만 동기화하며 환자 연락처·정확한 위치는 저장하지 않는다.';

revoke execute on function public.plan_own_pharmacy_visit(uuid, integer)
  from public, anon;
grant execute on function public.plan_own_pharmacy_visit(uuid, integer)
  to authenticated;

create or replace function public.finish_own_pharmacy_visit(
  target_response_id uuid,
  visit_status text
)
returns public.visit_plans
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  saved_plan public.visit_plans;
begin
  if caller_id is null then
    raise exception 'authentication_required' using errcode = '28000';
  end if;

  if visit_status is null or visit_status not in ('completed', 'cancelled') then
    raise exception 'invalid_visit_status' using errcode = '22023';
  end if;

  update public.visit_plans
  set
    status = visit_status,
    updated_at = now()
  where user_id = caller_id
    and response_id = target_response_id
    and status = 'planned'
  returning * into saved_plan;

  if saved_plan.id is null then
    raise exception 'active_visit_plan_not_found' using errcode = 'P0002';
  end if;

  return saved_plan;
end;
$$;

comment on function public.finish_own_pharmacy_visit(uuid, text) is
  '본인의 진행 중인 방문 준비만 완료 또는 취소로 전환한다.';

revoke execute on function public.finish_own_pharmacy_visit(uuid, text)
  from public, anon;
grant execute on function public.finish_own_pharmacy_visit(uuid, text)
  to authenticated;
