#!/usr/bin/env python3
"""Compute skew metrics + Jensen-Shannon divergence from activity-distribution CSVs.

Reads the per-(graph, era) activity distributions produced by
activity_distribution.py and writes two tidy CSVs (no Excel/workbook dependency):

  derived_summary.csv : one row per (domain, graph, shard-config) with Gini,
                        top-k shares, percentiles, entropy, mean, max, etc.
  derived_js.csv      : pairwise JS divergence between shard configs, per
                        (domain, graph); consumed by heatmap.py.

Input files (in --data-dir), columns [activity_count, entity_count]:
  activityVsUserCount_<N>_<GRAPH>.csv
  activityVsContractCount_<N>_<GRAPH>.csv     with N in {4,6,8,9}, GRAPH in {VFG,CIG,ACG}
"""
from __future__ import annotations

import argparse
import csv
import math
from pathlib import Path

SHARDS = [4, 6, 8, 9]
GRAPHS = ["VFG", "CIG", "ACG"]
DOMAINS = [("User", "activityVsUserCount"), ("Contract", "activityVsContractCount")]


def _read_pairs(path: Path) -> list[tuple[float, int]]:
    """Load a distribution CSV as sorted [(activity_value, weight)] pairs."""
    pairs: list[tuple[float, int]] = []
    with path.open(newline="") as fh:
        reader = csv.reader(fh)
        next(reader, None)  # header
        for row in reader:
            if len(row) < 2:
                continue
            try:
                x, w = float(row[0]), int(round(float(row[1])))
            except ValueError:
                continue
            if w > 0:
                pairs.append((x, w))
    pairs.sort(key=lambda t: t[0])
    return pairs


# ---- metric helpers (operate on weighted pairs) ----
def _weighted_quantile(pairs, q):
    total = sum(w for _, w in pairs)
    target, running = q * total, 0
    for x, w in pairs:
        running += w
        if running >= target:
            return x
    return pairs[-1][0]


def _top_share(pairs, top_fraction):
    total_entities = sum(w for _, w in pairs)
    total_events = sum(x * w for x, w in pairs)
    if total_entities == 0 or total_events == 0:
        return 0.0
    k = max(1, int(math.ceil(top_fraction * total_entities)))
    remaining, events_from_top = k, 0.0
    for x, w in sorted(pairs, key=lambda t: t[0], reverse=True):
        if remaining <= 0:
            break
        take = min(remaining, w)
        events_from_top += x * take
        remaining -= take
    return events_from_top / total_events


def _gini_from_pairs(pairs):
    total_entities = sum(w for _, w in pairs)
    total_income = sum(x * w for x, w in pairs)
    if total_entities == 0 or total_income == 0:
        return 0.0
    cumulative_pop = cumulative_income = 0.0
    prev_pop_share = prev_income_share = area = 0.0
    for x, w in pairs:
        cumulative_pop += w
        cumulative_income += x * w
        pop_share = cumulative_pop / total_entities
        income_share = cumulative_income / total_income
        area += (prev_income_share + income_share) * (pop_share - prev_pop_share) / 2.0
        prev_pop_share, prev_income_share = pop_share, income_share
    return 1.0 - 2.0 * area


def _normalized_entropy(pairs):
    total_entities = sum(w for _, w in pairs)
    total_events = sum(x * w for x, w in pairs)
    if total_entities <= 1 or total_events <= 0:
        return 0.0
    h = 0.0
    for x, w in pairs:
        if x <= 0:
            continue
        p = x / total_events
        h -= w * p * math.log(p)
    return h / math.log(total_entities)


def _conditional_tail_mean(pairs, threshold):
    num, den = 0.0, 0
    for x, w in pairs:
        if x >= threshold:
            num += x * w
            den += w
    return (num / den) if den else 0.0


def _distribution_on_activity_values(pairs):
    total = sum(w for _, w in pairs)
    return {x: w / total for x, w in pairs} if total else {}


