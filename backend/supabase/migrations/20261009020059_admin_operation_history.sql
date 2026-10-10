create function public.admin_operation_events() returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb;
begin
 if not public.is_review_admin() then raise exception 'admin_required' using errcode='42501';end if;
 select coalesce(jsonb_agg(to_jsonb(q) order by q.created_at desc),'[]') into result from(select id,entity_type,action,reason,created_at from yakri_private.operations_events order by created_at desc limit 100) q;return result;
end; $$;
revoke all on function public.admin_operation_events() from public,anon;
grant execute on function public.admin_operation_events() to authenticated;
