alter table public.medicines
  drop constraint medicines_display_name_length;
alter table public.medicines
  add constraint medicines_display_name_length
  check (char_length(btrim(display_name)) between 1 and 500);

alter table public.inquiry_items
  drop constraint inquiry_items_display_name_length;
alter table public.inquiry_items
  add constraint inquiry_items_display_name_length
  check (char_length(btrim(display_name)) between 1 and 500);

alter table public.pharmacy_response_items
  drop constraint pharmacy_response_items_candidate_name_length;
alter table public.pharmacy_response_items
  add constraint pharmacy_response_items_candidate_name_length
  check (
    consultation_candidate_display_name is null
    or char_length(btrim(consultation_candidate_display_name)) between 1 and 500
  );

do $migration$
declare
  function_definition text;
begin
  select pg_get_functiondef(
    'public.create_pharmacy_inquiry(jsonb,integer,double precision,double precision)'::regprocedure
  ) into function_definition;
  if function_definition not like '%not between 1 and 200%' then
    raise exception 'create_pharmacy_inquiry display name validation changed unexpectedly';
  end if;
  execute replace(
    function_definition,
    'not between 1 and 200',
    'not between 1 and 500'
  );

  select pg_get_functiondef(
    'public.submit_pharmacy_response(uuid,uuid,text,jsonb)'::regprocedure
  ) into function_definition;
  if function_definition not like '%> 200%' then
    raise exception 'submit_pharmacy_response candidate name validation changed unexpectedly';
  end if;
  execute replace(function_definition, '> 200', '> 500');
end;
$migration$;

comment on column public.medicines.display_name is
  '공식 원천 제품명. 2026-09 심평원 원본 최대 254자를 손실 없이 보존한다.';
