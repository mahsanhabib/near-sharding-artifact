-- ========================================================================
-- NEAR Sharding Measurement Study — BigQuery SQL (performance / scalability)
-- Paper: "From Topology to Performance ... NEAR Sharded Blockchain" (IEEE SMC 2026)
-- Authors: Md. Ahsan Habib, Lu Peng (Tulane University)
-- ------------------------------------------------------------------------
-- Query    : Contract usage per shard
-- Metric   : contract-invocation count per shard
-- Shard era: 8-shard   (paper canonical window: 2025-03-17 – 2025-08-17)
-- Window   : query filters block_date 2025-03-19 – 2025-08-17   [differs from canonical — align WHERE dates to reproduce the paper exactly]
-- Tables   : transaction_actions
-- Source   : 0 Previous/8 Shard (19 Mar 2025 - 17 Aug 2025)/contractUsageCountPerShard.csv
-- Engine   : Google BigQuery (GoogleSQL / standard SQL)
-- ========================================================================

WITH deployed_contracts AS (
  SELECT DISTINCT
    receiver_account_id AS contract_id
  FROM `bigquery-public-data.crypto_near_mainnet_us.transaction_actions`
  WHERE action_kind IN (
    'DEPLOY_CONTRACT',
    'USE_GLOBAL_CONTRACT*'
  )
)

SELECT
  CASE
    WHEN ta.receiver_account_id < 'aurora' THEN 0
    WHEN ta.receiver_account_id >= 'aurora'
         AND ta.receiver_account_id < 'aurora-0' THEN 1
    WHEN ta.receiver_account_id >= 'aurora-0'
         AND ta.receiver_account_id < 'earn.kaiching' THEN 8
    WHEN ta.receiver_account_id >= 'earn.kaiching'
         AND ta.receiver_account_id < 'game.hot.tg' THEN 9
    WHEN ta.receiver_account_id >= 'game.hot.tg'
         AND ta.receiver_account_id < 'game.hot.tg-0' THEN 6
    WHEN ta.receiver_account_id >= 'game.hot.tg-0'
         AND ta.receiver_account_id < 'kkuuue2akv_1630967379.near' THEN 7
    WHEN ta.receiver_account_id >= 'kkuuue2akv_1630967379.near'
         AND ta.receiver_account_id < 'tge-lockup.sweat' THEN 4
    ELSE 5
  END AS shard_id,

  -- number of unique deployed contracts used
  COUNT(DISTINCT ta.receiver_account_id) AS distinct_contract_count,

  -- total number of interactions with those contracts
  COUNT(*) AS usage_count

FROM `bigquery-public-data.crypto_near_mainnet_us.transaction_actions` ta
WHERE ta.action_kind IN (
      'FUNCTION_CALL',
      'USE_GLOBAL_CONTRACT',
      'USE_GLOBAL_CONTRACT_BY_ACCOUNT_ID'
    )
  AND ta.receiver_account_id IS NOT NULL
  AND ta.receiver_account_id IN (
    SELECT contract_id FROM deployed_contracts
  )
  AND ta.block_date >= '2025-03-19'
  AND ta.block_date <= '2025-08-17'

GROUP BY shard_id
ORDER BY shard_id;
