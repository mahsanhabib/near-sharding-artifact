-- ======================================================================
-- NEAR Sharding Measurement Study — BigQuery SQL
-- Paper: "From Topology to Performance: Workload-Driven Scalability
--         Limits in the NEAR Sharded Blockchain" (IEEE SMC 2026)
-- Authors: Md. Ahsan Habib, Lu Peng (Tulane University)
-- ----------------------------------------------------------------------
-- Query    : Hot users by activity count
-- Graph    : ACG  (Account Control Graph: account/key management — CREATE/DELETE_ACCOUNT, ADD/DELETE_KEY, DELEGATE_ACTION)
-- Shard era: 4-shard   (17 Nov 2021 – 11 Mar 2024)
-- Source   : bigquery-public-data.crypto_near_mainnet_us.transaction_actions
-- Engine   : Google BigQuery (GoogleSQL / standard SQL)
-- ======================================================================

-- Step 1: Collect all signer and receiver accounts (from TRANSFER/STAKE only)
WITH all_accounts AS (
  SELECT signer_account_id AS account_id
  FROM `bigquery-public-data.crypto_near_mainnet_us.transaction_actions`
  WHERE signer_account_id IS NOT NULL
    AND action_kind IN ('ADD_KEY',
      'CREATE_ACCOUNT',
      'DELETE_ACCOUNT',
      'DELETE_KEY',
      'DELEGATE_ACTION')
    AND block_date >= '2021-11-17' AND block_date <= '2024-03-11'

  UNION ALL

  SELECT receiver_account_id AS account_id
  FROM `bigquery-public-data.crypto_near_mainnet_us.transaction_actions`
  WHERE receiver_account_id IS NOT NULL
    AND action_kind IN ('ADD_KEY',
      'CREATE_ACCOUNT',
      'DELETE_ACCOUNT',
      'DELETE_KEY',
      'DELEGATE_ACTION')
    AND block_date >= '2021-11-17' AND block_date <= '2024-03-11'
),

-- Step 2: Identify contract accounts (same logic as before)
contract_accounts AS (
  SELECT DISTINCT receiver_account_id AS account_id
  FROM `bigquery-public-data.crypto_near_mainnet_us.transaction_actions`
  WHERE action_kind IN (
      'DEPLOY_CONTRACT',
      'DEPLOY_GLOBAL_CONTRACT_BY_ACCOUNT_ID',
      'DEPLOY_GLOBAL_CONTRACT'
      ) 
    AND receiver_account_id IS NOT NULL
    AND block_date <= '2024-03-11'
),

-- Step 3: Filter user accounts
user_accounts AS (
  SELECT DISTINCT account_id
  FROM all_accounts
  WHERE account_id NOT IN (SELECT account_id FROM contract_accounts)
),

-- Step 4: Count TRANSFER/STAKE activity per user
user_activity AS (
  SELECT
    ta.signer_account_id AS account_id,
    COUNT(*) AS activity_count
  FROM `bigquery-public-data.crypto_near_mainnet_us.transaction_actions` ta
  WHERE ta.action_kind IN ('ADD_KEY',
      'CREATE_ACCOUNT',
      'DELETE_ACCOUNT',
      'DELETE_KEY',
      'DELEGATE_ACTION')
    AND ta.block_date >= '2021-11-17' AND ta.block_date <= '2024-03-11'
    AND ta.signer_account_id IN (SELECT account_id FROM user_accounts)
  GROUP BY ta.signer_account_id
)

-- Step 5: Top 100 users
SELECT *
FROM user_activity
ORDER BY activity_count DESC;
