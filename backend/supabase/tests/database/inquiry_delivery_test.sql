begin;

create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;

select plan(35);

-- This suite creates inquiries using two catalog products. Keep the fixture
-- aligned with the production active-code/name validation; all rows roll back.
insert into public.medicines (
  product_code, display_name, ingredient_code, dosage_form, strength,
  data_source, data_source_version
) values
  ('TEST-001', '테스트정 500mg', 'ING-001', '정제', '500mg', 'pgTAP fixture', '2026-10-10'),
  ('TEST-002', '테스트시럽', null, '시럽', '5mg/mL', 'pgTAP fixture', '2026-10-10');

select has_table('public', 'pharmacies', 'pharmacies table exists');
select has_table('public', 'pharmacy_members', 'pharmacy_members table exists');
select has_table('public', 'inquiries', 'inquiries table exists');
select has_table('public', 'inquiry_items', 'inquiry_items table exists');
select has_table('public', 'inquiry_targets', 'inquiry_targets table exists');
select has_table('public', 'pharmacy_responses', 'pharmacy_responses table exists');
select has_table('public', 'pharmacy_response_items', 'pharmacy_response_items table exists');

select has_index(
  'public',
  'pharmacies',
  'pharmacies_active_location_gist_idx',
  'active participating pharmacies use a spatial index'
);
select has_index(
  'public',
  'pharmacy_members',
  'pharmacy_members_user_active_idx',
  'active membership lookups are indexed'
);
select hasnt_column(
  'public',
  'inquiries',
  'latitude',
  'inquiries never persist exact latitude'
);
select hasnt_column(
  'public',
  'inquiries',
  'longitude',
  'inquiries never persist exact longitude'
);

select is(
  has_table_privilege('anon', 'public.inquiries', 'insert'),
  false,
  'anonymous clients cannot insert inquiries directly'
);
select is(
  has_table_privilege('authenticated', 'public.inquiries', 'insert'),
  false,
  'authenticated clients cannot bypass the inquiry RPC'
);
select is(
  has_table_privilege('authenticated', 'public.pharmacy_responses', 'insert'),
  false,
  'pharmacy clients cannot bypass the response RPC'
);
select is(
  has_function_privilege(
    'anon',
    'public.count_nearby_participating_pharmacies(double precision,double precision,integer)',
    'execute'
  ),
  true,
  'guests can count nearby participating pharmacies'
);
select is(
  has_function_privilege(
    'anon',
    'public.create_pharmacy_inquiry(jsonb,integer,double precision,double precision)',
    'execute'
  ),
  false,
  'guests cannot create inquiries'
);
select policies_are(
  'public',
  'inquiries',
  array['inquiries_select_authorized'],
  'inquiries expose one explicit read policy'
);
select policies_are(
  'public',
  'pharmacy_responses',
  array['pharmacy_responses_select_authorized'],
  'responses expose one explicit read policy'
);

insert into auth.users (
  instance_id,
  id,
  aud,
  role,
  email,
  encrypted_password,
  email_confirmed_at,
  raw_app_meta_data,
  raw_user_meta_data,
  created_at,
  updated_at,
  confirmation_token,
  email_change,
  email_change_token_new,
  recovery_token
)
values
  (
    '00000000-0000-0000-0000-000000000000',
    '10000000-0000-0000-0000-000000000001',
    'authenticated',
    'authenticated',
    'inquiry-patient@yakri.test',
    '',
    now(),
    '{}',
    '{}',
    now(),
    now(),
    '',
    '',
    '',
    ''
  ),
  (
    '00000000-0000-0000-0000-000000000000',
    '20000000-0000-0000-0000-000000000001',
    'authenticated',
    'authenticated',
    'target-pharmacist@yakri.test',
    '',
    now(),
    '{}',
    '{}',
    now(),
    now(),
    '',
    '',
    '',
    ''
  ),
  (
    '00000000-0000-0000-0000-000000000000',
    '20000000-0000-0000-0000-000000000002',
    'authenticated',
    'authenticated',
    'unrelated-pharmacist@yakri.test',
    '',
    now(),
    '{}',
    '{}',
    now(),
    now(),
    '',
    '',
    '',
    ''
  );

insert into public.user_agreements (user_id, document_type, document_version)
values
  ('10000000-0000-0000-0000-000000000001', 'service_terms', 'test-v1'),
  ('10000000-0000-0000-0000-000000000001', 'privacy_policy', 'test-v1');

