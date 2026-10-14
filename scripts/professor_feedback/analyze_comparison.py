"""Summarize paired phone-roleplay versus YakRi task trials.

Only real, manually observed rows belong in the input CSV. This script does not
generate timings or interpret a role-play as evidence from a working pharmacy.
"""

from __future__ import annotations

import argparse
import csv
from collections import defaultdict
from pathlib import Path
from statistics import median


FIELDS = (
    "pair_id", "scenario", "method", "participant_code", "order",
    "device", "status", "total_seconds", "user_seconds", "staff_seconds",
    "user_actions", "staff_actions", "product_errors", "repeats", "notes",
)
METHODS = {"phone_roleplay", "yakri"}
STATUSES = {"success", "failure", "no_response", "aborted"}
NUMBERS = {
    "total_seconds", "user_seconds", "staff_seconds", "user_actions",
    "staff_actions", "product_errors", "repeats",
}


def load_trials(path: Path) -> list[dict[str, object]]:
    """Read and validate de-identified observations; reject invented defaults."""
    with path.open(encoding="utf-8-sig", newline="") as handle:
        reader = csv.DictReader(handle)
        if tuple(reader.fieldnames or ()) != FIELDS:
            raise ValueError("CSV columns differ from the published template")
        trials: list[dict[str, object]] = []
        seen: set[tuple[str, str]] = set()
        for line, raw in enumerate(reader, start=2):
            row: dict[str, object] = {key: (value or "").strip() for key, value in raw.items()}
            if any(not row[key] for key in ("pair_id", "scenario", "method", "participant_code", "order", "status")):
                raise ValueError(f"line {line}: required identifier/status missing")
            if row["scenario"] not in {"one", "three"}:
                raise ValueError(f"line {line}: scenario must be one/three")
            if row["method"] not in METHODS or row["status"] not in STATUSES:
                raise ValueError(f"line {line}: invalid method/status")
            if row["order"] not in {"first", "second"}:
                raise ValueError(f"line {line}: invalid order")
            key = (str(row["pair_id"]), str(row["method"]))
            if key in seen:
                raise ValueError(f"line {line}: duplicate pair and method")
            seen.add(key)
            for field in NUMBERS:
                value = str(row[field])
                if not value:
                    if row["status"] == "success":
                        raise ValueError(f"line {line}: successful trial lacks {field}")
                    row[field] = None
                    continue
                try:
                    number = float(value)
                except ValueError as exc:
                    raise ValueError(f"line {line}: {field} is not numeric") from exc
                if not 0 <= number < 86400:
                    raise ValueError(f"line {line}: {field} out of range")
                if field in {"user_actions", "staff_actions", "product_errors", "repeats"} and not number.is_integer():
                    raise ValueError(f"line {line}: {field} must be an integer")
                row[field] = number
            trials.append(row)
    paired: dict[str, list[dict[str, object]]] = defaultdict(list)
    for row in trials:
        paired[str(row["pair_id"])].append(row)
    for pair_id, rows in paired.items():
        if len({(row["participant_code"], row["scenario"], row["device"]) for row in rows}) != 1:
            raise ValueError(f"pair {pair_id}: participant, scenario or device differs")
        if len(rows) == 2 and {row["order"] for row in rows} != {"first", "second"}:
            raise ValueError(f"pair {pair_id}: method order must alternate")
    return trials


def summarize(trials: list[dict[str, object]]) -> str:
    """Report all attempts and successful paired comparisons separately."""
    if not trials:
        return "실행 기록 0건: 비교 결과 없음. 실제 관찰 후 CSV를 채우세요."
    groups: dict[tuple[str, str], list[dict[str, object]]] = defaultdict(list)
    pairs: dict[str, list[dict[str, object]]] = defaultdict(list)
    for row in trials:
        groups[(str(row["scenario"]), str(row["method"]))].append(row)
        pairs[str(row["pair_id"])].append(row)
    participants = {str(row["participant_code"]) for row in trials}
    lines = [
        "# 비교 실험 집계",
        f"참여자 {len(participants)}명, 전체 시도 {len(trials)}건. 전화 방식은 역할극이며 실제 약국 응답시간이 아닙니다.",
    ]
    for key in sorted(groups):
        rows = groups[key]
        passed = [row for row in rows if row["status"] == "success"]
        lines.append(f"\n## {key[0]} · {key[1]}: 성공 {len(passed)}/{len(rows)}")
        for field in ("total_seconds", "user_seconds", "staff_seconds", "user_actions", "staff_actions", "product_errors", "repeats"):
            values = [float(row[field]) for row in passed if row[field] is not None]
            if values:
                lines.append(f"- {field}: 중앙값 {median(values):g}, 범위 {min(values):g}–{max(values):g} (성공 건만)")
        failures = [str(row["status"]) for row in rows if row["status"] != "success"]
        if failures:
            lines.append(f"- 실패/무응답/중단: {', '.join(failures)}")
    for scenario in ("one", "three"):
        differences = []
        for pair_id, rows in pairs.items():
            scoped = {str(row["method"]): row for row in rows if row["scenario"] == scenario}
            if set(scoped) == METHODS and all(row["status"] == "success" for row in scoped.values()):
                phone = float(scoped["phone_roleplay"]["total_seconds"])
                yakri = float(scoped["yakri"]["total_seconds"])
                differences.append((pair_id, phone - yakri))
        if differences:
            values = [difference for _, difference in differences]
            lines.append(f"\n{scenario} 성공 쌍 {len(values)}개: 전화 역할극 − YakRi 전체시간 차이 중앙값 {median(values):g}초 (양수면 YakRi가 빠름).")
        else:
            lines.append(f"\n{scenario} 성공 쌍 0개: 시간 우위 판단 불가.")
    lines.append("\n표본 수, 실패·무응답, 실제 참여자 수와 실행 환경을 함께 공개하세요. 통계적 유의성이나 실제 약국 효익을 이 표만으로 주장하지 마세요.")
    return "\n".join(lines)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("csv", type=Path, help="de-identified trial CSV")
    parser.add_argument("--init", action="store_true", help="create an empty recording template")
    args = parser.parse_args()
    if args.init:
        if args.csv.exists():
            parser.error("refusing to overwrite an existing recording")
        args.csv.parent.mkdir(parents=True, exist_ok=True)
        with args.csv.open("w", encoding="utf-8", newline="") as handle:
            csv.writer(handle).writerow(FIELDS)
        print(f"빈 기록지 생성: {args.csv}")
        return
    try:
        print(summarize(load_trials(args.csv)))
    except (OSError, ValueError) as exc:
        parser.error(str(exc))


if __name__ == "__main__":
    main()
