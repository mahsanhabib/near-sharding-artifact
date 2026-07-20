# `data/` — input & output CSV contract

The Python pipeline reads and writes plain CSVs here (no Excel). Put your
query-output CSVs in this folder using the names below, then run the scripts.
To see it work first, run `scripts/run_demo.sh` (generates synthetic data).

## Inputs you provide (export from the `sql/` queries)

| File | Columns | Produced by |
|---|---|---|
| `hot_user_<N>_<GRAPH>.csv` | `account_id, usage_count` | `sql/<N>-shard/hot_user_<GRAPH>.sql` |
| `hot_contract_<N>_<GRAPH>.csv` | `contract_id, usage_count` | `sql/<N>-shard/hot_contract_<GRAPH>.sql` |
| `throughput_per_shard.csv` | `config, shard, throughput` | `perf_throughput_per_shard.sql` (aggregate per-epoch → per-shard) |
| `gas_per_shard.csv` | `config, shard, avg_tgas_per_execution` | `perf_gas_per_shard.sql` |
| `latency_per_shard.csv` | `config, shard, avg_latency_sec` | `perf_latency_per_shard.sql` (aggregate per-epoch → per-shard) |

`<N>` ∈ {4, 6, 8, 9}; `<GRAPH>` ∈ {VFG, CIG, ACG}.

## Intermediate / output (written by the scripts)

| File | Columns | Written by |
|---|---|---|
| `activityVsUserCount_<N>_<GRAPH>.csv` | `activity_count, entity_count` | `activity_distribution.py` |
| `activityVsContractCount_<N>_<GRAPH>.csv` | `activity_count, entity_count` | `activity_distribution.py` |
| `derived_summary.csv` | domain, graph, shards, Gini, top-k, P50/P99, … | `derive_metrics.py` |
| `derived_js.csv` | domain, graph, shard_a, shard_b, js_divergence | `derive_metrics.py` |

Figures (`figures/`): `js_divergence_heatmap.png`, `ccdf_users.png`,
`ccdf_contracts.png`, `load_vs_latency.png`.

> The cross-shard ratio (`crossshard_interaction.sql`) is charted directly from
> its query output and has no dedicated script.
