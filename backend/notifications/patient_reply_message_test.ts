import { patientReplyMessage } from "../supabase/functions/_shared/staff-push/patient_reply_message.ts";
const answered = "2026-12-09T03:26:00Z";
const expiry = "2026-12-09T03:36:00Z";
const now = Date.parse(answered) + 1000;
const base = {
  fid: "abcdefghijklmnopqrstuv",
  activity_token: null,
  phase: "answered" as const,
  responded_at: answered,
  expires_at: expiry,
};

Deno.test("ordinary reply uses a generic alert and expires with the response", () => {
  const payload = patientReplyMessage(base, now);
  if (!payload || !("notification" in payload)) {
    throw Error("expected a notification");
  }
  if (payload.notification?.title !== "문의 답변이 도착했어요") {
    throw Error("unexpected alert");
  }
  if (
    payload.apns.headers["apns-expiration"] !==
      String(Date.parse(expiry) / 1000)
  ) throw Error("wrong expiry");
});

Deno.test("ActivityKit updates encode Swift Date and never include medicine names", () => {
  const payload = patientReplyMessage({
    ...base,
    activity_token: "a".repeat(64),
    phase: "answered_demo",
  }, now);
  if (!payload || !("live_activity_token" in payload.apns)) {
    throw Error("missing ActivityKit token");
  }
  const aps = payload.apns.payload.aps;
  if (
    !("event" in aps) || aps.event !== "update" ||
    aps["content-state"].phase !== "answered_demo" ||
    aps["content-state"].checkedAt !== Date.parse(answered) / 1000 - 978307200
  ) {
    throw Error("unexpected ActivityKit state");
  }
  if (JSON.stringify(payload).includes("medicineSummary")) {
    throw Error("medicine summary present");
  }
});

Deno.test("expired or malformed registrations cannot produce a provider message", () => {
  for (
    const payload of [
      patientReplyMessage(base, Date.parse(expiry)),
      patientReplyMessage({ ...base, fid: "invalid" }, now),
      patientReplyMessage({ ...base, activity_token: "invalid" }, now),
    ]
  ) {
    if (payload !== null) throw Error("invalid payload accepted");
  }
});
