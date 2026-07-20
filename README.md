# NEAR Sharding Measurement Study — Analysis Artifact

Open code artifact for the paper:

> **From Topology to Performance: Workload-Driven Scalability Limits in the NEAR Sharded Blockchain**
> Md. Ahsan Habib and Lu Peng — Tulane University
> *IEEE International Conference on Systems, Man, and Cybernetics (SMC), 2026*

This repository contains the **BigQuery data-extraction queries** and **Python
analysis code** behind every result in the paper. No raw result tables or figures
are shipped — the queries in [`sql/`](sql/) regenerate all inputs from the
**public** NEAR dataset on Google BigQuery, and the scripts in
[`scripts/`](scripts/) derive the reported metrics.

### What reproduces, and how completely

- **SQL — complete.** Every dataset used in the paper (topology, throughput,
  latency, gas, cross-shard, per-shard workload) has an extractable query here.
- **Python — a runnable, CSV-native pipeline.** The scripts consume the query
  output CSVs directly (no Excel/workbook step) and produce the skew metrics
  (Gini, top-k, percentiles), Jensen–Shannon divergence + heatmap, CCDF plots,
  and the load-vs-latency correlation. `scripts/run_demo.sh` runs the whole
  pipeline end-to-end on synthetic data so you can verify it before plugging in
  real query output.
- **Cross-shard ratio** is charted directly from `crossshard_interaction.sql`
  output (no dedicated script).
- **Remaining caveat:** the performance queries carry **date windows from an
  earlier data-collection run** that should be aligned to the paper's canonical
  era boundaries (each file header shows both windows).

## Coverage map — paper result → artifact

| Paper result (figure / table) | Reproduce with |
|---|---|
| Network & per-shard **throughput / latency** (Fig 1) | `sql/<era>/perf_throughput_per_shard.sql`, `perf_latency_per_shard.sql` |
| **Flow distribution** U2U/U2C/C2U/C2C (Tabs II, IV, VI) | `sql/<era>/graph_{VFG,CIG,ACG}_tx_types.sql` |
| **Degree/activity tables** — Gini, top-1%, P50/P99 (Tabs III, V, VII…) | `sql/<era>/hot_{user,contract}_*.sql` → `scripts/activity_distribution.py` → `scripts/derive_metrics.py` |
| **Activity-distribution figures** (Figs 2, 4, 5) | `sql/<era>/hot_*` → `scripts/activity_distribution.py` |
| **JS divergence** (Fig 8 + heatmap) | `scripts/derive_metrics.py` (JS) + `scripts/heatmap.py` |
| **Shard load & Load-vs-Latency**, r=0.51 (Fig 9b) | `sql/<era>/perf_gas_per_shard.sql` + `perf_throughput_per_shard.sql` → `scripts/load_latency_correlation.py` |
| **Cross-shard action ratio** 0.57→0.79 (Fig 9a) | `sql/<era>/crossshard_interaction.sql` |
| **Receipts & observation window** (Fig 1a) | per-epoch counts from `perf_throughput_per_shard.sql` |
| **Shard partitioning / epoch indexing** (method) | [`docs/shard-partitioning.md`](docs/shard-partitioning.md) (also embedded in the per-shard queries) |

## The two axes of the study

**Activity graphs** — three complementary views of on-chain behavior:

| Graph | Name | Captures | NEAR action kinds |
|---|---|---|---|
| **VFG** | Value Flow Graph | economic activity | `TRANSFER`, `STAKE` |
| **CIG** | Contract Interaction Graph | contract deployment & execution | `DEPLOY_CONTRACT`, `FUNCTION_CALL`, `USE_GLOBAL_CONTRACT*`, `DEPLOY_GLOBAL_CONTRACT*` |
| **ACG** | Account Control Graph | account & key management | `CREATE_ACCOUNT`, `DELETE_ACCOUNT`, `ADD_KEY`, `DELETE_KEY`, `DELEGATE_ACTION` |

**Shard eras** — the mainnet's shard-count expansions:

| Config | Date range |
|---|---|
| 4-shard | 17 Nov 2021 – 11 Mar 2024 |
| 6-shard | 12 Mar 2024 – 16 Mar 2025 |
| 8-shard | 17 Mar 2025 – 17 Aug 2025 |
| 9-shard | 18 Aug 2025 – 31 Dec 2025 |

Shard IDs and split boundaries: [`docs/shard-configurations.md`](docs/shard-configurations.md).
Account→shard partitioning `CASE` and epoch formula: [`docs/shard-partitioning.md`](docs/shard-partitioning.md).

## Repository layout

