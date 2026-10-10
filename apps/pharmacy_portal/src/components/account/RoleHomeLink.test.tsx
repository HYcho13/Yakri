// @vitest-environment jsdom
import {
  act,
  cleanup,
  fireEvent,
  render,
  screen,
  waitFor,
} from "@testing-library/react";
import { afterEach, expect, it, vi } from "vitest";
import { RoleHomeLink } from "./RoleHomeLink";
import type { PatientAccount } from "../../features/patient/patientAccountRepository";
type Role = "admin" | "pharmacist" | "user";
function fake(role: Role) {
  let user: PatientAccount | null = { id: "qa", email: "qa@example.invalid" };
  let listener: (user: PatientAccount | null) => void = () => {};
  const repository = {
    currentUser: vi.fn(async () => user),
    landingRole: vi.fn(async () => role),
    watchAuth: (next: typeof listener) => {
      listener = next;
      return () => {
        listener = () => {};
      };
    },
  };
  return {
    repository,
    signOut() {
      user = null;
      listener(null);
    },
  };
}
afterEach(() => {
  cleanup();
  window.history.replaceState(null, "", "/");
});
it("guest logo opens the introduction", async () => {
  render(<RoleHomeLink repository={null}>YakRi</RoleHomeLink>);
  fireEvent.click(screen.getByRole("link", { name: "YakRi 소개로 이동" }));
  await waitFor(() => expect(window.location.hash).toBe("#/"));
});
for (const [role, home] of [
  ["admin", "#/admin"],
  ["pharmacist", "#/pharmacy-workspace"],
  ["user", "#/nearby"],
] as const) {
  it(`${role} logo rechecks the server role and opens ${home}`, async () => {
    const { repository } = fake(role);
    render(<RoleHomeLink repository={repository}>YakRi</RoleHomeLink>);
    const link = await screen.findByRole("link", {
      name: "YakRi 내 기본 화면으로 이동",
    });
    expect(link.getAttribute("href")).toBe(home);
    fireEvent.click(link);
    await waitFor(() => expect(window.location.hash).toBe(home));
    expect(repository.landingRole).toHaveBeenCalledTimes(2);
  });
}
it("a changed role takes effect at click time", async () => {
  const { repository } = fake("admin");
  render(<RoleHomeLink repository={repository}>YakRi</RoleHomeLink>);
  const link = await screen.findByRole("link", {
    name: "YakRi 내 기본 화면으로 이동",
  });
  repository.landingRole.mockResolvedValue("user");
  fireEvent.click(link);
  await waitFor(() => expect(window.location.hash).toBe("#/nearby"));
});
it("server role failure keeps the current page and offers retry", async () => {
  window.history.replaceState(null, "", "/#/inbox");
  const { repository } = fake("user");
  repository.landingRole.mockRejectedValue(new Error("unavailable"));
  render(<RoleHomeLink repository={repository}>YakRi</RoleHomeLink>);
  fireEvent.click(screen.getByRole("link"));
  await screen.findByRole("alert");
  expect(window.location.hash).toBe("#/inbox");
  repository.landingRole.mockResolvedValue("user");
  fireEvent.click(screen.getByRole("link"));
  await waitFor(() => expect(window.location.hash).toBe("#/nearby"));
});
it("a late old-account role result cannot navigate after signout", async () => {
  window.history.replaceState(null, "", "/#/web");
  const account = fake("admin");
  render(<RoleHomeLink repository={account.repository}>YakRi</RoleHomeLink>);
  const link = await screen.findByRole("link", {
    name: "YakRi 내 기본 화면으로 이동",
  });
  let complete!: (role: Role) => void;
  account.repository.landingRole.mockImplementationOnce(
    () =>
      new Promise<Role>((resolve) => {
        complete = resolve;
      }),
  );
  fireEvent.click(link);
  await waitFor(() => expect(complete).toBeTypeOf("function"));
  await act(async () => {
    account.signOut();
    complete("admin");
  });
  await screen.findByRole("link", { name: "YakRi 소개로 이동" });
  expect(window.location.hash).toBe("#/web");
});
