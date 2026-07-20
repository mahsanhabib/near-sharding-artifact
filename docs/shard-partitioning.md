# Shard partitioning & epoch indexing

The per-shard analysis maps every account to a shard using an ordered-boundary
`CASE` on `receiver_account_id` (the executing account). Each era has its own
boundary set, embedded in the throughput / latency / cross-shard queries.

**Epoch index:** `FLOOR((block_height - 9820210) / 43200)` (genesis height 9820210, 43200 blocks per epoch).

## Account → shard boundaries by era

For a given account id `a`, assign the first shard whose boundary `a <` holds (top to bottom); otherwise the `ELSE` shard.

### 4-shard
| condition | shard |
|---|---|
| `receiver_account_id < 'aurora'` | 0 |
| `receiver_account_id < 'aurora-0'` | 1 |
| `receiver_account_id < 'kkuuue2akv_1630967379.near'` | 2 |
| else | 3 |

### 6-shard
| condition | shard |
|---|---|
| `receiver_account_id < 'aurora'` | 0 |
| `receiver_account_id < 'aurora-0'` | 1 |
| `receiver_account_id < 'game.hot.tg'` | 2 |
| `receiver_account_id < 'kkuuue2akv_1630967379.near'` | 3 |
| `receiver_account_id < 'tge-lockup.sweat'` | 4 |
| else | 5 |

### 8-shard
| condition | shard |
|---|---|
| `receiver_account_id < 'aurora'` | 0 |
| `receiver_account_id < 'aurora-0'` | 1 |
| `receiver_account_id < 'earn.kaiching'` | 8 |
| `receiver_account_id < 'game.hot.tg'` | 9 |
| `receiver_account_id < 'game.hot.tg-0'` | 6 |
| `receiver_account_id < 'kkuuue2akv_1630967379.near'` | 7 |
| `receiver_account_id < 'tge-lockup.sweat'` | 4 |
| else | 5 |

### 9-shard
| condition | shard |
|---|---|
| `receiver_account_id < '650'` | 10 |
| `receiver_account_id < 'aurora'` | 11 |
| `receiver_account_id < 'aurora-0'` | 1 |
| `receiver_account_id < 'earn.kaiching'` | 8 |
| `receiver_account_id < 'game.hot.tg'` | 9 |
| `receiver_account_id < 'game.hot.tg-0'` | 6 |
| `receiver_account_id < 'kkuuue2akv_1630967379.near'` | 7 |
| `receiver_account_id < 'tge-lockup.sweat'` | 4 |
| else | 5 |

