
## 同种子（4242）四组合：预查 sw_a 槽 0 → 鉴定 sw_b 槽 0（08S2）→ 采用第 1 条

| 预查键 | 鉴定键 | 预查 | 剩余预查 | 预查记录数 | 鉴定 | 揭晓 | 采用 | 鉴定状态 | 动作数 |
|---|---|---|---|---|---|---|---|---|---|
| 开 | 开 | 通过 | 2 | 1 | 通过 | room 2 / flat 1 | 通过 | done | 5 |
| 开 | 关 | 通过 | 2 | 1 | mod22:appraise_off | — | not_shown | idle | 3 |
| 关 | 开 | mod22:check_off | 3 | 0 | 通过 | room 2 / flat 1 | 通过 | done | 4 |
| 关 | 关 | mod22:check_off | 3 | 0 | mod22:appraise_off | — | not_shown | idle | 2 |

## 揭晓后关鉴定：收尾一次

| 步 | 结果 | 鉴定状态 | 剩余待选 |
|---|---|---|---|
| 开着鉴定 sw_a 槽 0（08S2） | 通过 | shown | pct 5 / room 2 |
| 关后重抽 | pending | shown | pct 5 / room 2 |
| 关后预查（待选优先） | pending | shown | pct 5 / room 2 |
| 关后采用第 9 条 | pick | shown | pct 5 / room 2 |
| 关后采用第 2 条 | 通过 | done | — |
| 再采用一次 | not_shown | done | — |
| 开回后再鉴定 | used | done | — |

## 键的解析

| 配置 | 开发覆盖 | 预查键 | 鉴定键 |
|---|---|---|---|
| {} | {} | 开 | 开 |
| {"appraiser.check":false} | {} | 关（cfg_off） | 开 |
| {"appraiser.appraise":"yes"} | {} | 开 | 关（bad_value） |
| {} | {"appraiser.appraise":false} | 开 | 关（dev_off） |
| {"appraiser.check":false} | {"appraiser.check":true} | 关（cfg_off） | 开 |

隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变
