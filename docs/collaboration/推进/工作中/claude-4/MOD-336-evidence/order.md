# MOD-336 同一事件多笔收付与体力耗尽判定

free_mode 开局，出生点旁事件点挂事件，原 `NodeEvents.choose` 正式选择。工具：`tools/mod_336_event_resource_order.gd`。

## 正式选择

| 例 | 选前 钱 / 体 | 结果 | 耗时前流水 | 耗时后流水 | detail | 选后 钱 / 体 | 信号时序 | 战败信号 | 对照 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 陌生人「给他」余额 9 | 9 / 5 | 拒（挂起原样） | — | — | — | 9 / 5 | — | — | 无差 |
| 陌生人「给他」余额 10（刚好够） | 10 / 5 | 选 | 钱 -10→0 | — | money -10 · spent 0 · restored 0 · waited 0 | 0 / 5 | wallet → option_chosen → event_resolved | — | 无差 |
| 担架「付钱快速处理」体 -2 | 40 / 3 | 选 | 钱 -15→25、体 +1→4 | — | money -15 · spent 0 · restored 1 · waited 0 | 25 / 4 | wallet → vitality → option_chosen → event_resolved | — | 无差 |
| 担架「坐下处理」耗时 2，体 -2 | 40 / 3 | 选 | 体 +1→4 | — | money 0 · spent 0 · restored 1 · waited 2 | 40 / 4 | vitality → option_chosen → event_resolved → waited | — | 无差 |
| 藏物「撬开」 | 0 / 5 | 选 | 体 -1→4 | — | money 0 · spent 1 · restored 0 · waited 0 | 0 / 4 | vitality → option_chosen → event_resolved | — | 无差 |
| 合成 先收 10 后付 15，余额 8 | 8 / 5 | 选 | 钱 +10→18、钱 -15→3 | — | money -5 · spent 0 · restored 0 · waited 0 | 3 / 5 | wallet → wallet → option_chosen → event_resolved | — | 无差 |
| 合成 先付 15 后收 10，余额 8 | 8 / 5 | 选 | 钱 +10→18 | — | money 10 · spent 0 · restored 0 · waited 0 | 18 / 5 | wallet → option_chosen → event_resolved | — | 无差 |
| 合成 扣 99 再回 1 | 0 / 5 | 选 | 体 -5→0、体 +1→1 | — | money 0 · spent 5 · restored 1 · waited 0 | 0 / 1 | vitality → vitality → option_chosen → event_resolved | — | 无差 |
| 合成 扣 99 | 0 / 5 | 选 | 体 -5→0 | — | money 0 · spent 5 · restored 0 · waited 0 | 0 / 0 | vitality → option_chosen → event_resolved → defeated | vitality_depleted | 无差 |
| 合成 满额回 3 | 0 / 5 | 选 | — | — | money 0 · spent 0 · restored 0 · waited 0 | 0 / 5 | option_chosen → event_resolved | — | 无差 |
| 合成 扣 2 回 5 | 0 / 5 | 选 | 体 -2→3、体 +2→5 | — | money 0 · spent 2 · restored 2 · waited 0 | 0 / 5 | vitality → vitality → option_chosen → event_resolved | — | 无差 |
| 合成 只耗时 30（侵蚀每次扣 99） | 0 / 5 | 选 | — | 体 -5→0 | money 0 · spent 0 · restored 0 · waited 30 | 0 / 0 | option_chosen → event_resolved → vitality → defeated → waited → defeated | erosion、vitality_depleted | 无差 |

## 直接调用后果（不经 choose：不发 event_resolved、不耗时、不判败）

| 序列 | 起 钱 / 体 | detail | 流水 | 记下的耗时 | 体力 0 |
| --- | --- | --- | --- | --- | --- |
| 付 15 · 收 10 · 扣 9 · 耗时 2 | 8 / 5 | { "spent": 5, "money": 10, "waited": 2 } | [["wallet", 10, 18], ["vitality", -5, 0]] | 2 | 是 |
