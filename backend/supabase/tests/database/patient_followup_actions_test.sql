begin;

create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;

select plan(24);

select has_table('public', 'response_feedback', 'response_feedback table exists');
select has_table('public', 'visit_plans', 'visit_plans table exists');
select hasnt_column('public', 'visit_plans', 'latitude', 'visit plans never store latitude');
select hasnt_column('public', 'visit_plans', 'longitude', 'visit plans never store longitude');
select hasnt_column('public', 'visit_plans', 'phone_number', 'visit plans never store patient phone numbers');

select is(
  has_table_privilege('anon', 'public.response_feedback', 'insert'),
  false,
  'anonymous clients cannot insert feedback directly'
);
select is(
  has_table_privilege('authenticated', 'public.response_feedback', 'insert'),
  false,
  'authenticated clients cannot bypass the feedback RPC'
);
select is(
  has_table_privilege('anon', 'public.visit_plans', 'insert'),
  false,
  'anonymous clients cannot insert visit plans directly'
);
select is(
  has_table_privilege('authenticated', 'public.visit_plans', 'insert'),
  false,
  'authenticated clients cannot bypass the visit RPC'
);

select is(
  has_function_privilege('anon', 'public.submit_response_feedback(uuid,text,text)', 'execute'),
  false,
  'guests cannot submit response feedback'
);
select is(
  has_function_privilege('anon', 'public.plan_own_pharmacy_visit(uuid,integer)', 'execute'),
  false,
  'guests cannot create visit plans'
);
select is(
  has_function_privilege('anon', 'public.finish_own_pharmacy_visit(uuid,text)', 'execute'),
  false,
  'guests cannot finish visit plans'
);

select policies_are(
  'public',
  'response_feedback',
  array['response_feedback_select_own'],
  'feedback exposes one owner-only read policy'
);
select policies_are(
  'public',
  'visit_plans',
  array['visit_plans_select_own'],
  'visit plans expose one owner-only read policy'
);

insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, email_change, email_change_token_new, recovery_token
)
values
  (
    '00000000-0000-0000-0000-000000000000',
    '71000000-0000-0000-0000-000000000001',
    'authenticated', 'authenticated', 'followup-owner@yakri.test', '', now(),
    '{}', '{}', now(), now(), '', '', '', ''
  ),
  (
    '00000000-0000-0000-0000-000000000000',
    '71000000-0000-0000-0000-000000000002',
    'authenticated', 'authenticated', 'followup-other@yakri.test', '', now(),
    '{}', '{}', now(), now(), '', '', '', ''
  );

insert into public.pharmacies (
  id, source_pharmacy_id, display_name, address, location,
  is_participating, verified_at, data_source, data_source_version
)
values (
  '72000000-0000-0000-0000-000000000001',
  'YAKRI-FOLLOWUP-TEST',
  '후속행동테스트약국',
  '서울특별시 테스트로 21',
  extensions.st_setsrid(extensions.st_makepoint(126.9780, 37.5665), 4326)::extensions.geography,
  true,
  now(),
  'test',
  'test-v1'
);

insert into public.inquiries (id, user_id, radius_meters)
values (
  '73000000-0000-0000-0000-000000000001',
  '71000000-0000-0000-0000-000000000001',
  1000
);

insert into public.inquiry_targets (inquiry_id, pharmacy_id, distance_meters)
values (
  '73000000-0000-0000-0000-000000000001',
  '72000000-0000-0000-0000-000000000001',
  240
);

insert into public.pharmacy_responses (id, inquiry_id, pharmacy_id, status)
values (
  '74000000-0000-0000-0000-000000000001',
  '73000000-0000-0000-0000-000000000001',
  '72000000-0000-0000-0000-000000000001',
  'all_available'
);

set local role authenticated;
select set_config('request.jwt.claim.sub', '71000000-0000-0000-0000-000000000001', true);

select is(
  (public.submit_response_feedback(
    '74000000-0000-0000-0000-000000000001',
    'unavailable',
    ' 현장 확인 '
  )).reason,
  'unavailable',
  'patient can submit feedback for a response to the owned inquiry'
);
select is(
  (select count(*) from public.response_feedback),
  1::bigint,
  'feedback is visible to its owner'
);
select is(
  (public.submit_response_feedback(
    '74000000-0000-0000-0000-000000000001',
    'other',
    '정정'
  )).reason,
  'other',
  'submitting again updates the existing feedback'
);
select is(
  (select memo from public.response_feedback),
  '정정',
  'feedback memo is trimmed and updated'
);
select is(
  (public.plan_own_pharmacy_visit(
    '74000000-0000-0000-0000-000000000001',
    20
  )).status,
  'planned',
  'patient can synchronize a visit plan for an owned response'
);
select ok(
  (select planned_at > now() from public.visit_plans),
  'planned visit is scheduled in the future'
);
select is(
  (public.finish_own_pharmacy_visit(
    '74000000-0000-0000-0000-000000000001',
    'completed'
  )).status,
  'completed',
  'patient can complete an active visit plan'
);

select set_config('request.jwt.claim.sub', '71000000-0000-0000-0000-000000000002', true);

select throws_ok(
  $$select public.submit_response_feedback(
    '74000000-0000-0000-0000-000000000001',
    'closed',
    null
  )$$,
  'P0002',
  'owned_response_not_found',
  'another user cannot report the response'
);
select is(
  (select count(*) from public.response_feedback),
  0::bigint,
  'another user cannot read feedback'
);
select is(
  (select count(*) from public.visit_plans),
  0::bigint,
  'another user cannot read visit plans'
);

select * from finish();
rollback;
