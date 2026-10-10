import { expect, it, vi } from "vitest";
import type { SupabaseClient } from "@supabase/supabase-js";
import { SupabaseStaffWorkspaceRepository } from "./staffWorkspaceRepository";

it("담당자 가입은 업무용 인증 복귀 주소만 지정하고 역할 권한을 생성하지 않는다", async () => {
  const signUp = vi
    .fn()
    .mockResolvedValue({ data: { session: null }, error: null });
  const resend = vi.fn().mockResolvedValue({ error: null });
  const client = { auth: { signUp, resend } } as unknown as SupabaseClient;
  const repo = new SupabaseStaffWorkspaceRepository(
    client,
    "https://configured.example.test",
  );
  expect(await repo.signUp(" staff@example.test ", "test-password")).toBe(
    "verify-email",
  );
  expect(signUp).toHaveBeenCalledWith({
    email: "staff@example.test",
    password: "test-password",
    options: {
      emailRedirectTo: "https://yakri-demo.pages.dev/?auth_callback=staff",
    },
  });
  await repo.resendConfirmation(" staff@example.test ");
  expect(resend).toHaveBeenCalledWith({
    type: "signup",
    email: "staff@example.test",
    options: {
      emailRedirectTo: "https://yakri-demo.pages.dev/?auth_callback=staff",
    },
  });
});
it("등록은 동의가 있을 때만 기존 암호화 RPC에 전달하고 권한은 서버값으로만 판단한다", async () => {
  const rpc = vi.fn().mockResolvedValue({
    data: {
      can_respond: false,
      registration: { status: "approved", credential_last4: "1234" },
    },
    error: null,
  });
  const repo = new SupabaseStaffWorkspaceRepository(
    { rpc } as unknown as SupabaseClient,
    "https://configured.example.test",
  );
  const draft = {
    pharmacyName: " 검증용 약국 ",
    address: " 검증용 주소 ",
    credentialKind: "pharmacist_license" as const,
    credentialNumber: " 0000-1234 ",
    consent: false,
    applicantName: " 테스트 약사 ",
    contactPhone:"01000000000",
    licenseObject: "owner/license.png",
    affiliationObject: "owner/affiliation.png",
  };
  await expect(repo.submitRegistration(draft)).rejects.toThrow("동의");
  expect(rpc).not.toHaveBeenCalled();
  await repo.submitRegistration({ ...draft, consent: true });
  expect(rpc).toHaveBeenCalledWith("submit_pharmacist_application_v2", {
    pharmacy_name: "검증용 약국",
    pharmacy_address: "검증용 주소",
    applicant_name: "테스트 약사",
    contact_phone:"01000000000",birth_date:null,accepted_birth_consent:false,
    license_number: "0000-1234",
    license_object: "owner/license.png",
    affiliation_object: "owner/affiliation.png",
    accepted_collection_consent: true,
  });
  expect(await repo.allowed()).toBe(false);
});
