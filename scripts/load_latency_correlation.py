#!/usr/bin/env python3
"""Shard load vs. latency correlation (Pearson r), CSV-native.

Load is the paper's effective shard load = throughput x gas. This script joins
the three per-shard query outputs, computes load, correlates it with average
latency across all (config, shard) rows, and draws the scatter (Fig. 9b).

Inputs (in --data-dir):
  throughput_per_shard.csv : config, shard, throughput
  gas_per_shard.csv        : config, shard, avg_tgas_per_execution
  latency_per_shard.csv    : config, shard, avg_latency_sec

(Per-shard values are the per-epoch query outputs aggregated to one row per
shard, e.g. mean over epochs.)
"""
from __future__ import annotations

import argparse
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
from scipy.stats import pearsonr


def main() -> None:
    ap = argparse.ArgumentParser(description="Correlate shard load (throughput x gas) with latency.")
    ap.add_argument("--data-dir", default="data", type=Path)
    ap.add_argument("--fig-dir", default="figures", type=Path)
    args = ap.parse_args()
    args.fig_dir.mkdir(parents=True, exist_ok=True)

    tp = pd.read_csv(args.data_dir / "throughput_per_shard.csv")
    gas = pd.read_csv(args.data_dir / "gas_per_shard.csv")
    lat = pd.read_csv(args.data_dir / "latency_per_shard.csv")

    df = tp.merge(gas, on=["config", "shard"]).merge(lat, on=["config", "shard"])
    df["load"] = df["throughput"] * df["avg_tgas_per_execution"]

    load = pd.to_numeric(df["load"], errors="coerce")
    latency = pd.to_numeric(df["avg_latency_sec"], errors="coerce")
    mask = load.notna() & latency.notna()
    load, latency = load[mask].to_numpy(), latency[mask].to_numpy()

    r, p_value = pearsonr(load, latency)
    print(f"n = {len(load)}")
    print(f"Pearson correlation (load vs latency): r = {r:.4f},  p = {p_value:.2e}")

    fig, ax = plt.subplots(figsize=(4.5, 3.4), constrained_layout=True)
    for cfg, g in df[mask.values].groupby("config"):
        ax.scatter(g["load"], g["avg_latency_sec"], s=28, alpha=0.8, label=f"{cfg} shards")
    ax.set_xlabel("Shard load (throughput x gas)")
    ax.set_ylabel("Average latency (s)")
    ax.set_title(f"Load vs. latency  (r = {r:.2f}, p = {p_value:.1e})")
    ax.legend(fontsize=8)
    out = args.fig_dir / "load_vs_latency.png"
    fig.savefig(out, dpi=300, bbox_inches="tight")
    print(f"Wrote {out}")


if __name__ == "__main__":
    main()
