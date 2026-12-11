(function (root) {
  "use strict";
  root.YakriTerminal = function (ui) {
    const { S, INV, INQ } = ui,
      D = root.YakriWorkflow,
      repo = root.YakriRepository;
    const serverOnly =
      new URLSearchParams(location.search).get("mode") === "server";
    let pharmacy = new URLSearchParams(location.search).get("pharmacy") || "1";
    let batch = null,
      workbook = null,
      filename = "",
      undoId = null,
      busy = false,
      live = null,
      liveScopes = [],
      reconnectRequired = false;
    let liveRows = [],
      lastSettings = "",
      keepAwake = null,
      signature = "";
    const safetyDraft = {},
      responseKeys = {};
    function responseKey(q) {
      const fingerprint = JSON.stringify([
        S.drafts[q.id],
        S.valid[q.id] || 30,
        S.memo[q.id] || [],
      ]);
      if (responseKeys[q.id]?.fingerprint !== fingerprint)
        responseKeys[q.id] = {
          fingerprint,
          key: root.YakriRepository.newRequestId(),
        };
      return responseKeys[q.id].key;
    }
    const notified = new Set();
    let previousLow = null,
      previousInquiries = null,
      audio = null;
    document.addEventListener(
      "pointerdown",
      () => {
        if (!audio && root.AudioContext) audio = new AudioContext();
        audio?.resume().catch(() => {});
        if (S.set.keepAwake && navigator.wakeLock)
          navigator.wakeLock
            .request("screen")
            .then((lock) => {
              keepAwake = lock;
            })
            .catch(() => {});
      },
      { once: true },
    );
    function signal() {
      if (!S.set.sound) return;
      navigator.vibrate?.(150);
      if (audio?.state === "running") {
        const tone = audio.createOscillator(),
          gain = audio.createGain();
        tone.frequency.value = 880;
        gain.gain.setValueAtTime(0.08, audio.currentTime);
        gain.gain.exponentialRampToValueAtTime(0.001, audio.currentTime + 0.25);
        tone.connect(gain);
        gain.connect(audio.destination);
        tone.start();
        tone.stop(audio.currentTime + 0.25);
      }
    }
    const escape = (value) =>
      String(value ?? "").replace(
        /[&<>"']/g,
        (c) =>
          ({
            "&": "&amp;",
            "<": "&lt;",
            ">": "&gt;",
            '"': "&quot;",
            "'": "&#39;",
          })[c],
      );
    function stateIntoUi(state) {
      if (live || serverOnly) return;
      INV.splice(0, INV.length, ...D.clone(D.stockFor(state, pharmacy)));
      INQ.splice(
        0,
        INQ.length,
        ...D.clone(
          state.inquiries
            .filter((q) => q.pharmacyId === pharmacy)
            .map((q) => ({
              ...q,
              status:
                q.status === "cancelled"
                  ? "expired"
                  : q.status === "new" && q.expires <= Date.now()
                    ? "expired"
                    : q.status,
              memos: (q.memos || []).map((n) => ui.MEMOS[n]).filter(Boolean),
            })),
        ),
      );
      for (const row of INV)
        if (safetyDraft[row.code] !== undefined)
          row.safe = safetyDraft[row.code];
      S.recv = D.intakeOpen(state, pharmacy, Date.now());
      S.pauseUntil = state.intake[pharmacy]?.until || null;
      if (!INQ.some((q) => q.id === S.sel))
        S.sel = INQ.find((q) => q.status === "new")?.id || INQ[0]?.id || null;
      const settingsKey = JSON.stringify(state.settings[pharmacy] || {});
      if (lastSettings !== settingsKey) {
        Object.assign(S.set, state.settings[pharmacy]);
        lastSettings = settingsKey;
      }
      if (state.settings[pharmacy]?.syncMode)
        S.sync.mode = state.settings[pharmacy].syncMode;
    }
    function clearServerView() {
      liveRows = [];
      INQ.splice(0);
      INV.splice(0);
      S.sel = null;
      S.drafts = {};
      S.memo = {};
      batch = null;
      undoId = null;
      workbook = null;
      S.up.step = 0;
      S.up.rows = [];
      S.up.res = [];
      S.adj = {};
      S.sheet = null;
      Object.keys(safetyDraft).forEach((key) => delete safetyDraft[key]);
      Object.keys(responseKeys).forEach((key) => delete responseKeys[key]);
      S.recv = false;
      S.pauseUntil = null;
    }
    function error(caught) {
      if (live && [401, 403].includes(caught.status)) {
        reconnectRequired = true;
        live.session = null;
        clearServerView();
        ui.render();
        if (serverOnly) liveLogin();
      }
      ui.toast("처리하지 못했어요", caught.message || "다시 확인해 주세요.");
    }
    async function mutate(operation, success) {
      if (busy) return;
      busy = true;
      try {
        const result = await repo.change((state) =>
          D.atPharmacy(state, pharmacy, operation),
        );
        stateIntoUi(repo.get());
        if (success) ui.toast(success, "연결된 환자 화면에도 반영돼요.");
        else ui.render();
        return result;
      } catch (caught) {
        error(caught);
      } finally {
        busy = false;
      }
    }
    async function makePreview() {
      if (busy) return;
      busy = true;
      const selectedRows = S.up.rows,
        selectedScope = pharmacy;
      try {
        const rows = D.mappedRows(S.up.head, selectedRows, S.up.map);
        let catalog = INV,
          prepared = null;
        if (live) {
          prepared = await live.rpc("inventory_prepare", {
            selected_pharmacy_id: pharmacy,
            source_kind: "csv",
            items: rows.map((r) => ({
              product_code: r.code,
              display_name: r.name,
              quantity: r.qtyRaw,
              unit: r.unit,
              as_of: r.asof,
            })),
          });
          if (selectedRows !== S.up.rows || selectedScope !== pharmacy) return;
          // The authoritative catalog may contain items not yet stocked by this pharmacy.
          const known = new Set(INV.map((r) => r.code));
          catalog = [
            ...INV,
            ...prepared.rows
              .filter((r) => !known.has(r.product_code))
              .map((r) => ({
                code: r.product_code,
                name: r.display_name,
                unit: r.unit,
                qty: 0,
                at: 0,
                version: 0,
              })),
          ];
        }
        batch = D.preview({ ...repo.get(), stock: catalog }, rows);
        batch.id = root.YakriRepository.newRequestId();
        if (prepared) {
          for (const row of prepared.rows)
            batch.versions[row.product_code] = row.base_version;
          for (const issue of prepared.errors || []) {
            const row = batch.rows[issue.row - 1];
            if (row && row.kind !== "check") {
              row.kind = "error";
              row.why = D.safe(issue.message);
            }
          }
        }
        S.up.res = batch.rows;
        S.up.step = 2;
        S.up.rf = "all";
        ui.render();
      } catch (caught) {
        error(caught);
      } finally {
        busy = false;
      }
    }
    function chooseSheet(name) {
      if (!workbook) return;
      try {
        const matrix = root.XLSX.utils.sheet_to_json(workbook.Sheets[name], {
          header: 1,
          raw: false,
          defval: "",
        });
        const headerIndex = matrix.findIndex(
          (row) => row.filter((cell) => String(cell).trim()).length >= 3,
        );
        if (headerIndex < 0)
          throw new Error("표를 찾지 못했어요. 열 제목을 확인해 주세요.");
        const head = matrix[headerIndex].map((value) => D.safe(value));
        const rows = matrix
          .slice(headerIndex + 1)
          .filter((row) => row.some((cell) => String(cell).trim()));
        if (rows.length > 5000)
          throw new Error("한 번에 5,000품목까지 가져올 수 있어요.");
        const locked = head.map((value) => D.pii.test(value));
        const clean = rows.map((row) =>
          head.map((_, i) => (locked[i] ? "" : D.safe(row[i]))),
        );
        ui.startUpload({
          name: filename,
          size: "",
          sheet: name,
          head,
          rows: clean,
        });
        S.up.map = D.detect(head, clean);
        ui.render();
      } catch (caught) {
        if (workbook?.SheetNames.length > 1)
          simpleDialog(
            "다른 시트를 선택해 주세요",
            caught.message,
            workbook.SheetNames.map((name) => [name, () => chooseSheet(name)]),
          );
        else error(caught);
      }
    }
    async function readFile(file) {
      if (!file) return;
      try {
        if (!/\.(xlsx|xls|csv)$/i.test(file.name))
          throw new Error("엑셀이나 CSV 파일만 올릴 수 있어요.");
        if (file.size > 5 * 1024 * 1024)
          throw new Error("5MB 이하로 나눠서 올려 주세요.");
        filename = D.safe(file.name);
        const bytes = new Uint8Array(await file.arrayBuffer());
        if (/\.csv$/i.test(file.name)) {
          let raw;
          try {
            raw = new TextDecoder("utf-8", { fatal: true }).decode(bytes);
          } catch (_) {
            raw = new TextDecoder("euc-kr", { fatal: true }).decode(bytes);
          }
          workbook = root.XLSX.read(raw, {
            type: "string",
            raw: true,
            cellFormula: false,
            sheetRows: 5002,
          });
        } else
          workbook = root.XLSX.read(bytes, {
            type: "array",
            cellFormula: false,
            sheetRows: 5002,
          });
        const firstTable = workbook.SheetNames.find((name) =>
          root.XLSX.utils
            .sheet_to_json(workbook.Sheets[name], { header: 1, raw: false })
            .some(
              (row) => row.filter((cell) => String(cell).trim()).length >= 3,
            ),
        );
        chooseSheet(firstTable || workbook.SheetNames[0]);
      } catch (caught) {
        error(caught);
      }
    }
    function simpleDialog(title, text, options = []) {
      const overlay = document.createElement("div");
      overlay.className = "presentationOverlay";
      const box = document.createElement("section");
      box.className = "presentationDialog";
      box.setAttribute("role", "dialog");
      box.setAttribute("aria-modal", "true");
      const heading = document.createElement("h2");
      heading.textContent = title;
      box.append(heading);
      const p = document.createElement("p");
      p.textContent = text;
      box.append(p);
      for (const [label, action] of [...options, ["닫기", () => {}]]) {
        const button = document.createElement("button");
        button.className = "btn";
        button.textContent = label;
        button.onclick = () => {
          overlay.remove();
          action();
        };
        box.append(button);
      }
      overlay.append(box);
      document.body.append(overlay);
      box.querySelector("button")?.focus();
    }
    async function refreshLive() {
      if (!live || reconnectRequired || document.hidden) return;
      const client = live,
        scope = pharmacy;
      const current = () =>
        live === client && pharmacy === scope && !reconnectRequired;
      try {
        const rows = await client.inquiries(scope);
        if (!current()) return;
        liveRows = rows;
        INQ.splice(
          0,
          INQ.length,
          ...rows.map((q) => ({
            id: q.id,
            at: Date.parse(q.created_at),
            expires: Date.parse(q.expires_at),
            dist: q.distance_meters || 0,
            via: "서버 문의",
            status:
              q.status === "responded"
                ? "sent"
                : ["queued", "received"].includes(q.status) &&
                    Date.parse(q.expires_at) > Date.now()
                  ? "new"
                  : "expired",
            items: q.medicine_items.map((i) => ({
              code: i.productCode,
              name: i.displayName,
              ing: "",
            })),
            ans: (q.response_items || []).map((i) =>
              i.status === "consultation_possible" ? "consultation" : i.status,
            ),
            valid: Math.max(
              0,
              Math.round(
                (Date.parse(q.response_expires_at) -
                  Date.parse(q.responded_at)) /
                  60000,
              ),
            ),
            sentAt: Date.parse(q.responded_at),
            responseExpires: Date.parse(q.response_expires_at),
            memos: (q.response_memos || [])
              .map((n) => ui.MEMOS[n])
              .filter(Boolean),
          })),
        );
        try {
          const result = await client.allInventory(scope);
          if (!current()) return;
          INV.splice(
            0,
            INV.length,
            ...result.rows.map((r) => ({
              code: r.product_code,
              name: r.display_name,
              qty: r.quantity,
              unit: r.unit,
              safe: r.safety_stock || 0,
              exp: r.expiry_month || "",
              src: r.source_type === "csv" ? "file" : "pos",
              at: Date.parse(r.as_of),
              version: r.version,
            })),
          );
        } catch (caught) {
          INV.splice(0);
          if ([401, 403].includes(caught.status)) throw caught;
        }
        if (!INQ.some((q) => q.id === S.sel)) S.sel = INQ[0]?.id || null;
        const intake = await client.rpc("terminal_intake", {
          selected_pharmacy_id: scope,
        });
        if (!current()) return;
        S.recv = intake.receiving;
        S.pauseUntil = intake.pause_until
          ? Date.parse(intake.pause_until)
          : null;
        ui.render();
      } catch (caught) {
        if (!current()) return;
        INQ.splice(0);
        INV.splice(0);
        error(caught);
      }
    }
    function settingsDialog(kind) {
      if (live) {
        simpleDialog(
          "실서버 약국 관리",
          "약국 정보와 담당자 승인은 기존 서버의 약국 준비·관리 화면에서 변경해 주세요. 이 단말기는 승인 결과를 다시 확인합니다.",
        );
        return;
      }
      const overlay = document.createElement("div");
      overlay.className = "presentationOverlay";
      const form = document.createElement("form");
      form.className = "presentationDialog";
      const state = repo.get(),
        info = state.pharmacies.find((p) => String(p.id) === pharmacy);
      const settings = state.settings[pharmacy] || {};
      form.innerHTML =
        kind === "hours"
          ? '<h2>발표용 영업시간</h2><p>합성 약국의 자동 접수 중지에 적용됩니다.</p><label>영업 시작<input name="open" type="time" required></label><label>영업 종료<input name="close" type="time" required></label><button type="submit">저장</button><button type="button">닫기</button>'
          : '<h2>발표용 근무 약사</h2><p>이름 변경은 합성 화면에만 적용됩니다. 실제 서버의 권한은 바뀌지 않습니다.</p><label>관리자 예시 이름<input name="owner" maxlength="20" required></label><label>근무자 예시 이름<input name="staff" maxlength="20" required></label><button type="submit">저장</button><button type="button">닫기</button>';
      if (kind === "hours") {
        const parts = (info?.hours || "09:00 ~ 21:00").split(" ~ ");
        form.elements.open.value = parts[0];
        form.elements.close.value = parts[1];
      } else {
        form.elements.owner.value = settings.ownerName || "김약사";
        form.elements.staff.value = settings.staffName || "이약사";
      }
      form.querySelector("button[type=button]").onclick = () =>
        overlay.remove();
      form.onsubmit = async (e) => {
        e.preventDefault();
        try {
          await repo.change((state) => {
            if (kind === "hours")
              state.pharmacies.find((p) => String(p.id) === pharmacy).hours =
                form.elements.open.value + " ~ " + form.elements.close.value;
            else {
              state.settings[pharmacy].ownerName = D.safe(
                form.elements.owner.value,
              );
              state.settings[pharmacy].staffName = D.safe(
                form.elements.staff.value,
              );
            }
          });
          overlay.remove();
          ui.render();
        } catch (caught) {
          error(caught);
        }
      };
      overlay.append(form);
      document.body.append(overlay);
    }
    function liveLogin() {
      if (document.querySelector("[data-server-login]")) return;
      const overlay = document.createElement("div");
      overlay.className = serverOnly
        ? "presentationOverlay presentationServerEntry"
        : "presentationOverlay";
      overlay.dataset.serverLogin = "true";
      if (serverOnly) document.getElementById("dev").hidden = true;
      const form = document.createElement("form");
      form.className = "presentationDialog";
      form.setAttribute("aria-label", "약국 담당자 로그인");
      form.innerHTML =
        '<div class="presentationLoginBrand"><span class="presentationLoginSymbol" aria-hidden="true">' +
        root.YakriPresentationSymbol +
        '</span><strong>약리</strong><span>약국 단말기</span></div><h2>약국 업무 시작하기</h2><p>담당자 계정으로 로그인하고<br>연결된 약국의 문의와 재고를 확인하세요.</p><label>이메일<input name="email" type="email" autocomplete="username" placeholder="이메일 주소" required></label><label>비밀번호<input name="password" type="password" autocomplete="current-password" placeholder="비밀번호" required></label><p role="status" aria-live="polite"></p><button class="btn pri" type="submit">로그인</button>' +
        (serverOnly
          ? '<small class="presentationLoginHelp">약국 업무 권한이 있는 계정으로 이용할 수 있어요.</small>'
          : '<button class="btn" type="button" data-login-close>닫기</button>');
      const close = form.querySelector("[data-login-close]");
      if (close) close.onclick = () => overlay.remove();
      form.onsubmit = async (e) => {
        e.preventDefault();
        const button = form.querySelector("button[type=submit]");
        button.disabled = true;
        const candidate = new root.YakriLiveRepository(root.YakriConfig);
        const password = form.elements.password.value;
        form.elements.password.value = "";
        try {
          await candidate.signIn(form.elements.email.value.trim(), password);
          const scopes = await candidate.staffPharmacies();
          if (!scopes.length)
            throw new Error("승인된 QA 약국 업무 권한이 필요해요.");
          live = candidate;
          reconnectRequired = false;
          liveScopes = scopes;
          pharmacy = scopes[0].pharmacy_id;
          workbook = null;
          undoId = null;
          S.up.step = 0;
          S.up.rows = [];
          S.up.res = [];
          S.adj = {};
          S.sheet = null;
          Object.keys(safetyDraft).forEach((key) => delete safetyDraft[key]);
          S.drafts = {};
          S.memo = {};
          batch = null;
          overlay.remove();
          if (serverOnly) document.getElementById("dev").hidden = false;
          await refreshLive();
        } catch (caught) {
          await candidate.signOut().catch(() => {});
          form.querySelector("[role=status]").textContent = caught.message;
          button.disabled = false;
        }
      };
      overlay.append(form);
      document.body.append(overlay);
      form.elements.email.focus();
    }
    async function action(name, element) {
      const q = INQ.find((item) => item.id === (element.dataset.q || S.sel));
      if (name === "retract" && q) delete responseKeys[q.id];
      if (live && ["send", "extend", "retract", "skip"].includes(name)) {
        if (busy) return;
        busy = true;
        try {
          if (name === "send") {
            const source = liveRows.find((row) => row.id === q.id);
            if (source.status === "queued") await live.receive(q.id);
            await live.respond(
              q.id,
              q.items.map((_, i) =>
                S.drafts[q.id]?.[i] === "consultation"
                  ? "consultation_possible"
                  : S.drafts[q.id]?.[i],
              ),
              S.valid[q.id] || 30,
              S.memo[q.id] || [],
              responseKey(q),
            );
          } else
            await live.responseAction(
              q.id,
              { extend: "extend", retract: "withdraw", skip: "dismiss" }[name],
            );
          await refreshLive();
          ui.toast(
            "서버에 반영했어요",
            "환자 화면에서 최신 응답을 확인해 주세요.",
          );
        } catch (caught) {
          error(caught);
        } finally {
          busy = false;
        }
        return;
      }
      if (live && ["apply", "undo", "saveadj", "syncnow"].includes(name)) {
        if (busy) return;
        busy = true;
        try {
          if (name === "apply") {
            if (!batch || !S.up.confirm)
              throw new Error("확인란을 체크해 주세요.");
            if (batch.expires <= Date.now())
              throw new Error("미리보기가 만료됐어요. 다시 검토해 주세요.");
            const rows = S.up.res
              .filter(
                (r) =>
                  ["change", "same"].includes(r.kind) ||
                  (r.ok && r.sug && !r.duplicate && !r.unitMismatch),
              )
              .map((r) => ({
                product_code: r.code,
                display_name: r.sug?.name || r.name,
                quantity: String(r.qty),
                unit: r.unit,
                as_of: r.asof,
              }));
            const preview = await live.rpc("inventory_prepare", {
              selected_pharmacy_id: pharmacy,
              items: rows,
              source_kind: "csv",
            });
            if (preview.errors?.length || !preview.batch_id)
              throw new Error(
                preview.errors?.[0]?.message ||
                  "공식 품목·단위·기준시각을 다시 확인해 주세요.",
              );
            // Recheck the version captured in the on-device preview before committing.
            if (
              preview.rows.some(
                (row) =>
                  (batch.versions[row.product_code] || 0) !== row.base_version,
              )
            )
              throw new Error(
                "다른 작업에서 재고가 바뀌었어요. 파일을 다시 검토해 주세요.",
              );
            await live.rpc("inventory_commit", {
              target_batch: preview.batch_id,
            });
            undoId = preview.batch_id;
            S.up.appliedAt = Date.now();
            S.up.step = 3;
            S.up.progress = 100;
            workbook = null;
            S.up.rows = [];
            batch = null;
          } else if (name === "undo") {
            const result = await live.rpc("inventory_revert", {
              target_batch: undoId,
            });
            ui.toast(
              "되돌리기를 마쳤어요",
              `${result.reverted_count}개 복구 · ${result.skipped_codes.length}개 이후 변경 유지`,
            );
            undoId = null;
            S.up.step = 0;
            S.up.progress = 0;
          } else if (name === "saveadj") {
            const row = INV.find((r) => r.code === S.invSel),
              reason = document.querySelector("#reason")?.value;
            await live.rpc("inventory_adjust", {
              selected_pharmacy_id: pharmacy,
              selected_code: row.code,
              expected_version: row.version,
              new_quantity: S.adj[row.code] ?? row.qty,
              new_safety_stock: row.safe,
              reason_text: reason || "실사 수량 차이",
            });
            S.sheet = null;
          } else {
            await refreshLive();
            ui.toast(
              "서버 재고를 새로 읽었어요",
              "외부 POS 수집은 별도 연결된 수집기에서 수행합니다.",
            );
          }
          await refreshLive();
        } catch (caught) {
          error(caught);
        } finally {
          busy = false;
        }
        return;
      }
      switch (name) {
        case "send":
          return mutate(
            (state) =>
              D.respond(
                state,
                q.id,
                q.items.map((_, i) => S.drafts[q.id]?.[i]),
                S.valid[q.id] || 30,
                S.memo[q.id] || [],
                responseKey(q),
              ),
            "응답을 보냈어요",
          );
        case "extend":
          return mutate(
            (state) => D.extend(state, q.id),
            "유효시간을 15분 늘렸어요",
          );
        case "retract":
          delete S.drafts[q.id];
          S.filter = "todo";
          return mutate(
            (state) => D.withdraw(state, q.id),
            "응답을 철회했어요",
          );
        case "skip":
          return simpleDialog(
            "응답하지 않고 닫을까요?",
            "이용자에게 응답 없음으로 표시됩니다.",
            [
              [
                "응답 안 함",
                () =>
                  mutate(
                    (state) => D.dismiss(state, q.id),
                    "문의 처리를 마쳤어요",
                  ),
              ],
            ],
          );
        case "saveadj": {
          const r = INV.find((item) => item.code === S.invSel),
            reason = document.querySelector("#reason")?.value;
          const quantity = S.adj[r.code] ?? r.qty;
          S.sheet = null;
          return mutate(
            (state) =>
              D.adjust(
                state,
                r.code,
                quantity,
                reason || "실사 수량 차이",
                r.safe,
              ),
            "보정 사유와 수량을 저장했어요",
          );
        }
        case "analyze":
          return makePreview();
        case "apply": {
          if (!batch) return;
          batch.rows = S.up.res;
          const result = await mutate((state) =>
            D.commit(state, batch, S.up.confirm),
          );
          if (result) {
            undoId = result.id;
            S.up.appliedAt = Date.now();
            S.up.progress = 100;
            S.up.rows = [];
            S.up.head = [];
            workbook = null;
            ui.toast(
              `${result.count}개 품목을 반영했어요`,
              "원본 파일과 제외 개인정보를 보관하지 않아요.",
            );
          }
          return;
        }
        case "undo": {
          const skipped = await mutate((state) => D.revert(state, undoId));
          if (skipped) {
            S.up.step = 0;
            S.up.progress = 0;
            undoId = null;
            ui.toast(
              "반영을 되돌렸어요",
              skipped.length
                ? `${skipped.length}개는 이후 변경되어 유지했어요.`
                : "올리기 전 재고로 돌아갔어요.",
            );
          }
          return;
        }
        case "syncnow":
          S.sync.state = "syncing";
          ui.render();
          return mutate((state) => {
            for (const item of state.stock.filter((r) => r.src === "pos")) {
              item.at = Date.now();
              item.version++;
            }
            S.sync.state = "ok";
            S.sync.last = Date.now();
          }, "합성 POS 자료를 동기화했어요");
      }
    }
    document.addEventListener(
      "click",
      (e) => {
        if (serverOnly && (!live || reconnectRequired)) {
          if (e.target.closest("[data-server-login]")) return;
          e.preventDefault();
          e.stopImmediatePropagation();
          liveLogin();
          return;
        }
        if (
          repo.isNative &&
          e.target.closest("#drop") &&
          !e.target.closest("button")
        ) {
          e.preventDefault();
          e.stopImmediatePropagation();
          repo
            .nativeRequest("presentation.pick")
            .then((file) => {
              if (!file.base64) return;
              const bytes = Uint8Array.from(atob(file.base64), (c) =>
                c.charCodeAt(0),
              );
              return readFile({
                name: file.name,
                size: bytes.length,
                arrayBuffer: async () => bytes.buffer,
              });
            })
            .catch(error);
          return;
        }
        const target = e.target.closest("button");
        if (!target) return;
        const d = target.dataset;
        if (live && d.act === "posconf") {
          e.preventDefault();
          e.stopImmediatePropagation();
          simpleDialog(
            "서버 재고 연결",
            "검토·확정한 파일 재고를 서버에 저장합니다. 외부 POS API나 약국 PC 커넥터는 연결되지 않았습니다.",
            [["닫기", () => {}]],
          );
          return;
        }
        if (d.presentationSettings) {
          e.preventDefault();
          e.stopImmediatePropagation();
          settingsDialog(d.presentationSettings);
          return;
        }
        if (d.mode)
          setTimeout(() => {
            if (!live)
              repo.change((state) => {
                state.settings[pharmacy] = {
                  ...state.settings[pharmacy],
                  syncMode: S.sync.mode,
                };
              });
          }, 0);
        const intercepted = [
          "send",
          "extend",
          "retract",
          "skip",
          "saveadj",
          "analyze",
          "apply",
          "undo",
          "syncnow",
        ];
        if (d.act === "pickfile" && repo.isNative) {
          e.preventDefault();
          e.stopImmediatePropagation();
          repo
            .nativeRequest("presentation.pick")
            .then((file) => {
              if (!file.base64) return;
              const bytes = Uint8Array.from(atob(file.base64), (c) =>
                c.charCodeAt(0),
              );
              return readFile({
                name: file.name,
                size: bytes.length,
                arrayBuffer: async () => bytes.buffer,
              });
            })
            .catch(error);
          return;
        }
        if (intercepted.includes(d.act)) {
          e.preventDefault();
          e.stopImmediatePropagation();
          action(d.act, target).catch(error);
          return;
        }
        if (d.pause != null) {
          e.stopImmediatePropagation();
          S.modal = null;
          if (live) {
            live
              .rpc("terminal_intake", {
                selected_pharmacy_id: pharmacy,
                pause_minutes: Number(d.pause),
                resume_intake: false,
              })
              .then(() => {
                S.recv = false;
                ui.render();
              })
              .catch(error);
          } else
            mutate(
              (state) => D.pause(state, pharmacy, Number(d.pause)),
              "문의 받기를 잠시 멈췄어요",
            );
          return;
        }
        if (d.skip) {
          e.stopImmediatePropagation();
          const skipped = Number(d.skip);
          const remaining = S.up.res.filter(
            (r) => r.n !== skipped && !r.excluded,
          );
          const checked = D.inspectRows(
            { ...repo.get(), stock: INV },
            remaining,
          );
          S.up.res = [
            ...checked,
            ...S.up.res
              .filter((r) => r.excluded || r.n === skipped)
              .map((r) => ({
                ...r,
                excluded: true,
                kind: "new",
                why: "건너뛰었어요",
                ok: false,
              })),
          ].sort((a, b) => a.n - b.n);
          if (batch) batch.rows = S.up.res;
          ui.render();
          return;
        }
        if (d.act === "recv" && !S.recv) {
          e.stopImmediatePropagation();
          if (live)
            live
              .rpc("terminal_intake", {
                selected_pharmacy_id: pharmacy,
                pause_minutes: 0,
                resume_intake: true,
              })
              .then(() => {
                S.recv = true;
                ui.render();
              })
              .catch(error);
          else
            mutate((state) => D.resume(state, pharmacy), "다시 문의를 받아요");
          return;
        }
        if (d.safe) {
          e.stopImmediatePropagation();
          const item = INV.find((r) => r.code === S.invSel);
          safetyDraft[item.code] = Math.max(0, item.safe + Number(d.safe));
          item.safe = safetyDraft[item.code];
          ui.render();
          return;
        }
        if (d.set)
          setTimeout(() => {
            if (!live)
              repo.change((state) => {
                state.settings[pharmacy] = {
                  ...state.settings[pharmacy],
                  ...S.set,
                };
              });
            if (d.set === "keepAwake" && S.set.keepAwake && navigator.wakeLock)
              navigator.wakeLock
                .request("screen")
                .then((lock) => {
                  keepAwake = lock;
                })
                .catch(() => {});
            if (d.set === "keepAwake" && !S.set.keepAwake) keepAwake?.release();
          }, 0);
        if (target.textContent.trim() === "로그아웃") {
          e.stopImmediatePropagation();
          if (serverOnly) {
            const previous = live;
            live = null;
            liveScopes = [];
            pharmacy = "";
            reconnectRequired = false;
            clearServerView();
            ui.render();
            liveLogin();
            previous?.signOut().catch(() => {});
            return;
          }
          live?.signOut().finally(() => {
            live = null;
            pharmacy = "1";
            stateIntoUi(repo.get());
            ui.render();
          });
          if (!live)
            simpleDialog("근무자 로그아웃", "합성 담당자 세션을 종료합니다.", [
              [
                "다음 근무자 로그인",
                () =>
                  ui.toast(
                    "시연 근무자로 로그인했어요",
                    "실제 서버 권한과 별도입니다.",
                  ),
              ],
            ]);
        }
      },
      true,
    );
    function decorate() {
      const name = live
        ? liveScopes.find((p) => p.pharmacy_id === pharmacy)?.display_name
        : repo.get().pharmacies.find((p) => String(p.id) === pharmacy)?.name;
      const brand = document.querySelector(".brand span");
      if (name && brand) brand.textContent = name;
      const preview = document.querySelector(".preview .sub");
      if (name && preview) {
        const divider = preview.textContent.indexOf(" · ");
        if (divider >= 0)
          preview.textContent = name + preview.textContent.slice(divider);
      }
      if (live) {
        const identity = document.querySelector(".who");
        if (identity) {
          identity.querySelector(".av").textContent = "약";
          identity.querySelector("b").textContent = "약국 담당자";
          identity.querySelector(":scope > div > span").textContent =
            "연결된 약국 업무 중";
        }
        const connection = document.querySelector('[data-act="posconf"].kpi');
        if (connection) {
          connection.replaceChildren();
          for (const text of [
            "서버 재고 · 파일 반영",
            "서버 조회 연결",
            "외부 POS 수집기 연결은 별도입니다.",
          ]) {
            const line = document.createElement("span");
            line.textContent = text;
            connection.append(line);
          }
        }
        const subtitle = document.querySelector(".top .meta");
        if (subtitle && S.view === "inv")
          subtitle.textContent = `${INV.length}품목 · 서버 조회 기준`;
        if (subtitle && S.view === "inbox")
          subtitle.textContent = `${INQ.filter((q) => q.status === "new").length}건 응답 필요 · 서버 수신`;
        const sync = document.querySelector('[data-act="syncnow"]');
        if (sync) sync.textContent = "서버 재고 새로고침";
        for (const span of document.querySelectorAll(".stock span"))
          if (span.textContent.startsWith("다음 POS 동기화"))
            span.textContent =
              "사유와 수량을 서버에 저장합니다. 다음 파일 반영 시 기준시각과 변경 내역을 다시 확인해 주세요.";
        const timeline = document.querySelector(".sheet .tl");
        if (timeline) {
          const row = INV.find((item) => item.code === S.invSel);
          timeline.textContent = row
            ? `서버 재고 기준 ${new Date(row.at).toLocaleString("ko-KR")} · ${row.qty}${row.unit} · 버전 ${row.version}`
            : "서버 재고 이력이 없습니다.";
        }
      }
      if (S.view === "set")
        for (const row of document.querySelectorAll(".srow")) {
          const label = row.querySelector("b")?.textContent,
            description = row.querySelector(".t>span"),
            button = row.querySelector("button");
          const settings = repo.get().settings[pharmacy] || {};
          if (label === "영업시간") {
            if (button) button.dataset.presentationSettings = "hours";
            if (live && description)
              description.textContent =
                "서버의 약국 준비·관리 화면에서 확인해 주세요.";
            else if (description)
              description.textContent =
                repo.get().pharmacies.find((p) => String(p.id) === pharmacy)
                  ?.hours || "영업시간 미설정";
          }
          if (label === "근무 약사") {
            if (button) button.dataset.presentationSettings = "staff";
            if (live && description)
              description.textContent =
                "현재 계정에 승인된 약국 업무 권한으로 연결됐어요.";
            else if (description)
              description.textContent =
                (settings.ownerName || "김약사") +
                "(관리자) · " +
                (settings.staffName || "이약사");
          }
          if (live && label === "약국 단말기 1") {
            row.querySelector("b").textContent = "현재 단말기";
            if (description)
              description.textContent =
                "담당자 로그인으로 연결된 약국만 조회해요.";
          }
        }

      const pos = [...document.querySelectorAll(".top button")].find((button) =>
        button.textContent.includes("POS"),
      );
      if (pos)
        pos.textContent =
          (live ? "서버 재고 · " : "합성 POS · ") +
          new Date(S.sync.last).toLocaleTimeString("ko-KR", {
            hour: "2-digit",
            minute: "2-digit",
          });

      const top = document.querySelector(".top");
      if (top && !top.querySelector("[data-presentation-scope]")) {
        const select = document.createElement("select");
        select.dataset.presentationScope = "true";
        select.setAttribute("aria-label", "업무 약국 선택");
        const pharmacies = live
          ? liveScopes.map((p) => ({ id: p.pharmacy_id, name: p.display_name }))
          : serverOnly
            ? []
            : repo.get().pharmacies;
        for (const item of pharmacies) {
          const option = document.createElement("option");
          option.value = item.id;
          option.textContent = item.name;
          option.selected = String(item.id) === pharmacy;
          select.append(option);
        }
        select.onchange = () => {
          pharmacy = select.value;
          lastSettings = "";
          undoId = null;
          workbook = null;
          S.adj = {};
          S.sheet = null;
          S.up.rows = [];
          S.up.res = [];
          Object.keys(safetyDraft).forEach((key) => delete safetyDraft[key]);
          batch = null;
          S.drafts = {};
          S.memo = {};
          S.up.step = 0;
          live ? refreshLive() : (stateIntoUi(repo.get()), ui.render());
        };
        top.append(select);
        const connect = document.createElement("button");
        connect.className = "btn";
        connect.textContent = reconnectRequired
          ? "서버 다시 연결"
          : live
            ? "서버 연결 중"
            : "서버 연결";
        connect.onclick = () =>
          live && !reconnectRequired ? refreshLive() : liveLogin();
        top.append(connect);
      }
      if (S.view === "up" && S.up.step === 1) {
        const area = document.querySelector(".main");
        if (
          workbook?.SheetNames.length > 1 &&
          area &&
          !area.querySelector("[data-sheet-select]")
        ) {
          const label = document.createElement("label");
          label.textContent = "시트 선택 ";
          const select = document.createElement("select");
          select.dataset.sheetSelect = "true";
          for (const name of workbook.SheetNames) {
            const option = document.createElement("option");
            option.value = name;
            option.textContent = name;
            option.selected = name === S.up.file?.sheet;
            select.append(option);
          }
          select.onchange = () => chooseSheet(select.value);
          label.append(select);
          area.prepend(label);
        }
        document.querySelectorAll("select[data-map]").forEach((select) => {
          const index = Number(select.dataset.map),
            mapping = S.up.map[index];
          if (mapping.locked) select.disabled = true;
          else
            select.onchange = () => {
              S.up.map[index] = { f: select.value, c: 0, confirmed: true };
              ui.render();
            };
          if (mapping.c > 0 && mapping.c < 90 && !mapping.confirmed) {
            const confirm = document.createElement("button");
            confirm.className = "btn";
            confirm.textContent = "이 열 용도가 맞아요";
            confirm.onclick = () => {
              mapping.confirmed = true;
              ui.render();
            };
            select.parentElement.append(confirm);
          }
        });
      }
      document.querySelectorAll("[data-fix]").forEach((button) => {
        const row = S.up.res?.find((r) => r.n === Number(button.dataset.fix));
        if (row?.duplicate || row?.unitMismatch) {
          button.disabled = true;
          button.textContent = "파일에서 수정 후 다시 선택";
        }
      });
      for (const stock of document.querySelectorAll(".stock")) {
        if (/\b(2[4-9]|[3-9]\d)시간/.test(stock.textContent))
          stock.classList.add("presentationStale");
      }
    }
    function refreshSynthetic(state) {
      stateIntoUi(state);
      const current = new Set(INQ.map((q) => q.id));
      if (
        previousInquiries &&
        INQ.some((q) => q.status === "new" && !previousInquiries.has(q.id))
      ) {
        signal();
        ui.toast("새 문의가 왔어요", "품목별로 직접 확인 후 응답해 주세요.");
      }
      previousInquiries = current;
      for (const q of INQ)
        if (
          S.set.overdue &&
          q.status === "new" &&
          Date.now() - q.at > 15 * 60000 &&
          !notified.has(q.id)
        ) {
          notified.add(q.id);
          signal();
          ui.toast("응답 권장 시간이 지났어요", "문의 내용을 확인해 주세요.");
        }
      const low = INV.filter((row) => row.qty < row.safe).length;
      if (previousLow !== null && low > previousLow && S.set.lowStock)
        ui.toast(
          "안전재고 미만 품목이 늘었어요",
          `${low}개 품목을 재고 화면에서 확인해 주세요.`,
        );
      previousLow = low;
      const next = JSON.stringify([
        INV,
        INQ,
        S.recv,
        S.pauseUntil,
        state.pharmacies,
      ]);
      if (next !== signature) {
        signature = next;
        ui.render();
      }
    }
    repo.subscribe((state) => {
      if (!live && !serverOnly) refreshSynthetic(state);
    });
    if (serverOnly) {
      clearServerView();
      document.getElementById("dev").hidden = true;
      pharmacy = "";
      S.view = "inbox";
    }
    repo.ready().then(async () => {
      if (serverOnly) {
        ui.render();
        liveLogin();
        return;
      }
      await repo.seed({
        stock: INV,
        pharmacies: root.YakriPresentationPharmacies,
      });
      await repo.change((state) => {
        if (!state.settings[pharmacy])
          state.settings[pharmacy] = { ...state.settings[pharmacy], ...S.set };
      });
      stateIntoUi(repo.get());
      ui.render();
    });
    setInterval(() => {
      if (!document.hidden)
        live ? refreshLive() : !serverOnly && refreshSynthetic(repo.get());
    }, 5000);
    setInterval(() => {
      if (
        !serverOnly &&
        !live &&
        S.sync.mode === "connector" &&
        !document.hidden
      )
        action("syncnow", { dataset: {} }).catch(error);
    }, 10 * 60000);
    root.addEventListener("pagehide", () => {
      workbook = null;
      batch = null;
      S.up.rows = null;
      keepAwake?.release();
      live?.signOut();
    });
    root.addEventListener("message", (e) => {
      if (
        e.origin === root.location.origin &&
        e.source === root.parent &&
        e.data?.yakriPresentationTheme === true &&
        typeof e.data.dark === "boolean"
      )
        document.documentElement.dataset.theme = e.data.dark ? "dark" : "light";
      if (
        !serverOnly &&
        e.origin === root.location.origin &&
        e.data?.yakriPresentation &&
        e.data.action === "reset"
      )
        repo.reset().then(() => root.location.reload());
    });
    return {
      readFile,
      makePreview,
      decorate,
      beforeRender() {
        if (!live && repo.get().stock.length) stateIntoUi(repo.get());
        if (live) S.sync.mode = "file";
      },
    };
  };
})(window);
