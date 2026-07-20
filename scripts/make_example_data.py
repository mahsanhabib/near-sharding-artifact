#!/usr/bin/env python3
"""Generate SYNTHETIC example data so the pipeline can be run end-to-end.

This produces small, fake CSVs in the same shape as the real query outputs, so
you can run the whole pipeline (activity_distribution -> derive_metrics ->
heatmap / plot_ccdf / load_latency_correlation) without BigQuery access. The
numbers are random and are NOT the paper's results — they only exercise the code.

Writes into --data-dir:
  hot_{user,contract}_<N>_<GRAPH>.csv   (entity_id, usage_count)
  throughput_per_shard.csv / gas_per_shard.csv / latency_per_shard.csv
"""
from __future__ import annotations

import argparse
import csv
from pathlib import Path

import numpy as np

SHARDS = [4, 6, 8, 9]
GRAPHS = ["VFG", "CIG", "ACG"]
# users: heavier tail that drifts across eras (higher JS divergence);
# contracts: near-stable tail across eras (lower JS divergence) — mirrors the paper.
USER_A = {4: 2.00, 6: 2.05, 8: 2.20, 9: 2.25}
CONTRACT_A = {4: 2.60, 6: 2.61, 8: 2.62, 9: 2.63}


def _write_hot(path: Path, rng, n_entities: int, a: float, prefix: str) -> None:
    counts = np.clip(rng.zipf(a, size=n_entities), 1, 1_000_000)
    with path.open("w", newline="") as fh:
        w = csv.writer(fh)
        w.writerow([f"{prefix}_id", "usage_count"])
        for i, c in enumerate(counts):
            w.writerow([f"{prefix}{i}", int(c)])


def main() -> None:
    ap = argparse.ArgumentParser(description="Generate synthetic example data (not real results).")
    ap.add_argument("--data-dir", default="data", type=Path)
    ap.add_argument("--seed", type=int, default=42)
    args = ap.parse_args()
    args.data_dir.mkdir(parents=True, exist_ok=True)
    rng = np.random.default_rng(args.seed)

    for n in SHARDS:
        for g in GRAPHS:
            _write_hot(args.data_dir / f"hot_user_{n}_{g}.csv", rng, 3000, USER_A[n], "user")
            _write_hot(args.data_dir / f"hot_contract_{n}_{g}.csv", rng, 600, CONTRACT_A[n], "contract")

    # per-shard performance: latency rises with load (= throughput x gas) + noise
    tp, gas, lat = [], [], []
    for cfg in SHARDS:
        for s in range(cfg):
            throughput = float(rng.uniform(1, 110))
            gas_val = float(rng.uniform(0.5, 5.0))
            latency = max(0.5, 1.0 + 0.01 * (throughput * gas_val) + float(rng.normal(0, 0.3)))
            tp.append((cfg, s, round(throughput, 4)))
            gas.append((cfg, s, round(gas_val, 4)))
            lat.append((cfg, s, round(latency, 4)))

    def _dump(path, header, rows):
        with path.open("w", newline="") as fh:
            w = csv.writer(fh)
            w.writerow(header)
            w.writerows(rows)

    _dump(args.data_dir / "throughput_per_shard.csv", ["config", "shard", "throughput"], tp)
    _dump(args.data_dir / "gas_per_shard.csv", ["config", "shard", "avg_tgas_per_execution"], gas)
    _dump(args.data_dir / "latency_per_shard.csv", ["config", "shard", "avg_latency_sec"], lat)

    print(f"Synthetic example data written to {args.data_dir}  (NOT real results)")


if __name__ == "__main__":
    main()
