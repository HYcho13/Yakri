rollback;begin;
do $$
declare applicant uuid:=gen_random_uuid();aid uuid:=gen_random_uuid();other_id uuid:=gen_random_uuid();cid uuid;cid2 uuid;lp text;ap text;failed boolean;r jsonb;
begin
 insert into auth.users(id,email,email_confirmed_at) values(applicant,'resubmit-'||applicant||'@yakri.invalid',now()),(aid,'resubmit-'||aid||'@yakri.invalid',now()),(other_id,'resubmit-'||other_id||'@yakri.invalid',now());insert into public.profiles(id) values(applicant),(aid),(other_id) on conflict do nothing;insert into yakri_private.review_admins(user_id) values(aid);insert into auth.sessions(id,user_id) values(aid,aid);
 lp:=applicant||'/'||gen_random_uuid()||'-license.jpg';ap:=applicant||'/'||gen_random_uuid()||'-affiliation.pdf';insert into storage.objects(bucket_id,name) values('staff-evidence',lp),('staff-evidence',ap);
 perform set_config('request.jwt.claim.sub',applicant::text,true);
 cid:=public.submit_project_claim_application('재제출 테스트','가상 주소','검증 신청자','01000000000','0000000000','12345',lp,ap,true);
 failed:=false;begin perform public.admin_review_project_claim(cid,0,'reject','소속 자료 확인이 필요합니다',false);exception when insufficient_privilege then failed:=true;end;if not failed then raise exception 'self_reviewer_bypass';end if;
 perform set_config('request.jwt.claim.sub',aid::text,true);perform set_config('request.jwt.claims',jsonb_build_object('session_id',aid)::text,true);
 perform public.admin_review_project_claim(cid,0,'reject','소속 자료 확인이 필요합니다',false);
 perform set_config('request.jwt.claim.sub',applicant::text,true);r:=public.own_pending_project_claim();if r->>'status'<>'rejected' or r->>'review_note'<>'소속 자료 확인이 필요합니다' then raise exception 'rejection_reason_missing';end if;
 r:=public.read_own_project_claim_application();if r->>'applicant_name'<>'검증 신청자' then raise exception 'own_draft_missing';end if;
 perform set_config('request.jwt.claim.sub',other_id::text,true);if public.read_own_project_claim_application() is not null then raise exception 'foreign_draft_leak';end if;
 perform set_config('request.jwt.claim.sub',applicant::text,true);
 cid2:=public.submit_project_claim_application('재제출 테스트','수정된 가상 주소','검증 신청자','01000000000','0000000000','12345',lp,ap,true);if cid2<>cid then raise exception 'resubmission_not_same_application';end if;
 if public.own_pending_project_claim()->>'status'<>'pending' then raise exception 'resubmit_not_pending';end if;
 perform set_config('request.jwt.claim.sub',aid::text,true);
 failed:=false;begin perform public.admin_review_project_claim(cid,1,'approve','',true);exception when serialization_failure then failed:=true;end;if not failed then raise exception 'stale_approval_allowed';end if;
 perform public.admin_review_project_claim(cid,2,'approve','',true);
 if not exists(select 1 from public.pharmacy_claim_requests where id=cid and status='approved' and review_version=3) then raise exception 'fresh_approval_missing';end if;
end;$$;rollback;
select 'rejection reason/owner draft/isolation/same-ID resubmission/stale review block/manual approval passed; rolled back' as verification;
