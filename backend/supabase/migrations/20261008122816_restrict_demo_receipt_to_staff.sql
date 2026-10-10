-- General users must never mark their own inquiry as received.
-- The approved staff endpoint keeps its existing require_demo_operator guard.
revoke execute on function public.receive_demo_inquiry(uuid) from public, anon, authenticated;
