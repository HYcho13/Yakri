import { type FormEvent, useState } from "react";
import { LocalizedContent } from "../localization/LocalizedContent";
import { PharmacySetupEditor } from "../pharmacy/PharmacySetupEditor";
import {
  createPharmacySetupRepository,
  type SetupPharmacy,
} from "../pharmacy/pharmacySetupRepository";

export function AdminPharmacySetupPanel() {
  const [repo] = useState(createPharmacySetupRepository);
  const [query, setQuery] = useState("");
  const [matches, setMatches] = useState<SetupPharmacy[]>();
  const [selected, setSelected] = useState("");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");
  if (!repo) return null;
  const repository = repo;

  async function search(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (query.trim().length < 2 || busy) return;
    setBusy(true);
    setSelected("");
    setMatches(undefined);
    setError("");
    try {
      setMatches(await repository.findPharmacies(query.trim()));
    } catch (err) {
      setError((err as Error).message);
    } finally {
      setBusy(false);
    }
  }

  return (
    <LocalizedContent>
      <details className="adminDetail pharmacySetupAdmin">
        <summary>약국 초기 설정 대신 준비</summary>
        <form className="pharmacySetupSearch" onSubmit={search}>
          <label>
            약국 이름 또는 주소
            <input
              value={query}
              maxLength={100}
              disabled={busy}
              onChange={(event) => setQuery(event.target.value)}
            />
          </label>
          <button
            type="submit"
            className="smallButton"
            disabled={busy || query.trim().length < 2}
          >
            {busy ? "검색 중…" : "약국 검색"}
          </button>
        </form>
        {error && <p role="alert">{error}</p>}
        {matches && (matches.length
          ? (
            <label>
              초안을 공유할 약국
              <select
                value={selected}
                onChange={(event) => setSelected(event.target.value)}
              >
                <option value="">약국 선택</option>
                {matches.map((pharmacy) => (
                  <option key={pharmacy.id} value={pharmacy.id}>
                    {pharmacy.name} · {pharmacy.address}
                  </option>
                ))}
              </select>
            </label>
          )
          : <p>일치하는 약국이 없어요.</p>)}
        {selected && (
          <PharmacySetupEditor
            key={selected}
            pharmacyId={selected}
            repository={repository}
          />
        )}
      </details>
    </LocalizedContent>
  );
}
