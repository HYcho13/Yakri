export type PatientReply = {
  fid: string;
  activity_token: string | null;
  phase: "answered" | "answered_demo";
  responded_at: string;
  expires_at: string;
};
const referenceEpoch = 978307200;
const collapseKey = "yakri-patient-reply";

export function patientReplyMessage(
  reply: PatientReply,
  nowMillis = Date.now(),
) {
  const responded = Math.floor(Date.parse(reply.responded_at) / 1000);
  const expires = Math.floor(Date.parse(reply.expires_at) / 1000);
  if (
    !/^[A-Za-z0-9_-]{22}$/.test(reply.fid) ||
    !Number.isFinite(responded) || !Number.isFinite(expires) ||
    expires * 1000 <= nowMillis ||
    responded > expires || responded * 1000 > nowMillis ||
    !["answered", "answered_demo"].includes(reply.phase)
  ) return null;

  const alert = {
    title: reply.phase === "answered_demo"
      ? "시연 답변이 도착했어요"
      : "문의 답변이 도착했어요",
    body: "약리에서 확인해 주세요.",
  };
  if (reply.activity_token !== null) {
    if (
      !/^[a-f0-9]{32,256}$/.test(reply.activity_token) ||
      reply.activity_token.length % 2 !== 0
    ) return null;
    return {
      fid: reply.fid,
      apns: {
        live_activity_token: reply.activity_token,
        headers: { "apns-priority": "10", "apns-expiration": String(expires) },
        payload: {
          aps: {
            timestamp: responded,
            event: "update",
            "content-state": {
              phase: reply.phase,
              checkedAt: responded - referenceEpoch,
            },
            "stale-date": expires,
            alert,
          },
        },
      },
    };
  }
  return {
    fid: reply.fid,
    notification: alert,
    android: {
      collapse_key: collapseKey,
      ttl: `${expires - Math.floor(nowMillis / 1000)}s`,
      notification: { tag: collapseKey, sound: "default" },
    },
    apns: {
      headers: {
        "apns-collapse-id": collapseKey,
        "apns-expiration": String(expires),
      },
      payload: { aps: { sound: "default" } },
    },
  };
}
