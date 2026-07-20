# Shard configurations (eras)

NEAR mainnet has expanded its shard count over time. This study analyzes four
production eras, each a stable shard configuration. **Shard IDs** are the shard
indices present in that era; **segments** are the boundary accounts that define
the split points between shards. Source: NEAR Public Data Lake on Google
BigQuery (`bigquery-public-data.crypto_near_mainnet_us`).

| Era | Shards | Date range | Shard IDs |
|---|---|---|---|
| Pre-sharding | 1 | begin – 16 Nov 2021 | 0 |
| **4-shard** | 4 | 17 Nov 2021 – 11 Mar 2024 | 0, 1, 2, 3 |
| **6-shard** | 6 | 12 Mar 2024 – 16 Mar 2025 | *(not recorded)* |
| **8-shard** | 8 | 17 Mar 2025 – 17 Aug 2025 | 0, 1, 4, 5, 6, 7, 8, 9 |
| **9-shard** | 9 | 18 Aug 2025 – 31 Dec 2025 | 1, 4, 5, 6, 7, 8, 9, 10, 11 |

## Split boundaries (segment accounts)

**4-shard** — segments: `aurora`, `aurora-0`, `kkuuue2akv_1630967379.near`

**8-shard** — segments: `aurora`, `aurora-0`, `earn.kaiching`, `game.hot.tg`,
`game.hot.tg-0`, `kkuuue2akv_1630967379.near`, `tge-lockup.sweat`
→ Previous shard 2 split to form new shards 8 and 9.

**9-shard** — segments: `650`, `aurora`, `aurora-0`, `earn.kaiching`,
`game.hot.tg`, `game.hot.tg-0`, `kkuuue2akv_1630967379.near`, `tge-lockup.sweat`
→ Previous shard 0 split to form new shards 10 and 11.

*(6-shard boundary segments were not recorded in the source notes; the ordered
`CASE` boundaries used by the queries are in [`shard-partitioning.md`](shard-partitioning.md).)*

The recurrence of accounts such as `aurora` and `game.hot.tg` as split
boundaries reflects the workload hubs analyzed in the paper: shards are
repeatedly divided around a small number of dominant "super-hub" accounts.

See [`shard-partitioning.md`](shard-partitioning.md) for the exact account→shard
`CASE` logic and the epoch-index formula used by the per-shard queries.
