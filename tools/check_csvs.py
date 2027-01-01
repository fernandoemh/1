#!/usr/bin/env python3
"""Lightweight CSV & scope-tag validator for jam_30m / endless_reuse data tables.

Checks data/items.csv, data/characters.csv, data/events.csv, and data/deadlines.csv
without modifying any files or runtime defaults.
"""

from __future__ import annotations

import csv
import sys
from collections import Counter
from pathlib import Path

VALID_SCOPES = {"jam_30m", "endless_reuse"}

TABLE_REQUIRED_COLS: dict[str, tuple[str, ...]] = {
    "items.csv": ("id", "name", "base_price", "scope"),
    "characters.csv": ("id", "name", "archetype", "haggle_tolerance", "scope"),
    "events.csv": ("id", "name", "price_mult", "patience_delta", "scope"),
    "deadlines.csv": ("id", "day", "quota", "scope"),
}


def check_table(data_dir: Path, filename: str, required_cols: tuple[str, ...]) -> list[str]:
    path = data_dir / filename
    errors: list[str] = []
    if not path.is_file():
        return [f"[{filename}] Missing file: {path}"]

    with path.open("r", encoding="utf-8-sig", newline="") as handle:
        reader = csv.reader(handle)
        rows = [row for row in reader if any(cell.strip() for cell in row)]

    if not rows:
        return [f"[{filename}] File is empty."]

    headers = [col.strip() for col in rows[0]]
    header_set = set(headers)
    missing = [col for col in required_cols if col not in header_set]
    if missing:
        return [f"[{filename}] Missing required columns: {', '.join(missing)}"]

    id_idx = headers.index("id")
    scope_idx = headers.index("scope")
    seen_ids: set[str] = set()
    scope_counts: Counter[str] = Counter()

    for line_no, values in enumerate(rows[1:], start=2):
        if len(values) != len(headers):
            errors.append(
                f"[{filename}:{line_no}] Column count mismatch: expected {len(headers)}, got {len(values)}."
            )
            continue

        row_id = values[id_idx].strip()
        scope = values[scope_idx].strip()

        if not row_id:
            errors.append(f"[{filename}:{line_no}] Empty id.")
        elif row_id in seen_ids:
            errors.append(f"[{filename}:{line_no}] Duplicate id '{row_id}'.")
        else:
            seen_ids.add(row_id)

        if scope not in VALID_SCOPES:
            errors.append(
                f"[{filename}:{line_no}] Invalid scope '{scope}' (expected jam_30m or endless_reuse)."
            )
        else:
            scope_counts[scope] += 1

    if not errors:
        print(
            f"OK  {filename}: {len(rows) - 1} rows "
            f"(jam_30m={scope_counts['jam_30m']}, endless_reuse={scope_counts['endless_reuse']})"
        )
    return errors


def main() -> int:
    repo_root = Path(__file__).resolve().parent.parent
    data_dir = repo_root / "data"
    all_errors: list[str] = []

    for filename, required_cols in TABLE_REQUIRED_COLS.items():
        all_errors.extend(check_table(data_dir, filename, required_cols))

    if all_errors:
        for err in all_errors:
            print(f"ERR {err}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
