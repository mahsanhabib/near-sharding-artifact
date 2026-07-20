-- ======================================================================
-- NEAR Sharding Measurement Study — BigQuery SQL
-- Paper: "From Topology to Performance: Workload-Driven Scalability
--         Limits in the NEAR Sharded Blockchain" (IEEE SMC 2026)
-- Authors: Md. Ahsan Habib, Lu Peng (Tulane University)
-- ----------------------------------------------------------------------
-- Query    : System throughput (transactions per second)
-- Graph    : —  (system-level, not graph-specific)
-- Shard era: 9-shard   (18 Aug 2025 – 31 Dec 2025)
-- Source   : bigquery-public-data.crypto_near_mainnet_us.transaction_actions
-- Engine   : Google BigQuery (GoogleSQL / standard SQL)
-- ======================================================================

SELECT
  '9 shards' AS shard_config,
  SAFE_DIVIDE(
    COUNT(*),
    TIMESTAMP_DIFF(
      MAX(block_timestamp_utc),
      MIN(block_timestamp_utc),
      SECOND
    )
  ) AS total_system_tps
FROM `bigquery-public-data.crypto_near_mainnet_us.transaction_actions`
WHERE block_date >= '2025-08-18'
  AND block_date <= '2025-12-31';
