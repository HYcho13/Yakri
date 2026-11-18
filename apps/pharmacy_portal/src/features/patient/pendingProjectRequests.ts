/** Durable account-scoped retry records. Request bodies are never persisted. */
export type PendingProjectCredential = {
  id: string;
  token: string;
  result?: string;
};
export interface PendingProjectRequests {
  send<T>(
    owner: string,
    request: unknown,
    operation: (
      credential: PendingProjectCredential,
    ) => Promise<{ value: T; resultId: string }>,
  ): Promise<T>;
  acknowledge(
    owner: string,
    resultId: string,
    stillOwner?: () => Promise<boolean>,
  ): Promise<void>;
  clearUnresolved(
    owner: string,
    stillOwner?: () => Promise<boolean>,
  ): Promise<void>;
  removeAccount(owner: string): Promise<void>;
}
type Entry = { fingerprint: string; iv: Uint8Array; ciphertext: ArrayBuffer };
type State = {
  owner: string;
  encryptKey: CryptoKey;
  matchKey: CryptoKey;
  entries: Entry[];
};
const databaseName = "yakri-project-inquiry-retry-v1";
const storeName = "owners";

function assertAvailable() {
  if (
    !globalThis.isSecureContext || !globalThis.crypto?.subtle ||
    !globalThis.crypto.randomUUID || !globalThis.indexedDB ||
    !navigator.locks?.request
  ) {
    throw new Error(
      "안전한 재시도 저장소를 사용할 수 없어요. 최신 브라우저에서 다시 시도해 주세요.",
    );
  }
}
function openDatabase(): Promise<IDBDatabase> {
  return new Promise((resolve, reject) => {
    const req = indexedDB.open(databaseName, 1);
    req.onupgradeneeded = () =>
      req.result.createObjectStore(storeName, { keyPath: "owner" });
    req.onsuccess = () => resolve(req.result);
    req.onerror = () =>
      reject(req.error ?? new Error("안전한 저장소를 열지 못했어요."));
    req.onblocked = () =>
      reject(
        new Error("다른 탭에서 저장소를 사용 중이에요. 다시 시도해 주세요."),
      );
  });
}
function readState(db: IDBDatabase, owner: string): Promise<State | undefined> {
  return new Promise((resolve, reject) => {
    const transaction = db.transaction(storeName, "readonly");
    const req = transaction.objectStore(storeName).get(owner);
    req.onsuccess = () => resolve(req.result as State | undefined);
    req.onerror = () => reject(req.error);
    transaction.onabort = () => reject(transaction.error);
  });
}
function writeState(db: IDBDatabase, state: State): Promise<void> {
  return new Promise((resolve, reject) => {
    const transaction = db.transaction(storeName, "readwrite");
    transaction.objectStore(storeName).put(state);
    transaction.oncomplete = () => resolve();
    transaction.onerror = () => reject(transaction.error);
    transaction.onabort = () => reject(transaction.error);
  });
}
async function newState(owner: string): Promise<State> {
  const encryptKey = await crypto.subtle.generateKey(
    { name: "AES-GCM", length: 256 },
    false,
    ["encrypt", "decrypt"],
  );
  const matchKey = await crypto.subtle.generateKey(
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  return { owner, encryptKey, matchKey, entries: [] };
}
function validateState(state: State, owner: string) {
  if (
    state.owner !== owner || !state.encryptKey || !state.matchKey ||
    !Array.isArray(state.entries) || state.encryptKey.extractable ||
    state.matchKey.extractable
  ) {
    throw new Error(
      "저장된 요청 정보를 확인하지 못했어요. 문의 기록을 먼저 확인해 주세요.",
    );
  }
}
async function fingerprint(state: State, payload: unknown): Promise<string> {
  const bytes = new TextEncoder().encode(JSON.stringify(payload));
  const mac = await crypto.subtle.sign("HMAC", state.matchKey, bytes);
  return Array.from(
    new Uint8Array(mac),
    (byte) => byte.toString(16).padStart(2, "0"),
  ).join("");
}
async function encrypt(
  state: State,
  data: PendingProjectCredential,
): Promise<Pick<Entry, "iv" | "ciphertext">> {
  const iv = crypto.getRandomValues(new Uint8Array(12));
  const bytes = new TextEncoder().encode(JSON.stringify(data));
  const ciphertext = await crypto.subtle.encrypt(
    {
      name: "AES-GCM",
      iv,
      additionalData: new TextEncoder().encode(state.owner),
    },
    state.encryptKey,
    bytes,
  );
  return { iv, ciphertext };
}
async function decrypt(
  state: State,
  entry: Entry,
): Promise<PendingProjectCredential> {
  const plain = await crypto.subtle.decrypt(
    {
      name: "AES-GCM",
      iv: entry.iv as Uint8Array<ArrayBuffer>,
      additionalData: new TextEncoder().encode(state.owner),
    },
    state.encryptKey,
    entry.ciphertext,
  );
  const data = JSON.parse(
    new TextDecoder().decode(plain),
  ) as PendingProjectCredential;
  if (
    typeof data.id !== "string" || typeof data.token !== "string" ||
    (data.result !== undefined && typeof data.result !== "string")
  ) {
    throw new Error("저장된 요청 정보를 확인하지 못했어요.");
  }
  return data;
}

export class BrowserPendingProjectRequests implements PendingProjectRequests {
  async send<T>(
    owner: string,
    request: unknown,
    operation: (
      credential: PendingProjectCredential,
    ) => Promise<{ value: T; resultId: string }>,
  ): Promise<T> {
    assertAvailable();
    return navigator.locks.request(
      `yakri-project-inquiry:${owner}`,
      async () => {
        const db = await openDatabase();
        try {
          let state = await readState(db, owner);
          if (!state) {
            state = await newState(owner);
            await writeState(db, state);
          }
          validateState(state, owner);
          const hash = await fingerprint(state, request);
          let entry = state.entries.find((item) => item.fingerprint === hash);
          let credential: PendingProjectCredential;
          if (entry) credential = await decrypt(state, entry);
          else {
            if (state.entries.length >= 100) {
              throw new Error(
                "확인되지 않은 문의가 많아요. 문의 기록을 확인해 주세요.",
              );
            }
            credential = {
              id: crypto.randomUUID(),
              token: crypto.randomUUID(),
            };
            entry = { fingerprint: hash, ...await encrypt(state, credential) };
            state.entries.push(entry);
            // Persist before network; any failure is closed, never a legacy RPC fallback.
            await writeState(db, state);
          }
          const { value, resultId } = await operation(credential);
          if (!resultId) {
            throw new Error(
              "문의 결과를 확인하지 못했어요. 문의 기록을 확인해 주세요.",
            );
          }
          Object.assign(
            entry,
            await encrypt(state, { ...credential, result: resultId }),
          );
          await writeState(db, state);
          return value;
        } finally {
          db.close();
        }
      },
    );
  }
  async clearUnresolved(
    owner: string,
    stillOwner?: () => Promise<boolean>,
  ): Promise<void> {
    assertAvailable();
    await navigator.locks.request(
      `yakri-project-inquiry:${owner}`,
      async () => {
        const db = await openDatabase();
        try {
          const state = await readState(db, owner);
          if (!state) return;
          validateState(state, owner);
          const keep: Entry[] = [];
          for (
            const entry of state.entries
          ) if ((await decrypt(state, entry)).result) keep.push(entry);
          if (stillOwner && !(await stillOwner())) {
            throw new Error("계정이 변경되어 요청을 정리하지 않았어요.");
          }
          state.entries = keep;
          await writeState(db, state);
        } finally {
          db.close();
        }
      },
    );
  }
  /** Call after account deletion has succeeded; no raw request data is stored. */
  async removeAccount(owner: string): Promise<void> {
    assertAvailable();
    await navigator.locks.request(
      `yakri-project-inquiry:${owner}`,
      async () => {
        const db = await openDatabase();
        try {
          await new Promise<void>((resolve, reject) => {
            const transaction = db.transaction(storeName, "readwrite");
            transaction.objectStore(storeName).delete(owner);
            transaction.oncomplete = () => resolve();
            transaction.onerror = () => reject(transaction.error);
            transaction.onabort = () => reject(transaction.error);
          });
        } finally {
          db.close();
        }
      },
    );
  }
  async acknowledge(
    owner: string,
    resultId: string,
    stillOwner?: () => Promise<boolean>,
  ): Promise<void> {
    assertAvailable();
    await navigator.locks.request(
      `yakri-project-inquiry:${owner}`,
      async () => {
        const db = await openDatabase();
        try {
          const state = await readState(db, owner);
          if (!state) return;
          validateState(state, owner);
          const keep: Entry[] = [];
          for (const entry of state.entries) {
            if ((await decrypt(state, entry)).result !== resultId) {
              keep.push(
                entry,
              );
            }
          }
          if (keep.length !== state.entries.length) {
            if (stillOwner && !(await stillOwner())) return;
            state.entries = keep;
            await writeState(db, state);
          }
        } finally {
          db.close();
        }
      },
    );
  }
}