insert into public.pharmacies (
  id,
  source_pharmacy_id,
  display_name,
  address,
  phone_number,
  location,
  is_participating,
  verified_at,
  data_source,
  data_source_version
)
values
  (
    '30000000-0000-0000-0000-000000000001',
    'YAKRI-TEST-PHARMACY-1',
    '가까운테스트약국',
    '서울특별시 테스트로 1',
    '02-0000-0001',
    extensions.st_setsrid(extensions.st_makepoint(126.9780, 37.5665), 4326)::extensions.geography,
    true,
    now(),
    'test',
    'test-v1'
  ),
  (
    '30000000-0000-0000-0000-000000000002',
    'YAKRI-TEST-PHARMACY-2',
    '두번째테스트약국',
    '서울특별시 테스트로 2',
    '02-0000-0002',
    extensions.st_setsrid(extensions.st_makepoint(126.9880, 37.5665), 4326)::extensions.geography,
    true,
    now(),
    'test',
    'test-v1'
  ),
  (
    '30000000-0000-0000-0000-000000000003',
    'YAKRI-TEST-PHARMACY-3',
    '미참여테스트약국',
    '서울특별시 테스트로 3',
    '02-0000-0003',
    extensions.st_setsrid(extensions.st_makepoint(126.9790, 37.5665), 4326)::extensions.geography,
    false,
    null,
    'test',
    'test-v1'
  ),
  (
    '30000000-0000-0000-0000-000000000004',
    'YAKRI-TEST-DEMO-PHARMACY',
    '시연표식테스트약국',
    '서울특별시 테스트로 4',
    '02-0000-0004',
    extensions.st_setsrid(extensions.st_makepoint(126.9781, 37.5665), 4326)::extensions.geography,
    true,
    timestamptz '2026-09-21 00:00:00+00',
    'test',
    'test-v1'
  );

insert into public.pharmacy_members (
  pharmacy_id,
  user_id,
  member_role
)
values
  (
    '30000000-0000-0000-0000-000000000001',
    '20000000-0000-0000-0000-000000000001',
    'staff'
  ),
  (
    '30000000-0000-0000-0000-000000000003',
    '20000000-0000-0000-0000-000000000002',
    'staff'
  ),
  (
    '30000000-0000-0000-0000-000000000004',
    '20000000-0000-0000-0000-000000000002',
    'staff'
  );

set local role anon;

select is(
  public.count_nearby_participating_pharmacies(37.5665, 126.9780, 2000),
  1::bigint,
  'nearby count includes only verified pharmacies with an active member and excludes demo rows'
);
select is(
  public.count_nearby_participating_pharmacies(37.5665, 126.9880, 500),
  0::bigint,
  'a verified pharmacy without an active member is not counted'
);
select throws_ok(
  $$ select public.count_nearby_participating_pharmacies(37.5665, 126.9780, 499) $$,
  '22023',
  'invalid_radius',
  'nearby count rejects a radius below the contract minimum'
);

reset role;
set local role authenticated;
select set_config(
  'request.jwt.claim.sub',
  '10000000-0000-0000-0000-000000000001',
  true
);
select set_config(
  'request.jwt.claims',
  '{"sub":"10000000-0000-0000-0000-000000000001","role":"authenticated"}',
  true
);

select set_config(
  'yakri_test.inquiry_id',
  (
    public.create_pharmacy_inquiry(
      '[
        {"displayName":"테스트정 500mg","productCode":"TEST-001","ingredientCode":"ING-001","dosageForm":"정제","strength":"500mg"},
        {"displayName":"테스트시럽","productCode":"TEST-002","dosageForm":"시럽","strength":"5mg/mL"}
      ]'::jsonb,
      2000,
      37.5665,
      126.9780
    )
  ).id::text,
  true
);

reset role;

select is(
  (
    select count(*)
    from public.inquiry_targets
    where inquiry_id = current_setting('yakri_test.inquiry_id')::uuid
  ),
  1::bigint,
  'only a staffed, non-demo pharmacy receives an inquiry target'
);
select is(
  (
    select count(*)
    from public.inquiry_targets
    where inquiry_id = current_setting('yakri_test.inquiry_id')::uuid
      and pharmacy_id = '30000000-0000-0000-0000-000000000004'
  ),
  0::bigint,
  'demo pharmacies remain in the directory but receive no real inquiry'
);
select is(
  (
    select count(*)
    from public.inquiry_items
    where inquiry_id = current_setting('yakri_test.inquiry_id')::uuid
  ),
  2::bigint,
  'confirmed medicine items are stored without the prescription image'
);
select is(
  (
    select min(distance_meters) >= 0
      and max(distance_meters) <= 2000
    from public.inquiry_targets
    where inquiry_id = current_setting('yakri_test.inquiry_id')::uuid
  ),
  true,
  'only bounded derived distances are persisted'
);

