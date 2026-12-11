-- Legacy demo operators can inspect non-project demonstration inquiries globally.
-- The new terminal workflow is stricter: active session AND assigned pharmacy.
alter function public.terminal_response_action(uuid,text,text,jsonb) set schema yakri_private;
alter function public.terminal_intake(uuid,integer,boolean) set schema yakri_private;
revoke all on function yakri_private.terminal_response_action(uuid,text,text,jsonb),yakri_private.terminal_intake(uuid,integer,boolean) from public,anon,authenticated;

create function public.terminal_response_action(target_inquiry_id uuid,action_name text,request_key text,details jsonb)
returns jsonb language plpgsql security definer set search_path='' as $$
declare scope uuid;
begin
 select pharmacy_id into scope from public.demo_inquiries where id=target_inquiry_id;
 if scope is null then raise exception 'pharmacy_access_required' using errcode='42501'; end if;
 perform public.inventory_access(scope);
 return yakri_private.terminal_response_action(target_inquiry_id,action_name,request_key,details);
end;$$;
create function public.terminal_intake(selected_pharmacy_id uuid,pause_minutes integer default 0,resume_intake boolean default null)
returns jsonb language plpgsql security definer set search_path='' as $$
begin
 perform public.inventory_access(selected_pharmacy_id);
 return yakri_private.terminal_intake(selected_pharmacy_id,pause_minutes,resume_intake);
end;$$;
revoke all on function public.terminal_response_action(uuid,text,text,jsonb),public.terminal_intake(uuid,integer,boolean) from public,anon;
grant execute on function public.terminal_response_action(uuid,text,text,jsonb),public.terminal_intake(uuid,integer,boolean) to authenticated;
