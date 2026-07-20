-- Throughput measurement methodology: the paper reports throughput as
-- receipts/second. These two queries show the receipt-based vs action-based
-- TPS computation over sample windows (Low/Moderate/Heavy load).

-- ===== Receipt-based TPS  (source: 0 Previous/Workload/receiptPerSecond.csv) =====
SELECT 'Low' AS region_label,
       SAFE_DIVIDE(COUNT(*), TIMESTAMP_DIFF(MAX(block_timestamp_utc), MIN(block_timestamp_utc), SECOND)) AS total_system_tps
FROM `bigquery-public-data.crypto_near_mainnet_us.receipt_details`
WHERE block_date BETWEEN '2023-12-26' AND '2024-01-01'

UNION ALL

SELECT 'Moderate',
       SAFE_DIVIDE(COUNT(*), TIMESTAMP_DIFF(MAX(block_timestamp_utc), MIN(block_timestamp_utc), SECOND))
FROM `bigquery-public-data.crypto_near_mainnet_us.receipt_details`
WHERE block_date BETWEEN '2025-03-12' AND '2025-03-18'

UNION ALL

SELECT 'Heavy',
       SAFE_DIVIDE(COUNT(*), TIMESTAMP_DIFF(MAX(block_timestamp_utc), MIN(block_timestamp_utc), SECOND))
FROM `bigquery-public-data.crypto_near_mainnet_us.receipt_details`
WHERE block_date BETWEEN '2024-03-31' AND '2024-04-06'

ORDER BY
  CASE region_label
    WHEN 'Low' THEN 1
    WHEN 'Moderate' THEN 2
    WHEN 'Heavy' THEN 3
  END;

-- ===== Action-based TPS  (source: 0 Previous/Workload/actionPerSecond.csv) =====
SELECT 'Low' AS region_label,
       SAFE_DIVIDE(COUNT(*), TIMESTAMP_DIFF(MAX(block_timestamp_utc), MIN(block_timestamp_utc), SECOND)) AS total_system_tps
FROM `bigquery-public-data.crypto_near_mainnet_us.transaction_actions`
WHERE block_date BETWEEN '2023-12-26' AND '2024-01-01'

UNION ALL

SELECT 'Moderate',
       SAFE_DIVIDE(COUNT(*), TIMESTAMP_DIFF(MAX(block_timestamp_utc), MIN(block_timestamp_utc), SECOND))
FROM `bigquery-public-data.crypto_near_mainnet_us.transaction_actions`
WHERE block_date BETWEEN '2025-03-12' AND '2025-03-18'

UNION ALL

SELECT 'Heavy',
       SAFE_DIVIDE(COUNT(*), TIMESTAMP_DIFF(MAX(block_timestamp_utc), MIN(block_timestamp_utc), SECOND))
FROM `bigquery-public-data.crypto_near_mainnet_us.transaction_actions`
WHERE block_date BETWEEN '2024-03-31' AND '2024-04-06'

ORDER BY
  CASE region_label
    WHEN 'Low' THEN 1
    WHEN 'Moderate' THEN 2
    WHEN 'Heavy' THEN 3
  END;
