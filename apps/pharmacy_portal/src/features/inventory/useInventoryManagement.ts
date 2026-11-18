import { useEffect, useRef, useState } from "react";
import type {
  InventoryPreview,
  InventoryRepository,
  InventoryRow,
} from "./inventoryRepository";

export type SelectedInventoryFile = { name: string; size: number | null };
export function useInventoryManagement(repo: InventoryRepository | null) {
  const [pharmacies, setPharmacies] = useState<
    { pharmacy_id: string; display_name: string }[]
  >([]);
  const [selected, setSelected] = useState(""),
    [search, setSearch] = useState(""),
    [offset, setOffset] = useState(0);
  const [rows, setRows] = useState<InventoryRow[]>([]),
    [total, setTotal] = useState(0);
  const [preview, setPreview] = useState<InventoryPreview | null>(null);
  const [file, setFile] = useState<SelectedInventoryFile | null>(null);
  const [operation, setOperation] = useState<"prepare" | "commit" | null>(null);
  const [scopeLoading, setScopeLoading] = useState(true),
    [stockLoading, setStockLoading] = useState(false);
  const [scopeError, setScopeError] = useState(""),
    [stockError, setStockError] = useState(""),
    [importError, setImportError] = useState("");
  const [notice, setNotice] = useState(""),
    [revision, setRevision] = useState(0),
    [scopeRevision, setScopeRevision] = useState(0);
  const alive = useRef(true),
    generation = useRef(0),
    listGeneration = useRef(0),
    acting = useRef(false);
  const busy = operation !== null;
  useEffect(() => {
    alive.current = true;
    return () => {
      alive.current = false;
      generation.current++;
      listGeneration.current++;
    };
  }, []);
  useEffect(() => {
    let active = true;
    setScopeLoading(true);
    setScopeError("");
    void repo?.pharmacies().then((scopes) => {
      if (active) {
        setPharmacies(scopes);
        setSelected((old) =>
          scopes.some((p) => p.pharmacy_id === old)
            ? old
            : scopes[0]?.pharmacy_id ?? ""
        );
      }
    }).catch(() => {
      if (active) {
        setPharmacies([]);
        setSelected("");
        setScopeError("소속 약국을 확인하지 못했어요. 다시 확인해 주세요.");
      }
    })
      .finally(() => {
        if (active) setScopeLoading(false);
      });
    return () => {
      active = false;
    };
  }, [repo, scopeRevision]);
  useEffect(() => {
    generation.current++;
    setFile(null);
    setPreview(null);
    setImportError("");
    setNotice("");
  }, [repo, selected]);
  useEffect(() => {
    const g = ++listGeneration.current;
    setRows([]);
    setTotal(0);
    setStockError("");
    if (!selected || !repo) {
      setStockLoading(false);
      return;
    }
    setStockLoading(true);
    void repo.list(selected, search, offset).then((page) => {
      if (alive.current && g === listGeneration.current) {
        setRows(page.rows);
        setTotal(page.total);
      }
    }).catch((error) => {
      if (alive.current && g === listGeneration.current) {
        setStockError(
          error instanceof Error ? error.message : "재고를 조회하지 못했어요.",
        );
      }
    })
      .finally(() => {
        if (alive.current && g === listGeneration.current) {
          setStockLoading(false);
        }
      });
  }, [repo, selected, search, offset, revision]);
  useEffect(() => {
    const change = () => {
      if (document.visibilityState === "hidden") {
        generation.current++;
        listGeneration.current++;
        setRows([]);
        setTotal(0);
        setPreview(null);
        setFile(null);
        setImportError("");
        setNotice("");
      } else {
        setRevision((v) => v + 1);
        setScopeRevision((v) => v + 1);
      }
    };
    document.addEventListener("visibilitychange", change);
    return () => document.removeEventListener("visibilitychange", change);
  }, []);

  function resetImport() {
    if (acting.current) return;
    generation.current++;
    setFile(null);
    setPreview(null);
    setImportError("");
    setNotice("");
  }
  async function prepare(
    nextFile?: File,
    confirmedDraft?: { text: string; name: string },
  ) {
    if (!repo || !selected || acting.current) return;
    acting.current = true;
    setOperation("prepare");
    setPreview(null);
    setImportError("");
    setNotice("");
    setFile(
      confirmedDraft
        ? {
          name: confirmedDraft.name,
          size: new TextEncoder().encode(confirmedDraft.text).length,
        }
        : nextFile
        ? { name: nextFile.name, size: nextFile.size }
        : { name: "MySQL 모의 데이터", size: null },
    );
    const g = ++generation.current;
    try {
      if (
        nextFile &&
        (!nextFile.name.toLowerCase().endsWith(".csv") ||
          nextFile.size > 1048576)
      ) throw Error("1MB 이하의 CSV 파일을 선택해 주세요.");
      let decoded = confirmedDraft?.text ?? "";
      if (nextFile) {
        const bytes = await nextFile.arrayBuffer();
        try {
          decoded = new TextDecoder("utf-8", { fatal: true }).decode(bytes);
        } catch {
          throw Error("UTF-8 CSV 파일로 저장해 주세요.");
        }
      }
      const next = nextFile || confirmedDraft
        ? await repo.prepare(selected, decoded)
        : await repo.mysql(selected);
      if (alive.current && g === generation.current) setPreview(next);
    } catch (error) {
      if (alive.current && g === generation.current) {
        setImportError(
          error instanceof Error
            ? error.message
            : "파일과 연결 상태를 확인해 주세요.",
        );
      }
    } finally {
      acting.current = false;
      if (alive.current) {
        setOperation(null);
        if (g !== generation.current && document.visibilityState !== "hidden") {
          setRevision((v) => v + 1);
        }
      }
    }
  }
  async function commit() {
    if (
      !repo || acting.current || !preview?.batch_id || preview.errors.length ||
      !preview.rows.length
    ) return;
    acting.current = true;
    setOperation("commit");
    setImportError("");
    const g = ++generation.current;
    try {
      const result = await repo.commit(preview.batch_id);
      if (alive.current && g === generation.current) {
        setPreview(null);
        setNotice(
          result.already_applied
            ? "이미 반영된 자료예요. 재고를 중복으로 변경하지 않았어요."
            : `${result.applied_count}품목을 반영했어요. 최신 목록과 기준시각을 확인해 주세요.`,
        );
        setRevision((v) => v + 1);
      }
    } catch (error) {
      if (alive.current && g === generation.current) {
        setPreview(null);
        setImportError(
          error instanceof Error
            ? error.message
            : "재고 반영에 실패했어요. 최신 목록을 다시 확인해 주세요.",
        );
      }
    } finally {
      acting.current = false;
      if (alive.current) {
        setOperation(null);
        if (g !== generation.current && document.visibilityState !== "hidden") {
          setRevision((v) => v + 1);
        }
      }
    }
  }
  return {
    pharmacies,
    selected,
    rows,
    total,
    preview,
    file,
    operation,
    busy,
    scopeLoading,
    stockLoading,
    scopeError,
    stockError,
    importError,
    notice,
    search,
    offset,
    prepare,
    commit,
    prepareDraft(text: string, name: string) {
      return prepare(undefined, { text, name });
    },
    resetImport,
    choose(id: string) {
      if (!acting.current) {
        setSelected(id);
        setOffset(0);
      }
    },
    find(value: string) {
      if (!acting.current) {
        setSearch(value);
        setOffset(0);
      }
    },
    page(value: number) {
      if (!acting.current) setOffset(value);
    },
    refresh() {
      if (!acting.current) setRevision((v) => v + 1);
    },
    retryScopes() {
      if (!acting.current) setScopeRevision((v) => v + 1);
    },
    dismissPreview() {
      if (!acting.current) setPreview(null);
    },
  };
}
