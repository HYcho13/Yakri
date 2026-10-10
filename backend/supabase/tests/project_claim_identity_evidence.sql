rollback;begin;
do $$
declare owner_id uuid:=gen_random_uuid();other_id uuid:=gen_random_uuid();aid uuid:=gen_random_uuid();lp text;ap text;cid uuid;pid uuid;failed boolean;r jsonb;
begin
 insert into auth.users(id,email,email_confirmed_at) values(owner_id,'proof-'||owner_id||'@yakri.invalid',now()),(other_id,'proof-'||other_id||'@yakri.invalid',now()),(aid,'proof-'||aid||'@yakri.invalid',now());insert into public.profiles(id) values(owner_id),(other_id),(aid) on conflict do nothing;insert into yakri_private.review_admins(user_id) values(aid);insert into auth.sessions(id,user_id) values(aid,aid);
 lp:=owner_id||'/'||gen_random_uuid()||'-license.jpg';ap:=owner_id||'/'||gen_random_uuid()||'-affiliation.pdf';insert into storage.objects(bucket_id,name,metadata) values('staff-evidence',lp,'{"mimetype":"image/jpeg","size":100}'),('staff-evidence',ap,'{"mimetype":"application/pdf","size":100}');
 perform set_config('request.jwt.claim.sub',owner_id::text,true);
 failed:=false;begin perform public.submit_project_claim_application('가상 검증 약국','가상 주소','검증 신청자','01000000000','0000000000','12345',lp,ap,false);exception when invalid_parameter_value then failed:=true;end;if not failed then raise exception 'consent_bypass';end if;
 failed:=false;begin perform public.submit_project_claim_application('가상 검증 약국','가상 주소','검증 신청자','01000000000','0000000000','12345',lp,ap,true,date '2000-01-01',false);exception when invalid_parameter_value then failed:=true;end;if not failed then raise exception 'birth_consent_bypass';end if;
 cid:=public.submit_project_claim_application('가상 검증 약국','가상 주소','검증 신청자','01000000000','0000000000','12345',lp,ap,true,date '2000-01-01',true);
 if (public.own_pending_project_claim()->>'proof_complete')::boolean is not true then raise exception 'owner_completion_missing';end if;
 if public.staff_evidence_unattached(lp) then raise exception 'attached_evidence_delete_bypass';end if;
 if exists(select 1 from public.pharmacy_claim_requests where id=cid and phone_number is not null) then raise exception 'phone_plaintext';end if;
 if exists(select 1 from yakri_private.project_claim_proofs where claim_id=cid and encode(identity_cipher,'escape') like '%01000000000%') then raise exception 'identity_not_encrypted';end if;
 perform set_config('request.jwt.claim.sub',other_id::text,true);
 if public.own_pending_project_claim() is not null then raise exception 'owner_isolation';end if;
 failed:=false;begin perform public.admin_read_project_claim_proof(cid);exception when insufficient_privilege then failed:=true;end;if not failed then raise exception 'proof_admin_bypass';end if;
 failed:=false;begin perform public.submit_project_claim_application('다른 약국','가상 주소','검증 신청자','01000000000','0000000000','12345',lp,ap,true);exception when insufficient_privilege then failed:=true;end;if not failed then raise exception 'evidence_owner_bypass';end if;
 perform set_config('request.jwt.claim.sub',aid::text,true);perform set_config('request.jwt.claims',jsonb_build_object('session_id',aid)::text,true);
 r:=public.admin_read_project_claim_proof(cid);if r->>'contact_phone'<>'01000000000' or r->>'birth_date'<>'2000-01-01' or r->>'applicant_name'<>'검증 신청자' then raise exception 'proof_detail_missing';end if;
 if exists(select 1 from jsonb_array_elements(public.admin_project_claims()) row where row ? 'contact_phone' or row ? 'birth_date' or row ? 'license_number' or row ? 'business_number') then raise exception 'private_list_leak';end if;
 pid:=public.admin_approve_project_pharmacy(cid,true);if pid is null then raise exception 'complete_approval_failed';end if;
 if (select count(*) from yakri_private.project_claim_review_events where claim_id=cid)<>3 then raise exception 'audit_missing';end if;
end;$$;
rollback;
select 'consent/optional birth/evidence ownership/encryption/list masking/admin detail/audit/manual approval passed; rolled back' as verification;
