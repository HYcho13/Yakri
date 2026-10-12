import { LocalizedContent } from "../../features/localization/LocalizedContent";
export type AccountMenuIconName =
  | "user"
  | "pharmacy"
  | "inbox"
  | "settings"
  | "logout"
  | "shield"
  | "sun"
  | "moon"
  | "monitor";
const paths: Record<AccountMenuIconName, string> = {
  user: "M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2 M16 7a4 4 0 1 1-8 0 4 4 0 0 1 8 0",
  pharmacy: "M4 21V5h16v16 M2 21h20 M9 21v-5h6v5 M12 7v6 M9 10h6",
  inbox: "M4 4h16v16H4z M4 13h5l1 3h4l1-3h5",
  settings:
    "M12 3v3 M12 18v3 M3 12h3 M18 12h3 M5.6 5.6l2.1 2.1 M16.3 16.3l2.1 2.1 M5.6 18.4l2.1-2.1 M16.3 7.7l2.1-2.1 M16 12a4 4 0 1 1-8 0 4 4 0 0 1 8 0",
  logout: "M9 4H4v16h5 M10 12h11 M17 8l4 4-4 4",
  shield: "M12 3l8 3v6c0 5-8 9-8 9s-8-4-8-9V6z M8 12l3 3 5-6",
  sun: "M12 2v2 M12 20v2 M2 12h2 M20 12h2 M5 5l1.5 1.5 M17.5 17.5L19 19 M5 19l1.5-1.5 M17.5 6.5L19 5 M16 12a4 4 0 1 1-8 0 4 4 0 0 1 8 0",
  moon: "M21 13a9 9 0 1 1-10-10 7 7 0 0 0 10 10",
  monitor: "M3 4h18v13H3z M12 17v4 M8 21h8",
};
export function AccountMenuIcon({ name }: { name: AccountMenuIconName }) {
  return (
    <LocalizedContent>
      {
        <svg
          className="accountMenuIcon"
          viewBox="0 0 24 24"
          aria-hidden="true"
          fill="none"
          stroke="currentColor"
          strokeWidth="1.7"
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <path d={paths[name]} />
        </svg>
      }
    </LocalizedContent>
  );
}
