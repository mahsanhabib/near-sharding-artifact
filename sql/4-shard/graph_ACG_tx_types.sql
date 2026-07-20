-- ======================================================================
-- NEAR Sharding Measurement Study — BigQuery SQL
-- Paper: "From Topology to Performance: Workload-Driven Scalability
--         Limits in the NEAR Sharded Blockchain" (IEEE SMC 2026)
-- Authors: Md. Ahsan Habib, Lu Peng (Tulane University)
-- ----------------------------------------------------------------------
-- Query    : Transaction-type breakdown (U2U / U2C / C2U / C2C)
-- Graph    : ACG  (Account Control Graph: account/key management — CREATE/DELETE_ACCOUNT, ADD/DELETE_KEY, DELEGATE_ACTION)
-- Shard era: 4-shard   (17 Nov 2021 – 11 Mar 2024)
-- Source   : bigquery-public-data.crypto_near_mainnet_us.transaction_actions
-- Engine   : Google BigQuery (GoogleSQL / standard SQL)
-- ======================================================================

-- Step 1: Identify all contract accounts (including deployed contracts)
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

-- Step 2: Identify all user accounts (any account NOT a contract)
user_accounts AS (
  SELECT DISTINCT account_id
  FROM (
    SELECT signer_account_id AS account_id
    FROM `bigquery-public-data.crypto_near_mainnet_us.transaction_actions`
    WHERE signer_account_id IS NOT NULL
      AND block_date <= '2024-03-11'
    UNION ALL
    SELECT receiver_account_id AS account_id
    FROM `bigquery-public-data.crypto_near_mainnet_us.transaction_actions`
    WHERE receiver_account_id IS NOT NULL
      AND block_date <= '2024-03-11'
  )
  WHERE account_id NOT IN (SELECT account_id FROM contract_accounts)
),

-- Step 3: Classify transactions
tx_classification AS (
  SELECT
    CASE
      WHEN ta.signer_account_id IN (SELECT account_id FROM user_accounts)
           AND ta.receiver_account_id IN (SELECT account_id FROM contract_accounts) THEN 'U2C'
      WHEN ta.signer_account_id IN (SELECT account_id FROM contract_accounts)
           AND ta.receiver_account_id IN (SELECT account_id FROM user_accounts) THEN 'C2U'
      WHEN ta.signer_account_id IN (SELECT account_id FROM contract_accounts)
           AND ta.receiver_account_id IN (SELECT account_id FROM contract_accounts) THEN 'C2C'
      WHEN ta.signer_account_id IN (SELECT account_id FROM user_accounts)
           AND ta.receiver_account_id IN (SELECT account_id FROM user_accounts) THEN 'U2U'
      ELSE 'OTHER' -- for safety
    END AS tx_type
  FROM `bigquery-public-data.crypto_near_mainnet_us.transaction_actions` ta
  WHERE block_date >= '2021-11-17' and block_date <= '2024-03-11'
    AND action_kind IN (
      'ADD_KEY',
      'CREATE_ACCOUNT',
      'DELETE_ACCOUNT',
      'DELETE_KEY',
      'DELEGATE_ACTION'
    )
)

-- Step 4: Count transactions per category
SELECT
  tx_type,
  COUNT(*) AS total_tx
FROM tx_classification
GROUP BY tx_type
ORDER BY total_tx DESC;