```
sql/                       BigQuery queries, one folder per shard era
  <N>-shard/
    graph_{VFG,CIG,ACG}_tx_types.sql   U2U / U2C / C2U / C2C breakdown per graph
    hot_contract_all_actions.sql       most-used contracts (all action kinds)
    hot_{contract,user}_{VFG,CIG,ACG}.sql   most-active contracts/users per graph
    perf_throughput_per_shard.sql      per-shard, per-epoch throughput
    perf_latency_per_shard.sql         per-shard, per-epoch execution latency
    perf_gas_per_shard.sql             gas (TGas) per shard — service demand
    crossshard_interaction.sql         source→target shard receipt matrix (CTx)
    workload_users_per_shard.sql       users per shard
    workload_contract_usage_per_shard.sql   contract-invocation count per shard
  methodology/
    throughput_receipt_vs_action_tps.sql    receipt- vs action-based TPS
  README.md                index matrix: which query exists for which (era × metric)
scripts/                   Python analysis — CSV-native, no Excel
  activity_distribution.py hot_* tables -> activity_count->entity_count distributions
  derive_metrics.py        distributions -> derived_summary.csv + derived_js.csv
  heatmap.py               derived_js.csv -> JS-divergence heatmap (no hard-coded values)
  plot_ccdf.py             distributions -> CCDF plots
  load_latency_correlation.py   per-shard throughput/gas/latency -> load-vs-latency (Pearson r)
  make_example_data.py     synthetic inputs to demo the pipeline (NOT real results)
  run_demo.sh              end-to-end demo on synthetic data
data/
  README.md                input/output CSV contract (filenames + columns)
docs/
  shard-configurations.md  era date ranges, shard IDs, split boundaries
  shard-partitioning.md    account→shard CASE boundaries + epoch formula
LICENSE                    MIT
requirements.txt           pandas, numpy, matplotlib, scipy
```

Full per-era × per-metric cross-reference: [`sql/README.md`](sql/README.md).

## BigQuery tables used

All queries run against the public `bigquery-public-data.crypto_near_mainnet_us`
dataset. Topology queries use `transaction_actions`; the performance/scalability
queries additionally use `transactions`, `blocks`, `execution_outcomes`,
`receipt_details`, and `receipt_origin_transaction`.

## Reproducing the results

1. **Extract data (BigQuery).** Run the `.sql` files against
   `bigquery-public-data.crypto_near_mainnet_us`. You only need a Google Cloud
   project with BigQuery enabled — the dataset is public. Export each result to CSV.

2. **Set up Python.**
   ```bash
   python -m venv .venv && source .venv/bin/activate
   pip install -r requirements.txt
   ```

3. **Run the pipeline.** Save each query's CSV into `data/` using the names in
   [`data/README.md`](data/README.md), then:
   ```bash
   python scripts/activity_distribution.py --data-dir data
   python scripts/derive_metrics.py        --data-dir data      # derived_summary.csv, derived_js.csv
   python scripts/heatmap.py               --data-dir data --fig-dir figures
   python scripts/plot_ccdf.py             --data-dir data --fig-dir figures
   python scripts/load_latency_correlation.py --data-dir data --fig-dir figures
   ```

**Try it now (no BigQuery needed).** `bash scripts/run_demo.sh` generates
synthetic inputs and runs the entire pipeline, writing metrics and figures — a
quick way to confirm everything works before you plug in real query output.

### Reproduction caveats (read before running)

- **Performance-query date windows.** The `perf_*` and `crossshard_*` queries were
  captured in an earlier run; their `block_date` filters can differ from the
  paper's canonical era boundaries by a few days (each file header shows both).
  Align the dates to the canonical window to match the paper's exact numbers.
- **Two spreadsheet-exported queries** (`perf_gas_per_shard.sql` all eras, 9-shard
  `perf_throughput_per_shard.sql`) had SELECT-list commas re-inserted
  automatically — flagged with a `NOTE` header; give them a quick read.
- **Reconstructed topology queries.** Three 4-shard files carry a `NOTE:`
  header (`graph_VFG_tx_types.sql`, `hot_contract_ACG.sql`, `hot_user_VFG.sql`),
  reconstructed from their 9-shard siblings by date substitution.

## Scripts

All scripts are CSV-native and take `--data-dir` / `--fig-dir`.

- **`activity_distribution.py`** — rolls the raw `hot_user` / `hot_contract`
  tables into `activity_count → entity_count` distributions (batch mode).
- **`derive_metrics.py`** — for each distribution computes skew metrics (mean,
  median, P90/P95/P99/P99.9, P99/P50, tail mean, **Gini**, top-1/5/10 % shares,
  normalized entropy) → `derived_summary.csv`, and pairwise **Jensen–Shannon
  divergence** across the 4/6/8/9 configs → `derived_js.csv`.
- **`heatmap.py`** — reads `derived_js.csv` and renders the two-panel (Users vs
  Contracts) JS-divergence heatmap. **No hard-coded values.**
- **`plot_ccdf.py`** — CCDF (log-log) of the activity distributions, four eras
  overlaid per graph. (Replaces the old Excel-formula `update_CCDF.py`.)
- **`load_latency_correlation.py`** — joins per-shard throughput/gas/latency,
  computes load = throughput × gas, and reports the **Pearson correlation** with
  latency plus a scatter plot.
- **`make_example_data.py`** / **`run_demo.sh`** — synthetic data + one-command
  end-to-end demo (the synthetic numbers are not the paper's results).

## Citing this artifact

```bibtex
@inproceedings{habib2026near,
  author    = {Habib, Md. Ahsan and Peng, Lu},
  title     = {From Topology to Performance: Workload-Driven Scalability
               Limits in the {NEAR} Sharded Blockchain},
  booktitle = {IEEE International Conference on Systems, Man, and Cybernetics (SMC)},
  year      = {2026}
}
```

## License

Code is released under the [MIT License](LICENSE). The underlying data is NEAR
mainnet activity, publicly available on Google BigQuery
(`bigquery-public-data.crypto_near_mainnet_us`).
