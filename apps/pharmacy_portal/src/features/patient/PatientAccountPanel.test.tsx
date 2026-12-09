import { setPatientView } from "./patientViewMode";
// @vitest-environment jsdom
import {
  act,
  cleanup,
  fireEvent,
  render,
  screen,
  waitFor,
} from "@testing-library/react";
import { AuthApiError } from "@supabase/supabase-js";
import { afterEach, expect, it, vi } from "vitest";
import { PatientAccountPanel } from "./PatientAccountPanel";
import type {
  AccountMedicine,
  PatientAccount,
  PatientAccountRepository,
} from "./patientAccountRepository";

afterEach(() => {
  cleanup();
  sessionStorage.clear();
  history.replaceState(null, "", "#/web");
});

it.each([
  [
    new AuthApiError("Invalid login credentials", 400, "invalid_credentials"),
    "이메일 또는 비밀번호가 일치하지 않습니다.",
  ],
  [
    new AuthApiError("Email not confirmed", 400, "email_not_confirmed"),
    "이메일 인증을 먼저 완료해 주세요. 필요하면 인증 메일을 다시 받을 수 있어요.",
  ],
  [
    new TypeError("Failed to fetch"),
    "인증을 완료하지 못했어요. 입력 정보와 네트워크 연결을 확인해 주세요.",
  ],
])("로그인 오류에 맞는 안내를 표시한다 (%s)", async (error, message) => {
  const signIn = vi.fn().mockRejectedValue(error);
  const repository = {
    ...roleRepository("user"),
    currentUser: async () => null,
    signIn,
  };
  render(<PatientAccountPanel repository={repository} />);

  fireEvent.change(await screen.findByLabelText("이메일"), {
    target: { value: "patient@example.test" },
  });
  fireEvent.change(screen.getByLabelText("비밀번호"), {
    target: { value: "test-password" },
  });
  fireEvent.click(screen.getByRole("button", { name: /^로그인$/ }));

  expect(await screen.findByRole("status")).toHaveProperty("textContent", message);
  expect(signIn).toHaveBeenCalledWith("patient@example.test", "test-password");
});

it("인증 이벤트를 받으면 초기 조회가 지연되어도 계정을 표시하고 오래된 응답을 무시한다", async () => {
  const user: PatientAccount = { id: "patient-1", email: "fast@example.test" };
  let authListener: (account: PatientAccount | null) => void = () => {};
  let completeInitial: (account: PatientAccount | null) => void = () => {};
  const repository = {
    currentUser: () =>
      new Promise<PatientAccount | null>((resolve) => {
        completeInitial = resolve;
      }),
    watchAuth: (listener: typeof authListener) => {
      authListener = listener;
      return () => {};
    },
    displayName: async () => "",
    hasMedicationSyncConsent: async () => false,
    hasRequiredAgreements: async () => true,
    legalUrl: () => "#",
  } as unknown as PatientAccountRepository;
  render(<PatientAccountPanel repository={repository} />);
  await act(async () => {
    authListener(user);
  });
  expect(screen.getByText(user.email)).toBeTruthy();
  expect(screen.queryByText("계정 상태를 확인하고 있어요…")).toBeNull();
  await act(async () => {
    authListener(null);
    completeInitial(user);
  });
  expect(screen.queryByText(user.email)).toBeNull();
  expect(screen.getByLabelText("이메일")).toBeTruthy();
});

