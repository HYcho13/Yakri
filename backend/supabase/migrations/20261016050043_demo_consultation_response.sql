-- Add manual consultation status without changing permission or item validation.
create or replace function public.respond_demo_inquiry(target_inquiry_id uuid,response_items jsonb) returns void
language plpgsql security definer set search_path='' as $$
declare q public.demo_inquiries; n integer; responses jsonb;
begin
 perform public.require_demo_operator(); select * into q from public.demo_inquiries where id=target_inquiry_id for update;
 if q.id is null or not public.can_handle_pharmacy(q.pharmacy_id) or q.status='cancelled' or q.expires_at<=now() then raise exception 'inactive_inquiry' using errcode='42501'; end if;
 n:=jsonb_array_length(q.medicine_items);
 if response_items is null or jsonb_typeof(response_items)<>'array' then raise exception 'invalid_response' using errcode='22023'; end if;
 if jsonb_array_length(response_items)<>n then raise exception 'all_items_required' using errcode='22023'; end if;
 if exists(select 1 from jsonb_array_elements(response_items) v where jsonb_typeof(v)<>'object') then raise exception 'invalid_response' using errcode='22023'; end if;
 if exists(select 1 from jsonb_array_elements(response_items) v where jsonb_typeof(v->'item_position') is distinct from 'number' or (v->>'item_position') !~ '^[0-9]+$' or coalesce(v->>'status','') not in ('available','consultation_possible','unavailable','checking')) then raise exception 'invalid_response' using errcode='22023'; end if;
 if exists(select 1 from jsonb_array_elements(response_items) v cross join lateral jsonb_object_keys(v) k where k not in ('item_position','status')) then raise exception 'invalid_response_fields' using errcode='22023'; end if;
 if (select count(distinct (v->>'item_position')::numeric) from jsonb_array_elements(response_items) v)<>n or exists(select 1 from jsonb_array_elements(response_items) v where (v->>'item_position')::numeric not between 0 and n-1) then raise exception 'invalid_item_positions' using errcode='22023'; end if;
 select jsonb_agg(jsonb_build_object('displayName',q.medicine_items->((v->>'item_position')::integer)->>'displayName','status',v->>'status') order by (v->>'item_position')::integer) into responses from jsonb_array_elements(response_items) v;
 update public.demo_inquiries set status='responded',received_at=coalesce(received_at,now()),response_items=responses,responded_at=now(),response_expires_at=now()+interval '10 minutes',responded_by=(select auth.uid()) where id=q.id;
end; $$;
