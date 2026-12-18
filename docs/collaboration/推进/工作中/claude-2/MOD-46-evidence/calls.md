# MOD-46 调用点

| 一步 | 调谁 | 读写 |
|---|---|---|
| 开升级 | `Mod46LightGrowth.open_up(s, cfg31, up_id)` → `Mod31Ledger.open_up`（ctx.base 固定为固有一层） | 写账本；供选按 card.light_step 过滤 |
| 选牌 / 跳过 | `pick` / `skip` → `Mod31Ledger.pick` / `skip` | 同一请求重发回原结果，不加份；关着的牌在原服务前拒 |
| 实持份数 | `copies(s)` → `P07ActionLedgerCards.copies(ledger, "light_step")` | 只读 |
| 背包 | `toggle` / `swap_light` / `new_trip` → T24 `toggle` / `swap_light` | 锁定中拒 |
| 开场 | `start(res33, s)` → `Mod33DodgeRules.start(res33, input(s))`；`input` = `trial_input` 换成实持份数与躲藏牌 | 只读 |
| 对照 | `compare(res33, s)` = T24 固定四份 | 只读 |
| 确认 | `ticket` / `confirm`：趟、按实例携带、实重、空格、换轻、躲藏牌、份数、两战斗键有效值、开场概率 | 任一变了 `mod46:stale` |
| 逐击 | `hit` → `P07AndreusCombosDodge.foe` | 只写这一场的 fight，不碰账本 |
| 下一场 | `end_fight` | 清锁定，下一场重读 |

MOD-31 与原账本按路径现取（`load`），本分支不带这两份文件时：开升级、选牌回 `mod46:no_ledger`，开场按零份，测试整组跳过，工具不出表。
