import {
  type AccountDeletionDependencies,
  handleAccountDeletion,
} from "./account_deletion.ts";

function assertEquals(actual: unknown, expected: unknown): void {
  if (JSON.stringify(actual) !== JSON.stringify(expected)) {
    throw new Error(
      `Expected ${JSON.stringify(expected)}, got ${JSON.stringify(actual)}`,
    );
  }
}

function dependencies(overrides: Partial<AccountDeletionDependencies> = {}) {
  const calls: string[] = [];
  const value: AccountDeletionDependencies = {
    async getAuthenticatedUser() {
      calls.push("authenticate");
      return { id: "user-1", email: "person@example.com" };
    },
    async verifyPassword() {
      calls.push("verify");
      return "user-1";
    },
    async cancelOpenInquiries() {
      calls.push("cancel");
    },
    async revokeSessions() {
      calls.push("revoke");
    },
    async deleteUser() {
      calls.push("delete");
    },
    ...overrides,
  };
  return { calls, value };
}

const request = (body: unknown, token = "valid-token") =>
  new Request("https://example.test/delete-account", {
    method: "POST",
    headers: {
      authorization: `Bearer ${token}`,
      "content-type": "application/json",
    },
    body: JSON.stringify(body),
  });

Deno.test("requires an authenticated session", async () => {
  const { value } = dependencies();
  const response = await handleAccountDeletion(
    new Request("https://example.test/delete-account", { method: "POST" }),
    value,
  );
  assertEquals(response.status, 401);
});

Deno.test("answers browser CORS preflight without running deletion", async () => {
  let dependencyCalled = false;
  const response = await handleAccountDeletion(
    new Request("https://example.test/delete-account", { method: "OPTIONS" }),
    {
      async getAuthenticatedUser() {
        dependencyCalled = true;
        return { id: "user-id", email: "qa@example.com" };
      },
      async verifyPassword() {
        dependencyCalled = true;
        return "user-id";
      },
      async cancelOpenInquiries() {
        dependencyCalled = true;
      },
      async revokeSessions() {
        dependencyCalled = true;
      },
      async deleteUser() {
        dependencyCalled = true;
      },
    },
  );

  assertEquals(response.status, 200);
  assertEquals(response.headers.get("access-control-allow-origin"), "*");
  assertEquals(dependencyCalled, false);
});

Deno.test("does not delete when password verification fails", async () => {
  const { calls, value } = dependencies({
    async verifyPassword() {
      throw new Error("invalid credentials");
    },
  });
  const response = await handleAccountDeletion(
    request({ password: "wrong", confirmation: "DELETE" }),
    value,
  );
  assertEquals(response.status, 403);
  assertEquals(calls, ["authenticate"]);
});

Deno.test("cancels inquiries, revokes sessions, then deletes the user", async () => {
  const { calls, value } = dependencies();
  const response = await handleAccountDeletion(
    request({ password: "correct", confirmation: "DELETE" }),
    value,
  );
  assertEquals(response.status, 200);
  assertEquals(calls, ["authenticate", "verify", "cancel", "revoke", "delete"]);
});
