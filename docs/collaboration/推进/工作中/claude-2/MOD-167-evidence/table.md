# MOD-167 对照表

`godot --headless --path . --script res://tools/mod_167_replay_rotate.gd -- --table`（隔离临时目录，1 号存档位上一局 old_a 两场、2 号存档位 other 一场，新局 new_b；「1 号存档位」列 = 各局可读份数）

| 情形 | 走法 | 这场写成 / 原因 | 1 号存档位 | 2 号存档位 | 待清理 |
|---|---|---|---|---|---|
| 首写失败 | 原顺序 | 写失败 | new_b×0 | other×1 |  |
| 首写失败 | MOD-167 | mod167:write_failed | new_b×0 old_a×2 | other×1 | old_a |
| 无存档位 | MOD-167 | mod167:no_slot | old_a×2 | other×1 |  |
| 开关关着 | MOD-167 | mod167:off | old_a×2 | other×1 |  |
| 取消 | MOD-167 | mod167:cancelled | old_a×2 | other×1 |  |
| 开关重开后首场 | MOD-167 | 001.json | new_b×1 | other×1 |  |
| 第二场 | MOD-167 | 002.json | new_b×2 | other×1 |  |
| 首场写成、旧局删不掉 | MOD-167 | 001.json | new_b×1 old_a×0 | other×1 | old_a |
| 恢复（仍挡着） | 只清理 |  | new_b×1 old_a×0 | other×1 | old_a |
| 恢复（挡着的拿掉） | 只清理 |  | new_b×1 | other×1 |  |
| 再恢复 | 只清理 |  | new_b×1 | other×1 |  |

隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变
