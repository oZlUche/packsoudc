# P07-T02 对照表（--table）

样本 × 时长 × 接收者，全部由 P07TrialSun.attempt 真打（日神真实核心规则、真实物品、BattleSim，固定种子 20261216）。白天少打 / 夜里实增按借明账本的落地变化，净差 = 两者之和。

| 样本 | 长度 | 接收者 | 白昼让出 | 夜里取回 | 放过 | 白天少打 | 夜里实增 | 净差 | 达标 | 差距 |
|---|---|---|---|---|---|---|---|---|---|---|
| p_a1 | day | a | 2.0s a 46→40 | — |  | -6 | 0 | -6 | 否 | no_night |
| p_a1 | day | b | 2.0s a 46→40 | — |  | -6 | 0 | -6 | 否 | no_night |
| p_a1 | night | a | 2.0s a 46→40 | 8.0s a 40→46 | 7.0s b | -6 | 6 | 0 | 是 |  |
| p_a1 | night | b | 2.0s a 46→40 | 7.0s b 80→86 |  | -6 | 6 | 0 | 是 |  |
| p_a1 | long | a | 2.0s a 46→40 | 8.0s a 40→46 | 7.0s b | -18 | 18 | 0 | 是 |  |
| p_a1 | long | b | 2.0s a 46→40 | 7.0s b 80→86 | 19.2s a | -18 | 18 | 0 | 是 |  |
| p_even | day | a | 2.6s a 41.4→36 | — |  | -5.4 | 0 | -5.4 | 否 | no_night |
| p_even | day | b | 2.6s a 41.4→36 | — |  | -5.4 | 0 | -5.4 | 否 | no_night |
| p_even | night | a | 2.6s a 41.4→36 | 7.8s a 36→41.4 |  | -5.4 | 5.4 | 0 | 是 |  |
| p_even | night | b | 2.6s a 41.4→36 | 8.4s b 77→82.4 | 7.8s a | -5.4 | 5.4 | 0 | 是 |  |
| p_even | long | a | 2.6s a 41.4→36 | 7.8s a 36→41.4 | 18.9s b | -10.8 | 10.8 | 0 | 是 |  |
| p_even | long | b | 2.6s a 41.4→36 | 8.4s b 77→82.4 | 7.8s a | -10.8 | 10.8 | 0 | 是 |  |
| p_block | day | a | 2.6s a 3.4→0 | — |  | -3.4 | 0 | -3.4 | 否 | no_night |
| p_block | day | b | 2.6s a 3.4→0 | — |  | -3.4 | 0 | -3.4 | 否 | no_night |
| p_block | night | a | 2.6s a 3.4→0 | 7.8s a 0→3.4 |  | -3.4 | 3.4 | 0 | 是 |  |
| p_block | night | b | 2.6s a 3.4→0 | 8.4s b 39→44.4 | 7.8s a | -3.4 | 5.4 | 2 | 是 |  |
| p_block | long | a | 2.6s a 3.4→0 | 7.8s a 0→3.4 | 18.9s b | -6.8 | 6.8 | 0 | 是 |  |
| p_block | long | b | 2.6s a 3.4→0 | 8.4s b 39→44.4 | 7.8s a | -6.8 | 10.8 | 4 | 是 |  |
| p_guard | day | a | 2.6s a 34.4→29 | — |  | -5.4 | 0 | -5.4 | 否 | no_night |
| p_guard | day | b | 2.6s a 34.4→29 | — |  | -5.4 | 0 | -5.4 | 否 | no_night |
| p_guard | night | a | 2.6s a 34.4→29 | 7.8s a 0→0 |  | -5.4 | 0 | -5.4 | 否 | blocked |
| p_guard | night | b | 2.6s a 34.4→29 | 8.4s b 0→0 | 7.8s a | -5.4 | 0 | -5.4 | 否 | blocked |
| p_guard | long | a | 2.6s a 34.4→29 | 7.8s a 0→0 | 18.9s b | -10.8 | 0 | -10.8 | 否 | blocked |
| p_guard | long | b | 2.6s a 34.4→29 | 18.9s b 31.5→36.9 | 7.8s a | -10.8 | 5.4 | -5.4 | 是 |  |
| p_short | day | a | 2.6s a 41.4→36 | — |  | -5.4 | 0 | -5.4 | 否 | no_night |
| p_short | day | b | 2.6s a 41.4→36 | — |  | -5.4 | 0 | -5.4 | 否 | no_night |
| p_short | night | a | 2.6s a 41.4→36 | — |  | -5.4 | 0 | -5.4 | 否 | no_night |
| p_short | night | b | 2.6s a 41.4→36 | — |  | -5.4 | 0 | -5.4 | 否 | no_night |
| p_short | long | a | 2.6s a 41.4→36 | — |  | -5.4 | 0 | -5.4 | 否 | no_night |
| p_short | long | b | 2.6s a 41.4→36 | — |  | -5.4 | 0 | -5.4 | 否 | no_night |
| s_drained | day | a | 2.6s a 41.4→36 | — |  | -5.4 | 0 | -5.4 | 否 | no_night |
| s_drained | night | a | 2.6s a 41.4→36 | — |  | -5.4 | 0 | -5.4 | 否 | not_taken |
| s_drained | long | a | 2.6s a 41.4→36 | — |  | -5.4 | 0 | -5.4 | 否 | not_taken |
