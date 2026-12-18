# MOD-174 对照表

`godot --headless --path . --script res://tools/mod_174_salvage.gd -- --table`（第 1 存档位；局档 = 173 冻结样本改成章节查不到，可捞棋盘 3 件 + 地上 1 包，仓库收 3 件）

| 情形 | 走法 | 入账 | 备份 | 内存仓库 | 盘上仓库 | 原位局档 | 提示 |
|---|---|---|---|---|---|---|---|
| 局外写失败 | 原 continue_run | 未核 | ok | 3 | 0 | 挪走 | 写 |
| 重启后 | 原 continue_run |  |  | 0 | 0 | 挪走 | 无 |
| 局外写失败 | MOD-174 | failed | ok | 0 | 0 | 挪走 | 无 |
| 重启后从备份补 | MOD-174 | ok | source | 3 | 3 | 挪走 | 写 |
| 备份挪不成 | MOD-174 | ok | failed | 3 | 3 | 在 | 写 |
| 第一次重启 | MOD-174 | before | ok | 3 | 3 | 挪走 | 无 |
| 第二次重启（原位已空） | MOD-174 | refused | kept | 3 | 3 | 挪走 | 无 |
| 提示关 | MOD-174 | ok | ok | 3 | 3 | 挪走 | 无 |
| 无可捞 | MOD-174 | none | ok | 3 | 3 | 挪走 | 无 |
| 新版本档 | MOD-174 | refused | kept | 3 | 3 | 在 | 无 |

隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变