def _js_divergence(dist_a, dist_b):
    keys = set(dist_a) | set(dist_b)
    if not keys:
        return 0.0
    m = {k: 0.5 * dist_a.get(k, 0.0) + 0.5 * dist_b.get(k, 0.0) for k in keys}

    def kl(p, q):
        val = 0.0
        for key, p_val in p.items():
            q_val = q.get(key, 0.0)
            if p_val > 0 and q_val > 0:
                val += p_val * math.log(p_val / q_val, 2)
        return val

    return 0.5 * kl(dist_a, m) + 0.5 * kl(dist_b, m)


def _compute_metrics(pairs):
    total_entities = sum(w for _, w in pairs)
    total_events = sum(x * w for x, w in pairs)
    if total_entities == 0 or total_events == 0:
        return None
    median = _weighted_quantile(pairs, 0.5)
    p99 = _weighted_quantile(pairs, 0.99)
    return {
        "entities": int(total_entities),
        "total_events": total_events,
        "mean": total_events / total_entities,
        "median_p50": median,
        "p90": _weighted_quantile(pairs, 0.9),
        "p95": _weighted_quantile(pairs, 0.95),
        "p99": p99,
        "p99_9": _weighted_quantile(pairs, 0.999),
        "p99_div_p50": (p99 / median) if median else 0.0,
        "tail_mean_ge_p99": _conditional_tail_mean(pairs, p99),
        "gini": _gini_from_pairs(pairs),
        "top1pct_share": _top_share(pairs, 0.01),
        "top5pct_share": _top_share(pairs, 0.05),
        "top10pct_share": _top_share(pairs, 0.10),
        "entropy_norm": _normalized_entropy(pairs),
        "max": pairs[-1][0],
    }


SUMMARY_COLS = ["domain", "graph", "shards", "entities", "total_events", "mean",
                "median_p50", "p90", "p95", "p99", "p99_9", "p99_div_p50",
                "tail_mean_ge_p99", "gini", "top1pct_share", "top5pct_share",
                "top10pct_share", "entropy_norm", "max"]


def main() -> None:
    ap = argparse.ArgumentParser(description="Derive skew metrics + JS divergence from distribution CSVs.")
    ap.add_argument("--data-dir", default="data", type=Path)
    ap.add_argument("--out-dir", default=None, type=Path, help="where to write derived_*.csv (default: --data-dir)")
    args = ap.parse_args()
    out_dir = args.out_dir or args.data_dir
    out_dir.mkdir(parents=True, exist_ok=True)

    summary_rows, js_rows = [], []
    for domain, prefix in DOMAINS:
        for graph in GRAPHS:
            dists = {}
            for n in SHARDS:
                path = args.data_dir / f"{prefix}_{n}_{graph}.csv"
                if not path.exists():
                    continue
                pairs = _read_pairs(path)
                if not pairs:
                    continue
                metrics = _compute_metrics(pairs)
                if metrics:
                    summary_rows.append({"domain": domain, "graph": graph, "shards": n, **metrics})
                dists[n] = _distribution_on_activity_values(pairs)
            present = sorted(dists)
            for i in range(len(present)):
                for j in range(i + 1, len(present)):
                    a, b = present[i], present[j]
                    js_rows.append({"domain": domain, "graph": graph, "shard_a": a, "shard_b": b,
                                    "js_divergence": _js_divergence(dists[a], dists[b])})

    with (out_dir / "derived_summary.csv").open("w", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=SUMMARY_COLS)
        w.writeheader()
        w.writerows(summary_rows)
    with (out_dir / "derived_js.csv").open("w", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=["domain", "graph", "shard_a", "shard_b", "js_divergence"])
        w.writeheader()
        w.writerows(js_rows)

    print(f"Wrote {len(summary_rows)} summary rows -> {out_dir/'derived_summary.csv'}")
    print(f"Wrote {len(js_rows)} JS-divergence rows -> {out_dir/'derived_js.csv'}")


if __name__ == "__main__":
    main()
