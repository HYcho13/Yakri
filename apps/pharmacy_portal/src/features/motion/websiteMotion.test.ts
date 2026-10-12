// @vitest-environment jsdom
import { afterEach, beforeEach, expect, it, vi } from "vitest";
import { initializeWebsiteMotion, websiteMotion } from "./websiteMotion";
let root: HTMLElement;
let stop: () => void;
let reduced = false;
beforeEach(() => {
  vi.useFakeTimers();
  reduced = false;
  vi.stubGlobal("matchMedia", () => ({
    matches: reduced,
    addEventListener: vi.fn(),
    removeEventListener: vi.fn(),
  }));
  root = document.createElement("div");
  document.body.append(root);
});
afterEach(() => {
  stop?.();
  root.remove();
  vi.useRealTimers();
  vi.unstubAllGlobals();
});
it("Input/delete feedback does not modify the value, selection or node and expires cleanly", async () => {
  stop = initializeWebsiteMotion(root);
  const field = document.createElement("input");
  root.append(field);
  field.value = "qa";
  field.focus();
  field.setSelectionRange(1, 1);
  field.dispatchEvent(
    new InputEvent("input", { bubbles: true, inputType: "insertText" }),
  );
  expect(field.dataset.editing).toBe("insert");
  field.dispatchEvent(
    new InputEvent("input", {
      bubbles: true,
      inputType: "deleteContentBackward",
    }),
  );
  expect(field.dataset.editing).toBe("delete");
  expect(field.value).toBe("qa");
  expect(field.selectionStart).toBe(1);
  await vi.advanceTimersByTimeAsync(websiteMotion.input);
  expect(field.dataset.editing).toBeUndefined();
  expect(document.activeElement).toBe(field);
});
it("Only animates incoming live content and cancels removed account content without retaining a copy", async () => {
  stop = initializeWebsiteMotion(root);
  const panel = document.createElement("article");
  panel.animate = vi
    .fn()
    .mockReturnValue({ cancel: vi.fn(), finished: new Promise(() => {}) });
  root.append(panel);
  await vi.advanceTimersByTimeAsync(20);
  expect(panel.animate).toHaveBeenCalledOnce();
  const animation = vi.mocked(panel.animate).mock.results[0].value;
  panel.remove();
  await vi.advanceTimersByTimeAsync(20);
  expect(animation.cancel).toHaveBeenCalledOnce();
  expect(root.childElementCount).toBe(0);
});
it("Reduced motion applies state changes and typing without starting effects", async () => {
  reduced = true;
  stop = initializeWebsiteMotion(root);
  const panel = document.createElement("article");
  panel.animate = vi.fn();
  root.append(panel);
  const field = document.createElement("input");
  root.append(field);
  field.dispatchEvent(
    new InputEvent("input", { bubbles: true, inputType: "insertText" }),
  );
  await vi.advanceTimersByTimeAsync(20);
  expect(panel.animate).not.toHaveBeenCalled();
  expect(field.dataset.editing).toBeUndefined();
});
