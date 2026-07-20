#!/usr/bin/env python3
"""Render the Jensen-Shannon divergence heatmap (Users vs Contracts).

Reads derived_js.csv (produced by derive_metrics.py) — no hard-coded values —
and draws two panels (rows = VFG/CIG/ACG, cols = shard-config pairs) sharing one
colour scale. Saves js_divergence_heatmap.png.
"""
from __future__ import annotations

import argparse
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import pandas as pd

GRAPHS = ["VFG", "CIG", "ACG"]
PAIRS = [(4, 6), (4, 8), (4, 9), (6, 8), (6, 9), (8, 9)]


def _matrix(df: pd.DataFrame, domain: str) -> pd.DataFrame:
    rows = []
    for graph in GRAPHS:
        sub = df[(df["domain"] == domain) & (df["graph"] == graph)]
        lookup = {(int(a), int(b)): v for a, b, v in
                  zip(sub["shard_a"], sub["shard_b"], sub["js_divergence"])}
        rows.append([lookup.get(p, float("nan")) for p in PAIRS])
    return pd.DataFrame(rows, index=GRAPHS, columns=[f"{a}-{b}" for a, b in PAIRS])


def main() -> None:
    ap = argparse.ArgumentParser(description="Plot JS-divergence heatmap from derived_js.csv.")
    ap.add_argument("--data-dir", default="data", type=Path)
    ap.add_argument("--fig-dir", default="figures", type=Path)
    args = ap.parse_args()
    args.fig_dir.mkdir(parents=True, exist_ok=True)

    df = pd.read_csv(args.data_dir / "derived_js.csv")
    user_mat, contract_mat = _matrix(df, "User"), _matrix(df, "Contract")

    fig, axes = plt.subplots(1, 2, figsize=(10, 2.4), constrained_layout=True)
    vmin = min(user_mat.min().min(), contract_mat.min().min())
    vmax = max(user_mat.max().max(), contract_mat.max().max())
    for ax, mat, title in ((axes[0], user_mat, "Users"), (axes[1], contract_mat, "Contracts")):
        im = ax.imshow(mat.values, aspect="auto", vmin=vmin, vmax=vmax)
        ax.set_title(title)
        ax.set_xticks(range(len(mat.columns)), mat.columns)
        ax.set_yticks(range(len(mat.index)), mat.index)
        ax.set_xlabel("Shard pair")
        ax.set_ylabel("Graph type")
        for i in range(mat.shape[0]):
            for j in range(mat.shape[1]):
                v = mat.iloc[i, j]
                if v == v:  # not NaN
                    ax.text(j, i, f"{v:.3f}", ha="center", va="center", fontsize=9)
    cbar = fig.colorbar(im, ax=axes, fraction=0.046, pad=0.04)
    cbar.set_label("JS divergence")

    out = args.fig_dir / "js_divergence_heatmap.png"
    fig.savefig(out, dpi=300, bbox_inches="tight")
    print(f"Wrote {out}")


if __name__ == "__main__":
    main()
