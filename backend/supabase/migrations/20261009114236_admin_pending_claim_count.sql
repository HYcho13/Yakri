create or replace function public.admin_dashboard() returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 if not public.is_review_admin() then raise exception 'admin_required' using errcode='42501';end if;
 return jsonb_build_object('pending_registrations',
 (select count(*) from public.staff_registration_requests where status='pending')+
 (select count(*) from public.pharmacy_claim_requests c left join yakri_private.project_pharmacy_links l on l.claim_id=c.id where c.status='pending' and coalesce(l.review_status,'pending')='pending'),
 'waiting_inquiries',(select count(*) from public.demo_inquiries where status in ('queued','received') and expires_at>now()),
 'paused_pharmacies',(select count(*) from yakri_private.pharmacy_operations where pause_intake or pause_response),
 'waiting_support',(select count(*) from yakri_private.support_tickets where status in ('open','in_progress')));
end; $$;
