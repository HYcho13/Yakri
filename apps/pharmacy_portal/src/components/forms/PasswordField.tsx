import { LocalizedContent } from "../../features/localization/LocalizedContent";
import {
  useEffect,
  useLayoutEffect,
  useRef,
  useState,
  type InputHTMLAttributes,
} from "react";
/** One stable input node: no duplicated plaintext, cursor loss or delayed keystrokes. */
export function PasswordField(
  props: Omit<InputHTMLAttributes<HTMLInputElement>, "type">,
) {
  const [visible, setVisible] = useState(false);
  const input = useRef<HTMLInputElement>(null);
  const selection = useRef<{ start: number | null; end: number | null } | null>(
    null,
  );
  useLayoutEffect(() => {
    if (
      selection.current &&
      input.current &&
      document.activeElement === input.current
    ) {
      input.current.setSelectionRange(
        selection.current.start,
        selection.current.end,
      );
    }
    selection.current = null;
  }, [visible]);
  useEffect(() => {
    if (props.disabled) setVisible(false);
  }, [props.disabled]);
  useEffect(() => {
    const hide = () => setVisible(false);
    const onVisibility = () => {
      if (document.visibilityState === "hidden") hide();
    };
    window.addEventListener("blur", hide);
    document.addEventListener("visibilitychange", onVisibility);
    return () => {
      window.removeEventListener("blur", hide);
      document.removeEventListener("visibilitychange", onVisibility);
    };
  }, []);
  return (
    <LocalizedContent>
      {
        <span
          className="passwordFieldControl"
          data-revealed={visible}
          onBlur={(event) => {
            if (
              !event.currentTarget.contains(event.relatedTarget as Node | null)
            )
              setVisible(false);
          }}
        >
          <input {...props} ref={input} type={visible ? "text" : "password"} />
          <button
            type="button"
            className="passwordVisibilityToggle"
            aria-label={visible ? "비밀번호 숨기기" : "비밀번호 표시"}
            aria-pressed={visible}
            disabled={props.disabled}
            onMouseDown={(event) => event.preventDefault()}
            onClick={() => {
              const field = input.current;
              selection.current = field
                ? { start: field.selectionStart, end: field.selectionEnd }
                : null;
              setVisible((value) => !value);
            }}
          >
            <svg
              viewBox="0 0 24 24"
              width="20"
              height="20"
              fill="none"
              stroke="currentColor"
              strokeWidth="1.7"
              aria-hidden="true"
            >
              <path d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12Z" />
              <circle cx="12" cy="12" r="3" />
              <path className="passwordVisibilitySlash" d="m4 4 16 16" />
            </svg>
          </button>
        </span>
      }
    </LocalizedContent>
  );
}