it("동의 전에는 복용약을 저장하지 않고, 동의 후에만 계정 목록을 수정한다", async () => {
  let enabled = false;
  let saved: AccountMedicine[] = [];
  const replace = vi.fn(async (next: AccountMedicine[]) => {
    saved = next;
  });
  const user: PatientAccount = {
    id: "patient-1",
    email: "patient@example.test",
  };
  const repository: PatientAccountRepository = {
    currentUser: async () => user,
    watchAuth: () => () => {},
    signIn: async () => {},
    signUp: async () => "signed-in",
    resendConfirmation: async () => {},
    signOut: async () => {},
    displayName: async () => "환자",
    updateDisplayName: async () => {},
    acceptRequiredAgreements: async () => {},
    hasRequiredAgreements: async () => true,
    hasMedicationSyncConsent: async () => enabled,
    enableMedicationSync: async () => {
      enabled = true;
    },
    disableMedicationSync: async () => {
      enabled = false;
      saved = [];
    },
    listMedicines: async () => saved,
    replaceMedicines: replace,
    legalUrl: (document) => `https://example.test/${document}`,
  };

  render(<PatientAccountPanel repository={repository} />);
  expect(
    await screen.findByText("건강정보의 계정 저장·동기화에 동의합니다"),
  ).toBeTruthy();
  expect(screen.queryByLabelText("약품명")).toBeNull();
  expect(
    screen
      .getByRole("button", { name: "동기화 켜기" })
      .hasAttribute("disabled"),
  ).toBe(true);
  expect(replace).not.toHaveBeenCalled();

  fireEvent.click(
    screen.getByLabelText("건강정보의 계정 저장·동기화에 동의합니다"),
  );
  fireEvent.click(screen.getByRole("button", { name: "동기화 켜기" }));
  await waitFor(() => expect(screen.getByLabelText("약품명")).toBeTruthy());
  fireEvent.change(screen.getByLabelText("약품명"), {
    target: { value: "테스트 약" },
  });
  fireEvent.click(screen.getByRole("button", { name: "약 추가" }));
  await waitFor(() => expect(replace).toHaveBeenCalledOnce());
  expect(saved[0].displayName).toBe("테스트 약");
});

it("만료 안내에서 이메일 확인 후 명시적인 재발송만 실행하고 연속 전송을 막는다", async () => {
  const resend = vi.fn().mockResolvedValue(undefined);
  const repository = {
    currentUser: async () => null,
    watchAuth: () => () => {},
    resendConfirmation: resend,
    legalUrl: () => "#",
  } as unknown as PatientAccountRepository;
  render(
    <PatientAccountPanel
      repository={repository}
      initialMessage="인증 링크가 만료되었어요."
    />,
  );
  expect(await screen.findByText("인증 링크가 만료되었어요.")).toBeTruthy();
  fireEvent.click(screen.getByRole("button", { name: "인증 메일 다시 받기" }));
  expect(resend).not.toHaveBeenCalled();
  fireEvent.change(screen.getByLabelText("이메일"), {
    target: { value: "test@example.test" },
  });
  fireEvent.click(screen.getByRole("button", { name: "인증 메일 다시 받기" }));
  await waitFor(() => expect(resend).toHaveBeenCalledWith("test@example.test"));
  expect(
    await screen.findByRole("button", { name: "60초 후 다시 받기" }),
  ).toHaveProperty("disabled", true);
});

it("재발송 실패를 성공으로 표시하지 않고 다시 시도할 수 있다", async () => {
  const repository = {
    currentUser: async () => null,
    watchAuth: () => () => {},
    resendConfirmation: vi.fn().mockRejectedValue(new Error("rate limited")),
    legalUrl: () => "#",
  } as unknown as PatientAccountRepository;
  render(<PatientAccountPanel repository={repository} />);
  fireEvent.change(await screen.findByLabelText("이메일"), {
    target: { value: "test@example.test" },
  });
  fireEvent.click(screen.getByRole("button", { name: "인증 메일 다시 받기" }));
  expect(
    await screen.findByText(
      "인증 메일을 다시 보내지 못했어요. 잠시 후 다시 시도해 주세요.",
    ),
  ).toBeTruthy();
  expect(
    screen.getByRole("button", { name: "인증 메일 다시 받기" }),
  ).toHaveProperty("disabled", false);
});

