-- ======================================================================
-- NEAR Sharding Measurement Study — BigQuery SQL
-- Paper: "From Topology to Performance: Workload-Driven Scalability
--         Limits in the NEAR Sharded Blockchain" (IEEE SMC 2026)
-- Authors: Md. Ahsan Habib, Lu Peng (Tulane University)
-- ----------------------------------------------------------------------
-- Query    : Hot contracts by usage count
-- Graph    : ACG  (Account Control Graph: account/key management — CREATE/DELETE_ACCOUNT, ADD/DELETE_KEY, DELEGATE_ACTION)
-- Shard era: 4-shard   (17 Nov 2021 – 11 Mar 2024)
-- Source   : bigquery-public-data.crypto_near_mainnet_us.transaction_actions
-- Engine   : Google BigQuery (GoogleSQL / standard SQL)
-- ----------------------------------------------------------------------
-- NOTE: Reconstructed from the 9-shard hot-contract ACG query (identical query template) by
-- NOTE: substituting the block_date range for this shard era. The original file
-- NOTE: did not contain a cleanly recoverable query (result-only or CSV-mangled).
-- NOTE: Verify against your BigQuery environment before use.
-- ======================================================================

-- Step 1: Identify all contract accounts
WITH contract_accounts AS (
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

-- Step 2: Collect all actions involving contracts (as callee)
contract_usage AS (
  SELECT receiver_account_id AS contract_id
  FROM `bigquery-public-data.crypto_near_mainnet_us.transaction_actions`
  WHERE receiver_account_id IN (SELECT account_id FROM contract_accounts)
    AND receiver_account_id IS NOT NULL
    AND action_kind IN ('ADD_KEY',
      'CREATE_ACCOUNT',
      'DELETE_ACCOUNT',
      'DELETE_KEY',
      'DELEGATE_ACTION')
    AND block_date >= '2021-11-17' and block_date <= '2024-03-11'
),

-- Step 3: Count total usage per contract
contract_activity AS (
  SELECT
    contract_id,
    COUNT(*) AS usage_count
  FROM contract_usage
  GROUP BY contract_id
)

-- Step 4: Top 100 contracts by activity
SELECT *
FROM contract_activity
ORDER BY usage_count ASC;
