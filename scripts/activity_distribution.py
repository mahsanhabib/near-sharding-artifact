#!/usr/bin/env python3
"""Roll hot_user / hot_contract tables into activity distributions.

Each hot_* query returns one row per entity: (account_id, usage_count). This
groups by usage_count and counts entities, producing the
activity_count -> entity_count distribution consumed by derive_metrics.py and
plot_ccdf.py.

Batch mode (default): reads every
  hot_user_<N>_<GRAPH>.csv      -> activityVsUserCount_<N>_<GRAPH>.csv
  hot_contract_<N>_<GRAPH>.csv  -> activityVsContractCount_<N>_<GRAPH>.csv
in --data-dir. Single-file mode: pass --in / --out.
"""
from __future__ import annotations

import argparse
import re
from pathlib import Path

import pandas as pd

PAT = re.compile(r"^hot_(user|contract)_(\d+)_(VFG|CIG|ACG)\.csv$", re.IGNORECASE)


def roll_up(in_path: Path, out_path: Path) -> int:
    df = pd.read_csv(in_path)
    count_col = "usage_count" if "usage_count" in df.columns else df.columns[-1]
    id_col = df.columns[0]
    result = (df.groupby(count_col)
                .agg(entity_count=(id_col, "count"))
                .reset_index()
                .sort_values(count_col, ascending=True))
    result.columns = ["activity_count", "entity_count"]
    result.to_csv(out_path, index=False)
    return len(result)


def main() -> None:
    ap = argparse.ArgumentParser(description="Build activity_count -> entity_count distributions.")
    ap.add_argument("--data-dir", default="data", type=Path)
    ap.add_argument("--in", dest="in_path", type=Path, help="single input CSV")
    ap.add_argument("--out", dest="out_path", type=Path, help="single output CSV")
    args = ap.parse_args()

    if args.in_path:
        out = args.out_path or args.in_path.with_name("activityVsCount_" + args.in_path.name)
        n = roll_up(args.in_path, out)
        print(f"{args.in_path.name} -> {out.name}  ({n} rows)")
        return

    made = 0
    for path in sorted(args.data_dir.glob("hot_*.csv")):
        m = PAT.match(path.name)
        if not m:
            continue
        domain, shards, graph = m.group(1).lower(), m.group(2), m.group(3).upper()
        prefix = "activityVsUserCount" if domain == "user" else "activityVsContractCount"
        out = args.data_dir / f"{prefix}_{shards}_{graph}.csv"
        roll_up(path, out)
        made += 1
    print(f"Built {made} activity-distribution CSVs in {args.data_dir}")


if __name__ == "__main__":
    main()