function roleRepository(
  role: "admin" | "pharmacist" | "user",
): PatientAccountRepository {
  const user = { id: "role-user", email: "role@example.test" };
  return {
    currentUser: async () => user,
    watchAuth: () => () => {},
    landingRole: async () => role,
    displayName: async () => "",
    hasMedicationSyncConsent: async () => false,
    hasRequiredAgreements: async () => true,
    legalUrl: () => "#",
  } as unknown as PatientAccountRepository;
}
it("관리자 계정은 일반 웹 진입에서도 관리자 페이지로 이동하고 검색 권한을 열지 않는다", async () => {
  const access = vi.fn();
  history.replaceState(null, "", "#/web");
  render(
    <PatientAccountPanel
      repository={roleRepository("admin")}
      onSearchAccessChange={access}
    />,
  );
  await waitFor(() => expect(location.hash).toBe("#/admin"));
  expect(access.mock.calls.some(([id]) => id === "role-user")).toBe(false);
});
it("설정에서 명시적으로 전환한 관리자는 로그인 유지 중 일반 웹을 사용할 수 있다", async () => {
  const access = vi.fn();
  history.replaceState(null, "", "#/web");
  setPatientView("role-user", true);
  render(
    <PatientAccountPanel
      repository={roleRepository("admin")}
      onSearchAccessChange={access}
    />,
  );
  await waitFor(() => expect(access).toHaveBeenCalledWith("role-user"));
  expect(location.hash).toBe("#/web");
});
it("다른 계정의 일반 모드 선택은 관리자 기본 진입을 바꾸지 않는다", async () => {
  history.replaceState(null, "", "#/web");
  setPatientView("other-user", true);
  render(<PatientAccountPanel repository={roleRepository("admin")} />);
  await waitFor(() => expect(location.hash).toBe("#/admin"));
});
it("서버 역할 조회에 실패하면 일반 검색 접근도 열지 않는다", async () => {
  const access = vi.fn();
  const repo = roleRepository("user");
  repo.landingRole = async () => {
    throw new Error("offline");
  };
  render(
    <PatientAccountPanel repository={repo} onSearchAccessChange={access} />,
  );
  await screen.findByText(
    "계정 역할을 확인하지 못했어요. 새로고침 후 다시 확인해 주세요.",
  );
  expect(access.mock.calls.some(([id]) => id === "role-user")).toBe(false);
});

it("Login/logout replaces account content immediately and never restores the previous password", async () => {
  let user: PatientAccount | null = null;
  let listener: (user: PatientAccount | null) => void = () => {};
  const repository: PatientAccountRepository = {
    currentUser: async () => user,
    watchAuth: (fn) => {
      listener = fn;
      return () => {};
    },
    signIn: async () => {
      user = { id: "motion-qa", email: "motion@example.test" };
      listener(user);
    },
    signUp: async () => "verify-email",
    resendConfirmation: async () => {},
    signOut: async () => {
      user = null;
      listener(null);
    },
    displayName: async () => "",
    updateDisplayName: async () => {},
    hasRequiredAgreements: async () => true,
    acceptRequiredAgreements: async () => {},
    hasMedicationSyncConsent: async () => false,
    enableMedicationSync: async () => {},
    disableMedicationSync: async () => {},
    listMedicines: async () => [],
    replaceMedicines: async () => {},
    legalUrl: () => "#",
  };
  render(<PatientAccountPanel repository={repository} />);
  fireEvent.change(await screen.findByLabelText("이메일"), {
    target: { value: "motion@example.test" },
  });
  fireEvent.change(screen.getByLabelText("비밀번호"), {
    target: { value: "qa-motion-password" },
  });
  fireEvent.submit(
    screen.getByRole("button", { name: "로그인" }).closest("form")!,
  );
  await screen.findByText("motion@example.test");
  fireEvent.click(screen.getByRole("button", { name: "로그아웃" }));
  const password = (await screen.findByLabelText(
    "비밀번호",
  )) as HTMLInputElement;
  expect(password.value).toBe("");
  expect(password.type).toBe("password");
  expect(screen.queryByText("motion@example.test")).toBeNull();
});

it("명시적으로 웹 검색을 선택한 담당자는 역할 홈으로 튕기지 않는다", async () => {
  const access = vi.fn();
  history.replaceState(null, "", "#/web?view=patient");
  render(
    <PatientAccountPanel
      repository={roleRepository("pharmacist")}
      onSearchAccessChange={access}
    />,
  );
  await waitFor(() => expect(access).toHaveBeenCalledWith("role-user"));
  expect(location.hash).toBe("#/web?view=patient");
});
