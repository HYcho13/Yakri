// @vitest-environment jsdom
import { cleanup, fireEvent, render, screen } from "@testing-library/react";
import { afterEach, expect, it, vi } from "vitest";
import { useState } from "react";
import { PasswordField } from "./PasswordField";
afterEach(cleanup);
function Form() {
  const [value, setValue] = useState("");
  return (
    <label>
      비밀번호
      <PasswordField value={value} onChange={(e) => setValue(e.target.value)} />
    </label>
  );
}
it("Types and deletes immediately; reveal keeps the same field, value, focus and caret", () => {
  render(<Form />);
  const field = screen.getByLabelText("비밀번호") as HTMLInputElement;
  field.focus();
  fireEvent.change(field, { target: { value: "qa-example" } });
  field.setSelectionRange(3, 3);
  fireEvent.mouseDown(screen.getByRole("button", { name: "비밀번호 표시" }));
  fireEvent.click(screen.getByRole("button", { name: "비밀번호 표시" }));
  expect(screen.getByLabelText("비밀번호")).toBe(field);
  expect(field.type).toBe("text");
  expect(field.value).toBe("qa-example");
  expect(field.selectionStart).toBe(3);
  expect(document.activeElement).toBe(field);
  fireEvent.change(field, { target: { value: "qa" } });
  expect(field.value).toBe("qa");
  fireEvent.click(screen.getByRole("button", { name: "비밀번호 숨기기" }));
  expect(field.type).toBe("password");
  expect(screen.getAllByDisplayValue("qa")).toHaveLength(1);
});
it("Re-masks on focus leaving, window blur and disabling; toggle never submits", () => {
  const submit = vi.fn();
  const { rerender } = render(
    <form onSubmit={submit}>
      <label>
        비밀번호
        <PasswordField defaultValue="qa-example" />
      </label>
      <button>확인</button>
    </form>,
  );
  const field = screen.getByLabelText("비밀번호") as HTMLInputElement;
  fireEvent.click(screen.getByRole("button", { name: "비밀번호 표시" }));
  expect(submit).not.toHaveBeenCalled();
  fireEvent.blur(field, { relatedTarget: screen.getByText("확인") });
  expect(field.type).toBe("password");
  fireEvent.click(screen.getByRole("button", { name: "비밀번호 표시" }));
  fireEvent(window, new Event("blur"));
  expect(field.type).toBe("password");
  fireEvent.click(screen.getByRole("button", { name: "비밀번호 표시" }));
  rerender(
    <form>
      <label>
        비밀번호
        <PasswordField disabled defaultValue="qa-example" />
      </label>
    </form>,
  );
  expect(field.type).toBe("password");
});
