/* Existing Supabase connection. Credentials stay in this adapter's memory. */
(function (root) {
  "use strict";
  class LiveRepository {
    constructor(config = {}) {
      this.url = config.url;
      this.key = config.key;
      this.session = null;
    }
    get configured() {
      return (
        /^https:\/\/[a-z0-9]+\.supabase\.co$/.test(this.url || "") &&
        Boolean(this.key)
      );
    }
    async request(path, body, auth = true, method = "POST") {
      if (!this.configured)
        throw new Error("Supabase 공개 연결 설정을 먼저 확인해 주세요.");
      if (auth && !this.session?.access_token)
        throw new Error("실서버 계정으로 로그인해 주세요.");
      const response = await fetch(this.url + path, {
        method,
        headers: {
          apikey: this.key,
          "Content-Type": "application/json",
          ...(auth
            ? { Authorization: "Bearer " + this.session.access_token }
            : {}),
        },
        ...(method === "GET" ? {} : { body: JSON.stringify(body) }),
        signal: AbortSignal.timeout(15000),
      });
      if (!response.ok) {
        if (response.status === 401 || response.status === 403) {
          const error = new Error(
            "로그인과 승인된 약국 권한을 다시 확인해 주세요.",
          );
          error.status = response.status;
          throw error;
        }
        if (response.status === 409)
          throw new Error(
            "다른 작업에서 상태가 바뀌었어요. 새로고침해 주세요.",
          );
        throw new Error(
          "서버 요청을 처리하지 못했어요. 연결과 서버 배포 상태를 확인해 주세요.",
        );
      }
      const raw = await response.text();
      return raw ? JSON.parse(raw) : null;
    }
    async signIn(email, password) {
      this.session = await this.request(
        "/auth/v1/token?grant_type=password",
        { email, password },
        false,
      );
      return this.session.user;
    }
    async signOut() {
      try {
        if (this.session) await this.request("/auth/v1/logout?scope=local", {});
      } finally {
        this.session = null;
      }
    }
    rpc(name, args = {}) {
      if (!/^[a-z_]+$/.test(name)) throw new Error("잘못된 API예요.");
      return this.request("/rest/v1/rpc/" + name, args);
    }
    async staffPharmacies() {
      await this.rpc("get_staff_account_context");
      return this.rpc("list_demo_operator_pharmacies");
    }
    inquiries(pharmacy) {
      return this.rpc("list_demo_operator_inquiries", {
        selected_pharmacy_id: pharmacy,
      });
    }
    receive(id) {
      return this.rpc("receive_demo_operator_inquiry", {
        target_inquiry_id: id,
      });
    }
    respond(id, statuses, valid, memos, requestId) {
      return this.rpc("terminal_response_action", {
        target_inquiry_id: id,
        action_name: "respond",
        request_key: requestId,
        details: { statuses, valid_minutes: valid, memo_codes: memos },
      });
    }
    responseAction(id, action) {
      return this.rpc("terminal_response_action", {
        target_inquiry_id: id,
        action_name: action,
        request_key: root.YakriRepository.newRequestId(),
        details: {},
      });
    }
    inventory(pharmacy, offset = 0) {
      return this.rpc("inventory_list", {
        selected_pharmacy_id: pharmacy,
        search_text: "",
        page_offset: offset,
      });
    }
    async allInventory(pharmacy) {
      const rows = [],
        seen = new Set();
      let offset = 0;
      while (true) {
        const page = await this.inventory(pharmacy, offset);
        for (const row of page.rows) {
          if (seen.has(row.product_code))
            throw new Error("재고가 갱신됐어요. 다시 읽어 주세요.");
          seen.add(row.product_code);
          rows.push(row);
        }
        offset += page.rows.length;
        if (offset >= page.total || !page.rows.length) return { ...page, rows };
        if (offset > 100000)
          throw new Error("재고 목록의 범위를 확인해 주세요.");
      }
    }
    search(query) {
      return this.rpc("search_medicines", {
        search_query: query,
        result_limit: 20,
      });
    }
  }
  root.YakriLiveRepository = LiveRepository;
})(window);
