/* Data access for isolated rehearsals. Real accounts use the separate live adapter. */
(function (root) {
  "use strict";
  const D = root.YakriWorkflow;
  const session =
    new URLSearchParams(root.location.search).get("session") || "rehearsal";
  const key =
    "yakri-presentation-v1:" +
    session.replace(/[^a-z0-9_-]/gi, "").slice(0, 80);
  let memory = D.empty(),
    subscribers = new Set(),
    writing = Promise.resolve();
  const native = root.webkit?.messageHandlers?.yakriCounter || root.YakriNative;
  let nextRequest = 0;
  const pending = new Map();
  root.yakriLiveResult = (id, payload) => {
    const handler = pending.get(id);
    if (handler) {
      clearTimeout(handler.timer);
      pending.delete(id);
      payload?.error
        ? handler.reject(new Error(payload.error))
        : handler.resolve(payload);
    }
  };
  function nativeRequest(action, payload = {}) {
    return new Promise((resolve, reject) => {
      const requestId = ++nextRequest;
      const timer = setTimeout(() => {
        pending.delete(requestId);
        reject(new Error("앱 연결 응답을 기다리지 못했어요."));
      }, 15000);
      pending.set(requestId, { resolve, reject, timer });
      const message = { requestId, action, ...payload };
      if (native === root.YakriNative)
        native.postMessage(JSON.stringify(message));
      else native.postMessage(message);
    });
  }
  function read() {
    if (native) return memory;
    try {
      const raw = root.localStorage.getItem(key);
      const value = raw ? JSON.parse(raw) : memory;
      return value.schema === 1 &&
        Array.isArray(value.inquiries) &&
        Array.isArray(value.stock)
        ? value
        : memory;
    } catch (_) {
      return memory;
    }
  }
  function notify() {
    for (const callback of subscribers) callback(D.clone(memory));
  }
  let channel;
  try {
    channel = new BroadcastChannel(key);
    channel.onmessage = () => {
      memory = read();
      notify();
    };
  } catch (_) {
    /* Native persistence uses its bridge. */
  }
  root.addEventListener("storage", (e) => {
    if (e.key === key) {
      memory = read();
      notify();
    }
  });
  async function persist(state) {
    memory = state;
    try {
      root.localStorage.setItem(key, JSON.stringify(state));
    } catch (_) {
      /* Keep the session available in memory. */
    }
    if (native) await nativeRequest("presentation.save", { session, state });
    channel?.postMessage({ revision: state.revision });
    notify();
  }
  function newRequestId() {
    // loadHtmlString has an opaque origin on some WebViews: getRandomValues is
    // supported there even when the secure-context randomUUID API is absent.
    const bytes = new Uint8Array(16);
    root.crypto.getRandomValues(bytes);
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    const hex = [...bytes]
      .map((value) => value.toString(16).padStart(2, "0"))
      .join("");
    return [
      hex.slice(0, 8),
      hex.slice(8, 12),
      hex.slice(12, 16),
      hex.slice(16, 20),
      hex.slice(20),
    ].join("-");
  }
  const repository = {
    newRequestId,
    get: () => D.clone(read()),
    subscribe(callback) {
      subscribers.add(callback);
      return () => subscribers.delete(callback);
    },
    async ready() {
      if (native) {
        try {
          const value = await nativeRequest("presentation.load", { session });
          if (value.state?.schema === 1) memory = value.state;
        } catch (_) {
          /* A fresh session remains usable. */
        }
      } else memory = read();
      return repository.get();
    },
    change(mutate) {
      const perform = async () => {
        const run = async () => {
          const state = read();
          const result = await mutate(state);
          await persist(state);
          return result;
        };
        return root.navigator.locks
          ? root.navigator.locks.request(key, run)
          : run();
      };
      const result = writing.then(perform);
      writing = result.catch(() => {});
      return result;
    },
    seed({ stock, pharmacies }) {
      return repository.change((state) => {
        if (stock?.length && !state.stock.length)
          state.stock = stock.map((row) => ({ ...row, version: 1 }));
        if (pharmacies?.length && !state.pharmacies.length)
          state.pharmacies = pharmacies;
      });
    },
    reset() {
      return repository.change((state) => {
        const fresh = D.empty();
        fresh.revision = state.revision + 1;
        Object.assign(state, fresh);
      });
    },
    nativeRequest,
    isNative: Boolean(native),
  };
  root.YakriRepository = repository;
})(window);
