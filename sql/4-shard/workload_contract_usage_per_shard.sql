-- ========================================================================
-- NEAR Sharding Measurement Study — BigQuery SQL (performance / scalability)
-- Paper: "From Topology to Performance ... NEAR Sharded Blockchain" (IEEE SMC 2026)
-- Authors: Md. Ahsan Habib, Lu Peng (Tulane University)
-- ------------------------------------------------------------------------
-- Query    : Contract usage per shard
-- Metric   : contract-invocation count per shard
-- Shard era: 4-shard   (paper canonical window: 2021-11-17 – 2024-03-11)
-- Window   : query filters block_date 2021-11-16 – 2024-03-11   [differs from canonical — align WHERE dates to reproduce the paper exactly]
-- Tables   : transaction_actions
-- Source   : 0 Previous/4 Shard (17 Nov 2021 - 11 Mar 2024)/contractUsageCountPerShard.csv
-- Engine   : Google BigQuery (GoogleSQL / standard SQL)
-- ========================================================================

WITH deployed_contracts AS (
  SELECT DISTINCT
    receiver_account_id AS contract_id
  FROM `bigquery-public-data.crypto_near_mainnet_us.transaction_actions`
  WHERE action_kind IN ('DEPLOY_CONTRACT', 'DEPLOY_CONTRACT_BY_ACCOUNT_ID')
)

SELECT
  CASE
    WHEN ta.receiver_account_id < 'aurora' THEN 0
    WHEN ta.receiver_account_id >= 'aurora'
         AND ta.receiver_account_id < 'aurora-0' THEN 1
    WHEN ta.receiver_account_id >= 'aurora-0'
         AND ta.receiver_account_id < 'kkuuue2akv_1630967379.near' THEN 2
    ELSE 3
  END AS shard_id,

  -- distinct deployed contracts used
  COUNT(DISTINCT ta.receiver_account_id) AS distinct_contract_count,

  -- total usage count (interactions)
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
  AND ta.block_date > '2021-11-16'
  AND ta.block_date <= '2024-03-11'

GROUP BY shard_id
ORDER BY shard_id;
