import { useEffect, useRef, useState } from "react";
import type { MedicineResult, PatientRepository } from "./patientRepository";

/** Searches stay in memory; changing the query invalidates every earlier response. */
export function useMedicineSearch(repository: PatientRepository | null) {
  const [query, setQuery] = useState("");
  const [submittedQuery, setSubmittedQuery] = useState("");
  const [results, setResults] = useState<MedicineResult[] | null>(null);
  const [selected, setSelected] = useState<MedicineResult | null>(null);
  const [searching, setSearching] = useState(false);
  const [searchError, setSearchError] = useState<string | null>(null);
  const [suggestions, setSuggestions] = useState<MedicineResult[]>([]);
  const [suggestOpen, setSuggestOpen] = useState(false);
  const [activeIndex, setActiveIndex] = useState(-1);
  const [composing, setComposing] = useState(false);
  const sequence = useRef(0);

  useEffect(
    () => () => {
      sequence.current += 1;
    },
    [repository],
  );

  useEffect(() => {
    if (!repository || !suggestOpen || composing || query.trim().length < 2)
      return;
    let cancelled = false;
    const timer = window.setTimeout(() => {
      repository
        .searchMedicines(query.trim())
        .then((found) => {
          if (!cancelled) setSuggestions(found.slice(0, 6));
        })
        .catch(() => {
          if (!cancelled) setSuggestions([]);
        });
    }, 220);
    return () => {
      cancelled = true;
      window.clearTimeout(timer);
    };
  }, [repository, query, suggestOpen, composing]);

  function changeQuery(value: string) {
    sequence.current += 1;
    setQuery(value);
    setSelected(null);
    setResults(null);
    setSearching(false);
    setSearchError(null);
    setSuggestions([]);
    setActiveIndex(-1);
    setSuggestOpen(true);
  }

  function closeSuggestions() {
    setSuggestOpen(false);
    setActiveIndex(-1);
  }

  async function search() {
    const trimmed = query.trim();
    if (!repository || composing || trimmed.length < 2) return;
    const requestId = ++sequence.current;
    closeSuggestions();
    setSelected(null);
    setSearching(true);
    setSearchError(null);
    setResults(null);
    setSubmittedQuery(trimmed);
    try {
      const found = await repository.searchMedicines(trimmed);
      if (requestId === sequence.current) setResults(found);
    } catch (caught) {
      if (requestId === sequence.current) {
        setSearchError(
          caught instanceof Error
            ? caught.message
            : "검색에 실패했어요. 다시 시도해 주세요.",
        );
      }
    } finally {
      if (requestId === sequence.current) setSearching(false);
    }
  }

  function selectMedicine(medicine: MedicineResult) {
    sequence.current += 1;
    setQuery(medicine.displayName);
    setSelected(medicine);
    setResults([medicine]);
    setSearching(false);
    setSearchError(null);
    setSuggestions([]);
    closeSuggestions();
  }

  return {
    query,
    submittedQuery,
    results,
    selected,
    searching,
    searchError,
    suggestions,
    suggestOpen,
    activeIndex,
    composing,
    changeQuery,
    search,
    selectMedicine,
    closeSuggestions,
    setSuggestOpen,
    setActiveIndex,
    setComposing: (value: boolean) => {
      setComposing(value);
      setSuggestions([]);
      setActiveIndex(-1);
    },
  };
}
