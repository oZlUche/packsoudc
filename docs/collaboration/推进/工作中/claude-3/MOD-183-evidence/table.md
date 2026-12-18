# MOD-183 证据（代码 d7d152df4，基线 c26bccbeb）

命令：`godot --headless --path . --script res://tests/run_tests.gd -- test_mod_183`（隔离 HOME / XDG_DATA_HOME）→ 退出 0，通过 85 项断言。
邻近：`-- test_author_091 test_author_096 test_node_screens test_extract_revisit_1022 test_layering` → 退出 0，5 套件 441 项通过。
警告探针：只见探针自身 INTEGER_DIVISION 一条，本卡新增 0。字符集检查：新增文件无字表外字。

| 场景 | 候选 | 原版对照 |
|---|---|---|
| 搜索会话只读查询 ×3 | target = search，地图 / 随机 / 屏幕不变 | — |
| 搜索收起 → 回来 | minimize，凭据 {局, 状态, 节点, search, 会话}；回到同一会话 | hide_overlay / reopen_node 同 |
| 已开着再回来 | not_map，不重进点 | 原版 reopen_node 不查屏幕（会再进一次） |
| 开关关 / 坏值 | off / bad_value，状态不变 | 原版无开关 |
| 收起后关开关再回来 | 照回（开关不管回来） | — |
| 必须先选的事件 | refused must_choose（关开关原因也不变） | hide_overlay false |
| 商店只读查询 ×3 / 收起回来 / 重复恢复 | 同一店、同一批货（uid）、钱袋不变；重复 not_map | 同 |
| 搜索遭遇战利品 | forced search_loot（BOSS 已倒也不抢）；关开关照走，没拿的落地 | 同原版 |
| 读档两轮 · 搜索 | 读档后停在战利品屏 → not_map；收起后旧凭据 stale、不开；新凭据回来 | can_reopen 同 |
| 读档两轮 · 商店 | 无可回目标（none），旧凭据不开 | 原版 can_reopen 也为 false |

宿主发现（只记录）：收起商店后存档读档，商店会话不入档，「回到这个点」消失（原版同）。

未测：猎手战战利品（hunter，原版先 poke_hunters 再可能落到收起，候选只判 forced 不预测）、精英宝箱排队、BOSS 撤离的真实流程只做了静态优先级核对；神坛、铸炉、休息点、撤离点的 rest 类目标未逐一走；关门前后撤离点未走。
