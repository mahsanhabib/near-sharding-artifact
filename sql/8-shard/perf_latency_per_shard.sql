-- ========================================================================
-- NEAR Sharding Measurement Study — BigQuery SQL (performance / scalability)
-- Paper: "From Topology to Performance ... NEAR Sharded Blockchain" (IEEE SMC 2026)
-- Authors: Md. Ahsan Habib, Lu Peng (Tulane University)
-- ------------------------------------------------------------------------
-- Query    : Per-shard, per-epoch execution latency
-- Metric   : transaction execution time = final receipt exec ts - tx submit ts
-- Shard era: 8-shard   (paper canonical window: 2025-03-17 – 2025-08-17)
-- Window   : query filters block_date 2025-03-19 – 2025-08-17   [differs from canonical — align WHERE dates to reproduce the paper exactly]
-- Tables   : blocks, execution_outcomes, receipt_origin_transaction, transactions
-- Source   : 0 Previous/8 Shard (19 Mar 2025 - 17 Aug 2025)/txLatency.csv
-- Engine   : Google BigQuery (GoogleSQL / standard SQL)
-- ========================================================================

FROM
    `bigquery-public-data.crypto_near_mainnet_us.transactions` AS tx
  JOIN
    `bigquery-public-data.crypto_near_mainnet_us.blocks` AS b
      ON tx.block_hash = b.block_hash
  WHERE
    b.block_date >= '2025-03-19'
    AND b.block_date <= '2025-08-17'
),

tx_final_execution AS (
  -- Step 2: Final receipt execution timestamp
  SELECT
    r.originated_from_transaction_hash AS transaction_hash,
    MAX(TIMESTAMP_MICROS(DIV(e.block_timestamp, 1000))) AS final_exec_ts
  FROM
    `bigquery-public-data.crypto_near_mainnet_us.execution_outcomes` AS e
  JOIN
    `bigquery-public-data.crypto_near_mainnet_us.receipt_origin_transaction` AS r
      ON e.receipt_id = r.receipt_id
  WHERE
    e.block_date >= '2025-03-19'
    AND e.block_date <= '2025-08-17'
  GROUP BY
    r.originated_from_transaction_hash
)

-- Step 3: Shard-wise latency statistics
SELECT
  t.epoch_index,
  t.rx_shard,

  AVG(TIMESTAMP_DIFF(e.final_exec_ts, t.tx_ts, SECOND)) AS avg_latency_sec,

  APPROX_QUANTILES(TIMESTAMP_DIFF(e.final_exec_ts, t.tx_ts, SECOND), 100)[OFFSET(50)] AS p50_latency_sec,
  APPROX_QUANTILES(TIMESTAMP_DIFF(e.final_exec_ts, t.tx_ts, SECOND), 100)[OFFSET(80)] AS p80_latency_sec,
  APPROX_QUANTILES(TIMESTAMP_DIFF(e.final_exec_ts, t.tx_ts, SECOND), 100)[OFFSET(90)] AS p90_latency_sec,
  APPROX_QUANTILES(TIMESTAMP_DIFF(e.final_exec_ts, t.tx_ts, SECOND), 100)[OFFSET(95)] AS p95_latency_sec,
  APPROX_QUANTILES(TIMESTAMP_DIFF(e.final_exec_ts, t.tx_ts, SECOND), 100)[OFFSET(99)] AS p99_latency_sec

FROM
  tx_base t
JOIN
  tx_final_execution e
    ON t.transaction_hash = e.transaction_hash
WHERE
  TIMESTAMP_DIFF(e.final_exec_ts, t.tx_ts, SECOND) >= 0
GROUP BY
  t.epoch_index, t.rx_shard
ORDER BY
  t.epoch_index, t.rx_shard;
