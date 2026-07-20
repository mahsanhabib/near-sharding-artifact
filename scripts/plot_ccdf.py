#!/usr/bin/env python3
"""CCDF plots of the activity distributions (replaces the old update_CCDF.py).

For each domain (Users / Contracts) draws the complementary CDF of activity on
log-log axes, overlaying the four shard configurations per graph (VFG/CIG/ACG).
Reads the activityVs*Count CSVs directly — no Excel formulas.

Inputs (in --data-dir), columns [activity_count, entity_count]:
  activityVsUserCount_<N>_<GRAPH>.csv / activityVsContractCount_<N>_<GRAPH>.csv
"""
from __future__ import annotations

import argparse
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd

SHARDS = [4, 6, 8, 9]
GRAPHS = ["VFG", "CIG", "ACG"]
DOMAINS = [("User", "activityVsUserCount", "Users"),
           ("Contract", "activityVsContractCount", "Contracts")]


def _ccdf(df: pd.DataFrame):
    """Return (activity, P[activity >= x]) from a two-column distribution frame."""
    x = pd.to_numeric(df.iloc[:, 0], errors="coerce")
    w = pd.to_numeric(df.iloc[:, 1], errors="coerce")
    m = x.notna() & w.notna() & (w > 0)
    x, w = x[m].to_numpy(), w[m].to_numpy()
    order = np.argsort(x)
    x, w = x[order], w[order]
    total = w.sum()
    ccdf = 1.0 - (np.cumsum(w) - w) / total  # P[X >= x]
    return x, ccdf


def main() -> None:
    ap = argparse.ArgumentParser(description="Plot CCDFs of the activity distributions.")
    ap.add_argument("--data-dir", default="data", type=Path)
    ap.add_argument("--fig-dir", default="figures", type=Path)
    args = ap.parse_args()
    args.fig_dir.mkdir(parents=True, exist_ok=True)

    wrote = []
    for domain, prefix, title in DOMAINS:
        fig, axes = plt.subplots(1, len(GRAPHS), figsize=(11, 3), constrained_layout=True)
        any_data = False
        for ax, graph in zip(axes, GRAPHS):
            for n in SHARDS:
                path = args.data_dir / f"{prefix}_{n}_{graph}.csv"
                if not path.exists():
                    continue
                x, y = _ccdf(pd.read_csv(path))
                if len(x):
                    ax.plot(x, y, marker=".", ms=3, lw=1, label=f"{n} shards")
                    any_data = True
            ax.set_xscale("log")
            ax.set_yscale("log")
            ax.set_title(f"{graph} ({title})")
            ax.set_xlabel("activity count")
            ax.set_ylabel("CCDF  P[X >= x]")
            ax.legend(fontsize=7)
        if not any_data:
            plt.close(fig)
            continue
        out = args.fig_dir / f"ccdf_{domain.lower()}.png"
        fig.savefig(out, dpi=200, bbox_inches="tight")
        plt.close(fig)
        wrote.append(out)

    for o in wrote:
        print(f"Wrote {o}")
    if not wrote:
        print("No activityVs*Count CSVs found in", args.data_dir)


if __name__ == "__main__":
    main()
