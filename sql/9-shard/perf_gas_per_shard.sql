-- ========================================================================
-- NEAR Sharding Measurement Study — BigQuery SQL (performance / scalability)
-- Paper: "From Topology to Performance ... NEAR Sharded Blockchain" (IEEE SMC 2026)
-- Authors: Md. Ahsan Habib, Lu Peng (Tulane University)
-- ------------------------------------------------------------------------
-- Query    : Gas burnt per shard (service demand proxy)
-- Metric   : TGas per execution; feeds shard load = throughput x gas
-- Shard era: 9-shard   (paper canonical window: 2025-08-18 – 2025-12-31)
-- Window   : query filters block_date 2025-08-18 – 2025-12-09   [differs from canonical — align WHERE dates to reproduce the paper exactly]
-- Tables   : execution_outcomes
-- Source   : 0 Previous/9 Shard (18 Aug 2025 - 31 Dec 2025)/gasUsagePerReceipt (Task).csv
-- Engine   : Google BigQuery (GoogleSQL / standard SQL)
-- ------------------------------------------------------------------------
-- NOTE: Exported through a spreadsheet; blank padding was removed and
-- NOTE: SELECT-list commas were re-inserted automatically. Logic, tables,
-- NOTE: shard boundaries and dates are intact — give it a quick read before
-- NOTE: running (the comma re-insertion is heuristic).
-- ========================================================================

WITH shard_stats AS (
  SELECT
    -- The real shard_id where the work was done
    shard_id,
    -- Sum the gas and convert to TeraGas (TGas)
    SUM(gas_burnt) / 1e12 AS total_tgas_burnt,
    -- Count the number of executions (transactions + receipts) using the receipt_id
    COUNT(receipt_id) AS execution_count
  FROM
    `bigquery-public-data.crypto_near_mainnet_us.execution_outcomes`
  WHERE
    -- Use the correct 8-shard period dates
    block_date >= '2025-08-18' and block_date <= '2025-12-09'
  GROUP BY
    shard_id
)

SELECT
  shard_id,
  execution_count,
  total_tgas_burnt,
  -- This is the true average complexity (gas per execution) on each shard
  SAFE_DIVIDE(total_tgas_burnt, execution_count) AS avg_tgas_per_execution
FROM
  shard_stats
ORDER BY
  -- Order by the most computationally complex shard first
  avg_tgas_per_execution DESC;
