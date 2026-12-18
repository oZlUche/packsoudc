# MOD-306 战前退回对照表

命令：`godot --headless --path . --script res://tools/mod_306_retreat.gd -- --table`（退出 0）。真一局 free_mode（布鲁图斯），同种子开两局，第一步那个点改成战斗点、走上去停在战前屏；一局调原函数 `NodeEvents.retreat_pending_battle`，一局走本卡。单向 = 把来路改成只能从来处走向敌点；传送 = 来路改成传送边、成本 2；进点挂起 = 旅程 `held` 不空（猎手战挂起进点时就是这样）。「对」= 能退时两局退后的位置、时间、步数、侵蚀、猎手逐项一样且回踩还是原敌；挂起时原函数丢了战斗、本卡留着。

| 来路 | 本卡判断 | 走法 | 花 | 原函数 | 本卡 | 位置 | 时间 | 信号 | 回踩 | 对 |
|---|---|---|---|---|---|---|---|---|---|---|
| edge | 可退 | edge | 1 | 退了 | 退了 | 2 → 1 | +1 | battle_retreated,moved | 原敌 | 是 |
| one_way | 可退 | teleport | 1 | 退了 | 退了 | 2 → 1 | +1 | battle_retreated,moved | 原敌 | 是 |
| portal | 可退 | portal | 2 | 退了 | 退了 | 2 → 1 | +2 | battle_retreated,moved | 原敌 | 是 |
| edge（进点挂起） | move_refused | edge | 1 | 没退，战斗丢了 | 没退，战斗留着 | 2 → 2 | +0 | — | — | 是 |

| 情形 | 本卡码 | 原判断放行 | 流程层放行 | 拒绝后不动 |
|---|---|---|---|---|
| 普通 | 可退 | 是 | 是 | — |
| 精英 | 可退 | 是 | 是 | — |
| 核心 | not_battle_type | 否 | 否 | 是 |
| 事件点（伏击 / 强制战） | not_battle_type | 否 | 否 | 是 |
| 搜索遭遇 | not_node_kind | 否 | 否 | 是 |
| 无战斗 | no_battle | 否 | 否 | 是 |
| 不在点上 | not_here | 否 | 否 | 是 |
| 无上一步 | no_back | 否 | 否 | 是 |
| 原地历史 | same_spot | 否 | 否 | 是 |
| 序章 | prologue | 是 | 否 | 是 |

隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变 · 对原函数 一致