set local role authenticated;
select set_config(
  'request.jwt.claim.sub',
  '10000000-0000-0000-0000-000000000001',
  true
);
select set_config(
  'request.jwt.claims',
  '{"sub":"10000000-0000-0000-0000-000000000001","role":"authenticated"}',
  true
);

select is(
  (select count(*) from public.inquiries),
  1::bigint,
  'patient can read only the owned inquiry'
);

reset role;
set local role authenticated;
select set_config(
  'request.jwt.claim.sub',
  '20000000-0000-0000-0000-000000000001',
  true
);
select set_config(
  'request.jwt.claims',
  '{"sub":"20000000-0000-0000-0000-000000000001","role":"authenticated"}',
  true
);

select is(
  (select count(*) from public.inquiries),
  1::bigint,
  'member of a targeted pharmacy can read the inquiry'
);

select set_config(
  'yakri_test.response_id',
  (
    public.submit_pharmacy_response(
      current_setting('yakri_test.inquiry_id')::uuid,
      '30000000-0000-0000-0000-000000000001',
      'all_available',
      (
        select jsonb_agg(
          jsonb_build_object(
            'inquiryItemId', id,
            'status', 'available'
          )
          order by item_position
        )
        from public.inquiry_items
        where inquiry_id = current_setting('yakri_test.inquiry_id')::uuid
      )
    )
  ).id::text,
  true
);

reset role;

select results_eq(
  $$
    select
      (select count(*) from public.pharmacy_responses where id = current_setting('yakri_test.response_id')::uuid),
      (select count(*) from public.pharmacy_response_items where response_id = current_setting('yakri_test.response_id')::uuid)
  $$,
  $$ values (1::bigint, 2::bigint) $$,
  'manual response and every item are stored atomically'
);

set local role authenticated;
select set_config(
  'request.jwt.claim.sub',
  '20000000-0000-0000-0000-000000000002',
  true
);
select set_config(
  'request.jwt.claims',
  '{"sub":"20000000-0000-0000-0000-000000000002","role":"authenticated"}',
  true
);

select is(
  (select count(*) from public.inquiries),
  0::bigint,
  'member of an untargeted pharmacy cannot read the inquiry'
);
select throws_ok(
  format(
    $$ select public.submit_pharmacy_response(%L, %L, 'unavailable', '[]'::jsonb) $$,
    current_setting('yakri_test.inquiry_id'),
    '30000000-0000-0000-0000-000000000003'
  ),
  '42501',
  'inquiry_not_open_for_pharmacy',
  'untargeted pharmacy cannot submit a response'
);

reset role;
set local role authenticated;
select set_config(
  'request.jwt.claim.sub',
  '10000000-0000-0000-0000-000000000001',
  true
);
select set_config(
  'request.jwt.claims',
  '{"sub":"10000000-0000-0000-0000-000000000001","role":"authenticated"}',
  true
);

select is(
  (select count(*) from public.pharmacy_responses),
  1::bigint,
  'patient can read the pharmacy response to the owned inquiry'
);
select is(
  (public.cancel_own_inquiry(current_setting('yakri_test.inquiry_id')::uuid)).status,
  'cancelled'::text,
  'patient can cancel an open owned inquiry'
);

reset role;

select is(
  (
    select responded_at <= expires_at
      and expires_at <= responded_at + interval '10 minutes 1 second'
    from public.pharmacy_responses
    where id = current_setting('yakri_test.response_id')::uuid
  ),
  true,
  'manual response validity is based on server timestamps'
);
select is(
  (
    select count(*)
    from public.pharmacy_response_items
    where consultation_candidate_product_code is not null
      or consultation_candidate_display_name is not null
  ),
  0::bigint,
  'non-consultation responses cannot contain candidate medicines'
);
select is(
  (
    select count(*)
    from public.inquiries
    where status = 'cancelled'
      and closed_at is not null
  ),
  1::bigint,
  'cancelled inquiry receives a server close timestamp'
);

select * from finish();
rollback;
