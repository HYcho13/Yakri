begin;

create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select plan(11);

select has_table('public', 'medication_sync_consents', 'separate medication consent exists');
select has_table('public', 'saved_medicines', 'shared medication list exists');
select is(has_table_privilege('anon', 'public.saved_medicines', 'select'), false, 'guests cannot read medicines');
select is(has_table_privilege('anon', 'public.medication_sync_consents', 'select'), false, 'guests cannot read consents');
select is(has_function_privilege('anon', 'public.replace_own_saved_medicines(jsonb)', 'execute'), false, 'guests cannot replace medicines');
select policies_are('public', 'medication_sync_consents', array[
  'medication_sync_consents_select_own', 'medication_sync_consents_insert_own', 'medication_sync_consents_delete_own'
], 'consent policies are scoped to the owner');
select policies_are('public', 'saved_medicines', array[
  'saved_medicines_select_own', 'saved_medicines_insert_own', 'saved_medicines_delete_own'
], 'medicine policies are scoped to the owner');

insert into auth.users (instance_id, id, aud, role, email, encrypted_password, created_at, updated_at)
values
  ('00000000-0000-0000-0000-000000000000', '00000000-0000-4000-8000-000000000111', 'authenticated', 'authenticated', 'sync-owner@yakri.test', '', now(), now()),
  ('00000000-0000-0000-0000-000000000000', '00000000-0000-4000-8000-000000000222', 'authenticated', 'authenticated', 'sync-other@yakri.test', '', now(), now());

set local role authenticated;
select set_config('request.jwt.claim.sub', '00000000-0000-4000-8000-000000000111', true);
select throws_ok(
  $$select public.replace_own_saved_medicines('[]'::jsonb)$$,
  '42501', 'medication_sync_consent_required',
  'saving requires separate consent'
);
insert into public.medication_sync_consents (user_id, consent_version)
values ('00000000-0000-4000-8000-000000000111', '2026-09-25-v1');
select public.replace_own_saved_medicines('[{"id":"one","display_name":"test medicine"}]'::jsonb);
select is((select count(*) from public.saved_medicines), 1::bigint, 'owner reads the saved list');

select set_config('request.jwt.claim.sub', '00000000-0000-4000-8000-000000000222', true);
select is((select count(*) from public.saved_medicines), 0::bigint, 'another account reads no medicines');
select throws_ok(
  $$select public.replace_own_saved_medicines('[]'::jsonb)$$,
  '42501', 'medication_sync_consent_required',
  'another account cannot replace the list without consent'
);

select * from finish();
rollback;
