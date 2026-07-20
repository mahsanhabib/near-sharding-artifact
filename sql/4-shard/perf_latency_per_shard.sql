-- ========================================================================
-- NEAR Sharding Measurement Study — BigQuery SQL (performance / scalability)
-- Paper: "From Topology to Performance ... NEAR Sharded Blockchain" (IEEE SMC 2026)
-- Authors: Md. Ahsan Habib, Lu Peng (Tulane University)
-- ------------------------------------------------------------------------
-- Query    : Per-shard, per-epoch execution latency
-- Metric   : transaction execution time = final receipt exec ts - tx submit ts
-- Shard era: 4-shard   (paper canonical window: 2021-11-17 – 2024-03-11)
-- Window   : query filters block_date 2021-11-16 – 2024-03-12   [differs from canonical — align WHERE dates to reproduce the paper exactly]
-- Tables   : blocks, execution_outcomes, receipt_origin_transaction, transactions
-- Source   : 0 Previous/4 Shard (17 Nov 2021 - 11 Mar 2024)/txLatency.csv
-- Engine   : Google BigQuery (GoogleSQL / standard SQL)
-- ========================================================================

WITH tx_base AS (
  -- Step 1: Get the starting information for each transaction. (No changes here)
  SELECT
    tx.transaction_hash,
    TIMESTAMP_MICROS(DIV(tx.block_timestamp, 1000)) AS tx_ts,
    FLOOR((b.block_height - 9820210) / 43200) AS epoch_index,
    CASE
      WHEN tx.receiver_account_id < 'aurora' THEN 0
      WHEN tx.receiver_account_id < 'aurora-0' THEN 1
      WHEN tx.receiver_account_id < 'kkuuue2akv_1630967379.near' THEN 2
      ELSE 3
    END AS shard_id
  FROM
    `bigquery-public-data.crypto_near_mainnet_us.transactions` tx
  JOIN
    `bigquery-public-data.crypto_near_mainnet_us.blocks` b
    ON tx.block_hash = b.block_hash
  WHERE
    b.block_date BETWEEN '2021-11-16' AND '2024-03-11'
),

tx_final_execution AS (
  -- Step 2: Find the timestamp of the FINAL execution outcome for each transaction. (No changes here)
  SELECT
    r.originated_from_transaction_hash AS transaction_hash,
    MAX(TIMESTAMP_MICROS(DIV(e.block_timestamp, 1000))) AS final_exec_ts
  FROM
    `bigquery-public-data.crypto_near_mainnet_us.execution_outcomes` AS e
  JOIN
    `bigquery-public-data.crypto_near_mainnet_us.receipt_origin_transaction` AS r
  ON
    e.receipt_id = r.receipt_id
  WHERE
    e.block_date BETWEEN '2021-11-16' AND '2024-03-12'
  GROUP BY
    r.originated_from_transaction_hash
)

-- Step 3: Join and calculate a wider range of latency statistics.
SELECT
  t.epoch_index,
  t.shard_id,
  AVG(TIMESTAMP_DIFF(e.final_exec_ts, t.tx_ts, SECOND)) AS avg_latency_sec,

  -- ==================== NEW METRICS ADDED HERE ====================
  -- The APPROX_QUANTILES function returns an array of values for each percentile.
  -- We select the specific percentile we want using [OFFSET(...)].

  -- p50 (Median): The "typical" experience. 50% of txs were faster than this.
  APPROX_QUANTILES(TIMESTAMP_DIFF(e.final_exec_ts, t.tx_ts, SECOND), 100)[OFFSET(50)] AS p50_median_latency_sec,

  -- p80: 80% of txs were faster than this value.
  APPROX_QUANTILES(TIMESTAMP_DIFF(e.final_exec_ts, t.tx_ts, SECOND), 100)[OFFSET(80)] AS p80_latency_sec,

  -- p90: 90% of txs were faster than this value.
  APPROX_QUANTILES(TIMESTAMP_DIFF(e.final_exec_ts, t.tx_ts, SECOND), 100)[OFFSET(90)] AS p90_latency_sec,

  -- p95: The "reasonably worst-case" experience for the vast majority.
  APPROX_QUANTILES(TIMESTAMP_DIFF(e.final_exec_ts, t.tx_ts, SECOND), 100)[OFFSET(95)] AS p95_latency_sec,

  -- p99: The experience of all but the absolute slowest 1% of transactions.
  APPROX_QUANTILES(TIMESTAMP_DIFF(e.final_exec_ts, t.tx_ts, SECOND), 100)[OFFSET(99)] AS p99_latency_sec
  -- ================================================================

FROM
  tx_base t
JOIN
  tx_final_execution e
    ON t.transaction_hash = e.transaction_hash
WHERE TIMESTAMP_DIFF(e.final_exec_ts, t.tx_ts, SECOND) >= 0
GROUP BY
  t.epoch_index, t.shard_id
ORDER BY
  t.epoch_index, t.shard_id;
