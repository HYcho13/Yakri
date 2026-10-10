begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select plan(8);

select is(has_function_privilege('anon', 'public.withdraw_required_agreements()', 'execute'), false, 'guests cannot withdraw agreements');
select is(has_function_privilege('authenticated', 'public.withdraw_required_agreements()', 'execute'), true, 'signed-in users may withdraw their own agreements');
select is((select prosecdef from pg_proc where oid = 'public.withdraw_required_agreements()'::regprocedure), false, 'withdrawal preserves caller RLS');

insert into auth.users (instance_id, id, aud, role, email, encrypted_password, created_at, updated_at)
values
  ('00000000-0000-0000-0000-000000000000', '00000000-0000-4000-8000-000000000333', 'authenticated', 'authenticated', 'agreement-owner@yakri.test', '', now(), now()),
  ('00000000-0000-0000-0000-000000000000', '00000000-0000-4000-8000-000000000444', 'authenticated', 'authenticated', 'agreement-other@yakri.test', '', now(), now());
insert into public.user_agreements (user_id, document_type, document_version)
values
  ('00000000-0000-4000-8000-000000000333', 'service_terms', '2026-09-17'),
  ('00000000-0000-4000-8000-000000000333', 'privacy_policy', '2026-09-25');

set local role authenticated;
select set_config('request.jwt.claim.sub', '00000000-0000-4000-8000-000000000444', true);
select is(public.withdraw_required_agreements(), 0, 'another account cannot withdraw owner agreements');

select set_config('request.jwt.claim.sub', '00000000-0000-4000-8000-000000000333', true);
select is(public.withdraw_required_agreements(), 2, 'owner withdraws both current agreements');
select is((select count(*) from public.user_agreements where withdrawn_at = now()), 2::bigint, 'withdrawal uses server transaction time');
select is(public.withdraw_required_agreements(), 0, 'repeated withdrawal does not rewrite history');
update public.user_agreements set withdrawn_at = null where user_id = (select auth.uid());
select is((select count(*) from public.user_agreements where withdrawn_at is null), 2::bigint, 'owner can renew withdrawn consent');

select * from finish();
rollback;
