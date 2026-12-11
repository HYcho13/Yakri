(function (root) {
  "use strict";
  root.YakriPatient = function (ui) {
    const { S, PH, MEDS, PROD } = ui,
      repo = root.YakriRepository,
      D = root.YakriWorkflow;
    let loaded = false,
      hydrated = false,
      saving = false,
      lastPreferences = "",
      rendering = false;
    const status = {
      available: "ok",
      unavailable: "no",
      consultation: "cand",
      consultation_possible: "cand",
      checking: "chk",
    };
    const fields = [
      "lang",
      "theme",
      "ts",
      "reduce",
      "quiet",
      "ns",
      "pushOS",
      "cart",
      "cartPh",
      "orders",
      "ordSeq",
      "deliveryAddress",
      "deliveryRecipient",
      "main",
      "saved",
      "past",
      "checks",
      "noti",
      "notiNew",
      "favAlert",
      "guest",
    ];
    function preferences() {
      return Object.fromEntries([
        ...fields.map((key) => [key, S[key]]),
        ["fav", [...S.fav]],
        ["groupId", S.inq?.groupId || null],
      ]);
    }
    function apply(state) {
      if (loaded && !hydrated && state.patient?.prefs) {
        for (const key of fields)
          if (state.patient.prefs[key] !== undefined)
            S[key] = state.patient.prefs[key];
        S.fav = new Set(state.patient.prefs.fav || [1]);
        if (state.patient.prefs.groupId)
          S.inq = { groupId: state.patient.prefs.groupId };
        if (S.orders?.length) S.lastOrd = S.orders[0];
      }
      if (loaded) hydrated = true;
      for (const pharmacy of PH)
        pharmacy.paused = !D.intakeOpen(state, pharmacy.id, Date.now());
      if (!S.inq?.groupId) return;
      const records = state.inquiries.filter(
        (q) => q.groupId === S.inq.groupId,
      );
      if (!records.length) {
        S.inq = null;
        return;
      }
      const oldResponses = new Set((S.inq.resp || []).map((r) => r.recordId));
      const responses = records
        .filter((q) => q.status === "sent")
        .map((q) => {
          const items = q.items.map((item, i) => ({
            m: item.name,
            s: status[q.ans[i]] || "chk",
          }));
          const best = items.some((item) => item.s === "ok")
            ? "ok"
            : items.some((item) => item.s === "cand")
              ? "cand"
              : items.some((item) => item.s === "chk")
                ? "chk"
                : "no";
          return {
            p: PH.find((p) => String(p.id) === q.pharmacyId),
            s: best,
            items,
            at: q.sentAt,
            min: q.valid,
            expires: q.responseExpires,
            expired: q.responseExpires <= Date.now(),
            recordId: q.id,
            memos: q.memos,
          };
        })
        .filter((r) => r.p);
      Object.assign(S.inq, {
        med: records[0].items.map((i) => i.name).join(", "),
        meds: records[0].items.map((i) => i.name),
        ph: records
          .map((q) => PH.find((p) => String(p.id) === q.pharmacyId))
          .filter(Boolean),
        resp: responses,
        t: records[0].at,
      });
      for (const response of responses)
        if (!oldResponses.has(response.recordId) && S.view !== "login") {
          ui.notify(
            "resp",
            "응답이 도착했어요",
            `${response.p.name} · 약국 직접 수동 응답`,
          );
        }
    }
    function save() {
      if (!hydrated || saving) return;
      const next = preferences(),
        serialized = JSON.stringify(next);
      if (serialized === lastPreferences) return;
      lastPreferences = serialized;
      saving = true;
      repo
        .change((state) => {
          state.patient.prefs = next;
        })
        .finally(() => {
          saving = false;
        });
    }
    function consentFlow() {
      const overlay = document.createElement("div");
      overlay.className = "presentationOverlay";
      const form = document.createElement("form");
      form.className = "presentationDialog";
      form.innerHTML =
        '<h2>발표용 가입·동의</h2><p>실제 회원가입이나 서명 제출은 발생하지 않습니다. 예시 이름으로 체험해 주세요.</p><label><input type="checkbox" name="terms" required> 서비스 이용약관 (필수)</label><label><input type="checkbox" name="privacy" required> 개인정보 처리 안내 (필수)</label><label><input type="checkbox" name="health" required> 약품 문의 정보 이용 안내 (필수)</label><label><input type="checkbox" name="marketing"> 혜택·이벤트 알림 (선택)</label><label>예시 서명 이름<input name="signature" placeholder="예: 시연 사용자" maxlength="20" required></label><button type="button">취소</button><button type="submit">예시 동의 완료</button>';
      form.querySelector("button[type=button]").onclick = () =>
        overlay.remove();
      form.onsubmit = async (e) => {
        e.preventDefault();
        const signature = D.safe(form.elements.signature.value);
        if (!signature) return;
        await repo.change((state) => {
          state.patient.consent = {
            at: Date.now(),
            signature,
            terms: true,
            privacy: true,
            health: true,
            marketing: form.elements.marketing.checked,
            version: "presentation-v1",
          };
        });
        S.guest = false;
        S.pw = "";
        S.em = "";
        overlay.remove();
        ui.go("home", "home");
        ui.toast(
          "발표용 가입을 마쳤어요",
          "실제 서버 계정과 서명은 생성하지 않았어요.",
        );
      };
      overlay.append(form);
      document.body.append(overlay);
    }
    function addressDialog() {
      const overlay = document.createElement("div");
      overlay.className = "presentationOverlay";
      const form = document.createElement("form");
      form.className = "presentationDialog";
      form.innerHTML =
        '<h2>발표용 수령지</h2><p>실제 주소·연락처를 입력하지 말고 예시로 체험해 주세요.</p><label>예시 주소<input name="address" maxlength="100" required></label><label>예시 수령인<input name="recipient" maxlength="20" required></label><button type="button">취소</button><button type="submit">저장</button>';
      form.elements.address.value =
        S.deliveryAddress || "대전 중구 중앙로 101, 302호";
      form.elements.recipient.value = S.deliveryRecipient || "김약리";
      form.querySelector("button[type=button]").onclick = () =>
        overlay.remove();
      form.onsubmit = (e) => {
        e.preventDefault();
        S.deliveryAddress = D.safe(form.elements.address.value);
        S.deliveryRecipient = D.safe(form.elements.recipient.value);
        overlay.remove();
        ui.render();
      };
      overlay.append(form);
      document.body.append(overlay);
    }
    function modal(title, body, onConfirm) {
      const overlay = document.createElement("div");
      overlay.className = "presentationOverlay";
      const box = document.createElement("section");
      box.className = "presentationDialog";
      box.setAttribute("role", "dialog");
      box.setAttribute("aria-modal", "true");
      const heading = document.createElement("h2");
      heading.textContent = title;
      box.append(heading);
      const message = document.createElement("p");
      message.textContent = body;
      box.append(message);
      const close = document.createElement("button");
      close.textContent = "닫기";
      close.className = "btn";
      close.onclick = () => overlay.remove();
      box.append(close);
      if (onConfirm) {
        const confirm = document.createElement("button");
        confirm.textContent = "확인했어요";
        confirm.className = "btn pri";
        confirm.onclick = () => {
          onConfirm();
          overlay.remove();
        };
        box.append(confirm);
      }
      overlay.append(box);
      document.body.append(overlay);
      close.focus();
      overlay.addEventListener("keydown", (e) => {
        if (e.key === "Escape") overlay.remove();
      });
    }
    async function sendInquiry() {
      try {
        const pharmacies = PH.filter(
          (p) => S.picked.has(p.id) && p.d <= S.radius && p.yak && !p.paused,
        );
        const names = S.medList?.length ? S.medList : [S.medLabel];
        const stock = repo.get().stock;
        const items = names.map((name) => {
          const exact = stock.find((row) => row.name === name);
          // This catalog is explicitly synthetic; never send invented identifiers to live APIs.
          return {
            code:
              exact?.code ||
              "synthetic-" + MEDS.findIndex((m) => name.startsWith(m.name)),
            name,
            ing: MEDS.find((m) => name.startsWith(m.name))?.ing || "",
          };
        });
        const groupId = root.YakriRepository.newRequestId();
        await repo.change((state) =>
          D.send(state, {
            pharmacies,
            items,
            groupId,
            via: S.fromScan ? "처방전 사진" : "약 이름 검색",
          }),
        );
        S.inq = { groupId, visit: false, visitP: null, when: "30", resp: [] };
        S._s2 = 0;
        apply(repo.get());
        ui.go("live", "rec");
      } catch (error) {
        ui.toast("문의 내용을 확인해 주세요", error.message);
      }
    }
    document.addEventListener(
      "click",
      (e) => {
        const target = e.target.closest("button");
        if (!target) return;
        const d = target.dataset,
          label = target.textContent.trim();
        if (d.removeMedicine !== undefined) {
          e.preventDefault();
          e.stopImmediatePropagation();
          S.saved.splice(Number(d.removeMedicine), 1);
          ui.render();
          return;
        }
        if (d.act === "address") {
          e.preventDefault();
          e.stopImmediatePropagation();
          addressDialog();
          return;
        }
        if (d.act === "auth" && S.amode === "signup") {
          e.preventDefault();
          e.stopImmediatePropagation();
          consentFlow();
          return;
        }
        if (d.act === "findpw") {
          e.preventDefault();
          e.stopImmediatePropagation();
          modal(
            "비밀번호 재설정 시연",
            "이 화면에서는 이메일을 발송하지 않습니다. 실제 비밀번호 변경은 기존 서버 앱의 재설정 흐름을 사용해 주세요.",
          );
          return;
        }
        if (d.act === "cancel" && S.inq)
          repo.change((state) => D.cancelGroup(state, S.inq.groupId));
        if (d.act === "visitok" && S.inq)
          repo.change((state) => D.cancelGroup(state, S.inq.groupId));
        if (d.act === "pushallow" || d.act === "ossettings") {
          setTimeout(
            () =>
              ui.toast(
                "발표용 알림 미리보기를 켰어요",
                "실제 기기 푸시 등록과 별도로 동작합니다.",
              ),
            0,
          );
        }
        if (d.act === "staffsend") {
          e.stopImmediatePropagation();
          e.preventDefault();
          modal(
            "연결된 약국 단말기",
            "발표 페이지의 약국 단말기 탭에서 같은 문의에 품목별로 직접 응답할 수 있어요.",
          );
          return;
        }
        if (d.act === "route") {
          e.stopImmediatePropagation();
          modal(
            "길찾기",
            "합성 약국의 위치예요. 실제 길찾기·전화는 실서버 앱에서 확인할 수 있어요.",
          );
          return;
        }
        if (label.includes("동의 내역") && !d.go) {
          e.stopImmediatePropagation();
          modal(
            "동의 내역·서명 보관",
            repo.get().patient.consent
              ? `발표용 동의 · ${new Date(repo.get().patient.consent.at).toLocaleString()} · 예시 서명: ${repo.get().patient.consent.signature} · 광고성 알림 ${repo.get().patient.consent.marketing ? "동의" : "미동의"}. 실제 서버 기록은 아닙니다.`
              : "발표용 가입·동의 기록이 없어요. 실제 계정의 동의·서명은 기존 서버 앱에서 관리합니다.",
          );
        }
        if (label.includes("개인정보 삭제") && !d.go) {
          e.stopImmediatePropagation();
          modal(
            "발표 데이터 삭제",
            "이 브라우저의 합성 문의·단골·주문·알림을 초기화합니다. 실제 서버 계정은 삭제하지 않습니다.",
            () => {
              repo.reset().then(() => root.location.reload());
            },
          );
        }
        if (d.act === "logout") {
          S.inq = null;
          S.pw = "";
          S.em = "";
          save();
        }
      },
      true,
    );
    repo.subscribe((state) => {
      apply(state);
      if (hydrated && !rendering) ui.render();
    });
    repo.ready().then(async (state) => {
      loaded = true;
      apply(state);
      await repo.seed({ pharmacies: PH });
      ui.render();
    });
    root.addEventListener("pagehide", save);
    setInterval(() => {
      if (S.inq && !document.hidden) {
        apply(repo.get());
        ui.render();
      }
      save();
    }, 1000);
    root.addEventListener("message", (e) => {
      if (e.origin !== root.location.origin || !e.data?.yakriPresentation)
        return;
      if (e.data.action === "reset")
        repo.reset().then(() => root.location.reload());
      if (e.data.action === "expire")
        repo.change((state) => {
          for (const item of state.inquiries.filter((q) => q.status === "sent"))
            item.responseExpires = Date.now() - 1;
        });
    });
    return {
      sendInquiry,
      beforeRender() {
        rendering = true;
        apply(repo.get());
      },
      afterRender() {
        rendering = false;
        if (
          (S.view === "my" && S.my === "meds") ||
          (S.view === "rec" && S.rtab === "meds")
        ) {
          [...document.querySelectorAll(".li button[data-quick]")].forEach(
            (again, index) => {
              const remove = document.createElement("button");
              remove.className = "mini";
              remove.textContent = "삭제";
              remove.dataset.removeMedicine = index;
              remove.setAttribute("aria-label", S.saved[index] + " 저장 삭제");
              again.parentElement.append(remove);
            },
          );
        }
        if (S.view === "pay") {
          const row = [...document.querySelectorAll(".row")].find((node) =>
            node.querySelector(".mini.gray"),
          );
          if (row) {
            const address = row.querySelector("b"),
              recipient = row.querySelector(".t>span");
            if (S.deliveryAddress && address)
              address.textContent = S.deliveryAddress;
            if (S.deliveryRecipient && recipient)
              recipient.textContent = S.deliveryRecipient + " · 발표용 연락처";
            const label = row.querySelector(".mini.gray");
            if (label) {
              const button = document.createElement("button");
              button.dataset.act = "address";
              button.textContent = "변경";
              button.className = "mini gray";
              button.setAttribute("aria-label", "발표용 배송지 변경");
              label.replaceWith(button);
            }
          }
        }
        save();
        for (const link of document.querySelectorAll('button[data-go=""]')) {
          if (!link.dataset.presentationReady) {
            link.dataset.presentationReady = "true";
          }
        }
      },
    };
  };
})(window);
