# SQL queries

Every query runs on the public NEAR dataset on Google BigQuery:
`bigquery-public-data.crypto_near_mainnet_us.transaction_actions`.
Files are grouped by **shard era** (folders) and named by **graph** and **metric**.

## Shard eras

| Shard config | Date range |
|---|---|
| `4-shard/` | 17 Nov 2021 – 11 Mar 2024 |
| `6-shard/` | 12 Mar 2024 – 16 Mar 2025 |
| `8-shard/` | 17 Mar 2025 – 17 Aug 2025 |
| `9-shard/` | 18 Aug 2025 – 31 Dec 2025 |

## What each query produces

| Query family | Graph | File | 4 | 6 | 8 | 9 |
|---|---|---|:--:|:--:|:--:|:--:|
| Transaction-type breakdown | VFG | `graph_VFG_tx_types.sql` | ✓ | ✓ | ✓ | ✓ |
| Transaction-type breakdown | CIG | `graph_CIG_tx_types.sql` | ✓ | ✓ | ✓ | ✓ |
| Transaction-type breakdown | ACG | `graph_ACG_tx_types.sql` | ✓ | ✓ | ✓ | ✓ |
| System throughput (TPS) | — | `throughput_system_tps.sql` | ✓ | ✓ | ✓ | ✓ |
| Hot contracts (all actions) | — | `hot_contract_all_actions.sql` | ✓ | ✓ | ✓ | ✓ |
| Hot contracts | VFG | `hot_contract_VFG.sql` | ✓ | ✓ | ✓ | ✓ |
| Hot contracts | CIG | `hot_contract_CIG.sql` | ✓ | ✓ | ✓ | ✓ |
| Hot contracts | ACG | `hot_contract_ACG.sql` | ✓ | ✓ | ✓ | ✓ |
| Hot users | VFG | `hot_user_VFG.sql` | ✓ | ✓ | ✓ | ✓ |
| Hot users | CIG | `hot_user_CIG.sql` | — | — | ✓ | ✓ |
| Hot users | ACG | `hot_user_ACG.sql` | ✓ | ✓ | ✓ | ✓ |

✓ = query available for that shard era.  Three 4-shard cells were reconstructed by date-substitution from their 9-shard siblings (see the `NOTE` header inside `4-shard/graph_VFG_tx_types.sql`, `4-shard/hot_contract_ACG.sql`, and `4-shard/hot_user_VFG.sql`).  Hot-user CIG was only computed for the 8- and 9-shard eras.

## Graphs

- **VFG** — Value Flow Graph: token flows — TRANSFER, STAKE
- **CIG** — Contract Interaction Graph: contract deploy/use — DEPLOY_*, FUNCTION_CALL, USE_GLOBAL_*
- **ACG** — Account Control Graph: account/key management — CREATE/DELETE_ACCOUNT, ADD/DELETE_KEY, DELEGATE_ACTION


## Performance & scalability queries (RQ1, RQ3)

Extracted from `0 Previous/`. These use additional BigQuery tables (`transactions`, `blocks`, `execution_outcomes`, `receipt_details`, `receipt_origin_transaction`) beyond `transaction_actions`, and embed the per-era shard-partition `CASE` (see `docs/shard-partitioning.md`).

| Metric | File | 4 | 6 | 8 | 9 |
|---|---|:--:|:--:|:--:|:--:|
| Per-shard throughput | `perf_throughput_per_shard.sql` | ✓ | ✓ | ✓ | ✓ |
| Per-shard latency | `perf_latency_per_shard.sql` | ✓ | ✓ | ✓ | ✓ |
| Gas per shard (load) | `perf_gas_per_shard.sql` | ✓ | ✓ | ✓ | ✓ |
| Cross-shard interaction (CTx) | `crossshard_interaction.sql` | ✓ | ✓ | ✓ | ✓ |
| Users per shard | `workload_users_per_shard.sql` | ✓ | ✓ | ✓ | ✓ |
| Contract usage per shard | `workload_contract_usage_per_shard.sql` | ✓ | ✓ | ✓ | ✓ |

> Windows in these files come from an earlier data-collection run and may differ slightly from the paper's canonical era boundaries (shown in each file header). Align the `block_date` filters to reproduce the paper's exact numbers.  `gas` (all eras) and 9-shard `throughput` were spreadsheet-exported — see the `NOTE` header in those files.

Throughput methodology (receipt- vs action-based TPS): `methodology/throughput_receipt_vs_action_tps.sql`.
