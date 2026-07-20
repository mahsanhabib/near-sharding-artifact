-- ========================================================================
-- NEAR Sharding Measurement Study — BigQuery SQL (performance / scalability)
-- Paper: "From Topology to Performance ... NEAR Sharded Blockchain" (IEEE SMC 2026)
-- Authors: Md. Ahsan Habib, Lu Peng (Tulane University)
-- ------------------------------------------------------------------------
-- Query    : Cross-shard interaction matrix (CTx)
-- Metric   : source_shard x target_shard receipt counts; cross-shard action ratio
-- Shard era: 6-shard   (paper canonical window: 2024-03-12 – 2025-03-16)
-- Window   : query filters block_date 2024-03-22 – 2025-03-16   [differs from canonical — align WHERE dates to reproduce the paper exactly]
-- Tables   : receipt_details
-- Source   : 0 Previous/6 Shard (21 Mar 2024 - 16 Mar 2025)/shardToShardInteraction.csv
-- Engine   : Google BigQuery (GoogleSQL / standard SQL)
-- ========================================================================

-- Target shard: receiver (executing account)
    CASE
      WHEN receiver_account_id < 'aurora' THEN 0
      WHEN receiver_account_id >= 'aurora' AND receiver_account_id < 'aurora-0' THEN 1
      WHEN receiver_account_id >= 'aurora-0' AND receiver_account_id < 'game.hot.tg' THEN 2
      WHEN receiver_account_id >= 'game.hot.tg' AND receiver_account_id < 'kkuuue2akv_1630967379.near' THEN 3
      WHEN receiver_account_id >= 'kkuuue2akv_1630967379.near' AND receiver_account_id < 'tge-lockup.sweat' THEN 4
      ELSE 5
    END AS target_shard
  FROM
    `bigquery-public-data.crypto_near_mainnet_us.receipt_details`
  WHERE
    block_date >= '2024-03-22' AND block_date <= '2025-03-16'
)

SELECT
  source_shard,
  target_shard,
  COUNT(*) AS interaction_count
FROM
  receipt_shards
GROUP BY
  source_shard,
  target_shard
ORDER BY
  source_shard,
  target_shard;
