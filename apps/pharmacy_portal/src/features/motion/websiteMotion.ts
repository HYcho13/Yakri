export const websiteMotion = {
  helpEnter: 260,
  helpExit: 170,
  theme: 480,
  state: 320,
  input: 140,
  routeExit: 170,
  routeEnter: 420,
} as const;
export function prefersReducedMotion() {
  return (
    typeof window.matchMedia === "function" &&
    window.matchMedia("(prefers-reduced-motion: reduce)").matches
  );
}
const incoming =
  '.staffWorkspaceReady,article,li,.selectedMedicineHeader,.medicinePhotoGrid,.patientAccountGrid,.patientAccountSignedIn,.patientAccountConsent,.nearbyHome,.demoInboxItem,.emptyState,.applicationStatusSummary,[role="dialog"],[role="status"],[role="alert"]';
const updated =
  '[role="status"],[role="alert"],.notice,.error,.staffSelectionCount,.demoInboxItem > p';
/** Animate only current DOM. No outgoing copies, input values, timers delaying auth or typing. */
export function initializeWebsiteMotion(
  root = document.getElementById("root"),
) {
  if (!root) return () => {};
  const inputTimers = new Map<HTMLElement, number>();
  const animations = new Map<HTMLElement, Animation>();
  const pending = new Set<HTMLElement>();
  let frame: number | undefined;
  const reveal = (element: HTMLElement) => {
    if (
      !element.isConnected ||
      (element.classList.contains("staffWorkspaceReady") &&
        !!element.closest(".route-entering")) ||
      prefersReducedMotion() ||
      typeof element.animate !== "function"
    ) {
      return;
    }
    animations.get(element)?.cancel();
    const animation = element.animate(
      [
        { opacity: 0.65, transform: "translateY(6px)" },
        { opacity: 1, transform: "translateY(0)" },
      ],
      { duration: websiteMotion.state, easing: "cubic-bezier(.16,1,.3,1)" },
    );
    animations.set(element, animation);
    void animation.finished?.then(
      () => {
        if (animations.get(element) === animation) animations.delete(element);
      },
      () => {
        if (animations.get(element) === animation) animations.delete(element);
      },
    );
  };
  const schedule = (element: HTMLElement | null) => {
    if (!element) return;
    pending.add(element);
    frame ??= window.requestAnimationFrame(() => {
      frame = undefined;
      const items = [...pending];
      pending.clear();
      items
        .filter(
          (el) => !items.some((parent) => parent !== el && parent.contains(el)),
        )
        .forEach(reveal);
    });
  };
  const onInput = (event: Event) => {
    const target = event.target;
    if (
      !(
        target instanceof HTMLInputElement ||
        target instanceof HTMLTextAreaElement
      ) ||
      prefersReducedMotion()
    ) {
      return;
    }
    target.dataset.editing = (event as InputEvent).inputType?.startsWith(
        "delete",
      )
      ? "delete"
      : "insert";
    window.clearTimeout(inputTimers.get(target));
    inputTimers.set(
      target,
      window.setTimeout(() => {
        delete target.dataset.editing;
        inputTimers.delete(target);
      }, websiteMotion.input),
    );
  };
  root.addEventListener("input", onInput);
  const observer = new MutationObserver((records) => {
    for (const [element, animation] of animations) {
      if (!element.isConnected) {
        animation.cancel();
        animations.delete(element);
      }
    }
    for (const [element, timer] of inputTimers) {
      if (!element.isConnected) {
        window.clearTimeout(timer);
        inputTimers.delete(element);
      }
    }
    if (prefersReducedMotion()) return;
    for (const record of records) {
      const target = record.target instanceof HTMLElement
        ? record.target
        : record.target.parentElement;
      if (
        !target || target.closest('input,textarea,[contenteditable="true"]')
      ) {
        continue;
      }
      if (record.type === "characterData") {
        schedule(target.closest<HTMLElement>(updated));
        continue;
      }
      if (record.type === "attributes") {
        if (record.attributeName === "open" && target.hasAttribute("open")) {
          schedule(
            target.querySelector<HTMLElement>(".siteAccountPanel") ?? target,
          );
        } else if (
          record.attributeName === "class" && target.matches(incoming) &&
          !target.classList.contains("staffWorkspaceReady")
        ) {
          schedule(target);
        }
        continue;
      }
      if (target.matches(updated)) schedule(target);
      for (const node of record.addedNodes) {
        if (node instanceof HTMLElement) {
          if (node.matches(incoming)) schedule(node);
          node.querySelectorAll<HTMLElement>(incoming).forEach(schedule);
        }
      }
    }
  });
  observer.observe(root, {
    childList: true,
    subtree: true,
    characterData: true,
    attributes: true,
    attributeFilter: ["class", "open"],
  });
  const motionMedia = typeof window.matchMedia === "function"
    ? window.matchMedia("(prefers-reduced-motion: reduce)")
    : null;
  const stopAnimations = () => {
    if (prefersReducedMotion()) {
      animations.forEach((a) => a.cancel());
      animations.clear();
    }
  };
  motionMedia?.addEventListener?.("change", stopAnimations);
  return () => {
    observer.disconnect();
    root.removeEventListener("input", onInput);
    motionMedia?.removeEventListener?.("change", stopAnimations);
    if (frame !== undefined) window.cancelAnimationFrame(frame);
    inputTimers.forEach((timer, element) => {
      window.clearTimeout(timer);
      delete element.dataset.editing;
    });
    animations.forEach((animation) => animation.cancel());
    inputTimers.clear();
    animations.clear();
    pending.clear();
  };
}
