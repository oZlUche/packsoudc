# MOD-626 连走按行动时钟推进侵蚀带（真实地图屏）

自由模式、进阶九、种子 7、出生点 1；关猎手。悬停 = 地图屏 `_on_node_hovered` 的原浮窗；走 = `walk_to` + `_walk_next`。每步行动 1 点；侵蚀推进间隔 12，最终档 4。

## tick_before

推进前一拍：1 → 9 → 16 → 26，侵蚀档 2，推进点 = 第 1 步落脚那一拍 −1（已过点，第 1 步扣行动时推进，结算在后）

人工调整：
- 自由模式、进阶九、种子 7、出生点 1；关猎手；体力抬到 9999
- 路 [9, 16, 26]（侵蚀带 [1, 2, 3]）标走过；侵蚀档拨到 2；下一次推进挪远
- 下一次推进点摆到 0（第 1 步落脚那一拍 -1）
- 背包放 2 件能被侵蚀的道具，预置层数 [0, 0]（上限 3）
- （记）地图连走的路 与布置相同

| 步 | 点 | 行动 | 有效行动点 | 推进前推进点 | 推进 | 时刻 | 已侵蚀档 | 下一推进点 | 深度（逐步 / 冻结） | 侵蚀道具（逐步 / 冻结） | 体力 | 金币 | 道具余层 | 状态 | 差 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 9 | 1 | 1 | 0 | 1 | before（1 拍） | 2 → 3 | 12 | 2 / 1 | 2 / 0 | 3 | 0 | 5 | known | 漏报 |
| 2 | 16 | 1 | 2 | 12 | 0 | after（10 拍） | 3 → 3 | 12 | 1 / 0 | 0 / 0 | 2 | 0 | 5 | known | — |
| 3 | 26 | 1 | 3 | 12 | 0 | after（9 拍） | 3 → 3 | 12 | 0 / -1 | 0 / 0 | 1 | 0 | 5 | known | — |

| 步 | 原浮窗（中） | 原浮窗（英） | 本卡（中） | 本卡（英） |
|---|---|---|---|---|
| 1 | 本次行动：倒计时 −1 / 耗时 1 · 距离 1 · 新地点 1 · 探索步 1 / 侵蚀：体力 −3，进入后随机侵蚀一件随身道具 | This move: Countdown −1 / Time 1 · Distance 1 · New sites 1 · Exploration 1 / Erosion: Vitality −3, Entering erodes a random carried item | 第 1 步 · 行动 1 · 深度 2 · 落脚前扩散 · 下次推进 12 · 一定侵蚀道具 · 体力 −3 | Move 1 · cost 1 · depth 2 · spreads before landing · next spread at 12 · erodes an item · vitality −3 |
| 2 | 走 2 步：倒计时 −2 / 耗时 2 · 距离 2 · 新地点 2 · 探索步 2 / 侵蚀：体力 −5，进入后随机侵蚀一件随身道具 | 2 moves: Countdown −2 / Time 2 · Distance 2 · New sites 2 · Exploration 2 / Erosion: Vitality −5, Entering erodes a random carried item | 第 2 步 · 行动 1 · 深度 1 · 下次推进 12 · 不侵蚀道具 · 体力 −2 | Move 2 · cost 1 · depth 1 · next spread at 12 · no item erosion · vitality −2 |
| 3 | 走 3 步：倒计时 −3 / 耗时 3 · 距离 3 · 新地点 3 · 探索步 3 / 侵蚀：体力 −6，进入后随机侵蚀一件随身道具 | 3 moves: Countdown −3 / Time 3 · Distance 3 · New sites 3 · Exploration 3 / Erosion: Vitality −6, Entering erodes a random carried item | 第 3 步 · 行动 1 · 深度 0 · 下次推进 12 · 不侵蚀道具 · 体力 −1 | Move 3 · cost 1 · depth 0 · next spread at 12 · no item erosion · vitality −1 |

- 判：停在第 3 步（end），冻结起始档停在第 3 步（end）；逐步一定 1、可能 0 → **safe**；冻结一定 0 → none；误报 0、漏报 1；剩余层数 [3, 3]（合计 6）
- 一行：侵蚀道具，不会毁掉 / erodes an item, none destroyed
- 开关关：{"why":"off"}；写坏：{"why":"invalid"}
- 反复预览：判两次相同 true，悬停两次相同 true，存档不变 true，随机流不变 true，侵蚀档与推进点不变 true，逐步悬停后局面不变 true
- 实走：走了 true，3 步，侵蚀道具 1 次，毁 0 件，阶段 ON_MAP；侵蚀档 3、推进点 12、体力 9993、金币 0
- 逐步核：第1步@9 档3/3 点12/12 中1/1 对, 第2步@16 档3/3 点12/12 中0/0 对, 第3步@26 档3/3 点12/12 中0/0 对
- 对得上：档 true、推进点 true、命中 true、停点 true、判 true
- 不预览对照：{"field":true,"hits":true,"log":true,"phase":true,"rng":true,"save":false,"save_diff":["/run_id"],"steps":true}
- 记录：[{"bands":3,"eff":1,"sig":"advanced"},{"depth":2,"items":[{"count":1,"destroyed":false,"limit":3,"name":"红果串"}],"node":9,"sig":"erosion"},{"bands":3,"clock":1,"eff":1,"items":{"3":0,"4":1},"money":0,"next_at":12,"node":9,"sig":"stepped","vit":9996},{"depth":1,"items":[],"node":16,"sig":"erosion"},{"bands":3,"clock":2,"eff":2,"items":{"3":0,"4":1},"money":0,"next_at":12,"node":16,"sig":"stepped","vit":9994},{"depth":0,"items":[],"node":26,"sig":"erosion"},{"bands":3,"clock":3,"eff":3,"items":{"3":0,"4":1},"money":0,"next_at":12,"node":26,"sig":"stepped","vit":9993}]

## tick_same

推进同拍：同一条路，推进点 = 第 1 步落脚那一拍

人工调整：
- 自由模式、进阶九、种子 7、出生点 1；关猎手；体力抬到 9999
- 路 [9, 16, 26]（侵蚀带 [1, 2, 3]）标走过；侵蚀档拨到 2；下一次推进挪远
- 下一次推进点摆到 1（第 1 步落脚那一拍 +0）
- 背包放 2 件能被侵蚀的道具，预置层数 [0, 0]（上限 3）
- （记）地图连走的路 与布置相同

| 步 | 点 | 行动 | 有效行动点 | 推进前推进点 | 推进 | 时刻 | 已侵蚀档 | 下一推进点 | 深度（逐步 / 冻结） | 侵蚀道具（逐步 / 冻结） | 体力 | 金币 | 道具余层 | 状态 | 差 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 9 | 1 | 1 | 1 | 1 | same | 2 → 3 | 13 | 2 / 1 | 2 / 0 | 3 | 0 | 5 | known | 漏报 |
| 2 | 16 | 1 | 2 | 13 | 0 | after（11 拍） | 3 → 3 | 13 | 1 / 0 | 0 / 0 | 2 | 0 | 5 | known | — |
| 3 | 26 | 1 | 3 | 13 | 0 | after（10 拍） | 3 → 3 | 13 | 0 / -1 | 0 / 0 | 1 | 0 | 5 | known | — |

| 步 | 原浮窗（中） | 原浮窗（英） | 本卡（中） | 本卡（英） |
|---|---|---|---|---|
| 1 | 本次行动：倒计时 −1 / 耗时 1 · 距离 1 · 新地点 1 · 探索步 1 / 侵蚀：体力 −3，进入后随机侵蚀一件随身道具 | This move: Countdown −1 / Time 1 · Distance 1 · New sites 1 · Exploration 1 / Erosion: Vitality −3, Entering erodes a random carried item | 第 1 步 · 行动 1 · 深度 2 · 落脚同拍扩散 · 下次推进 13 · 一定侵蚀道具 · 体力 −3 | Move 1 · cost 1 · depth 2 · spreads on landing · next spread at 13 · erodes an item · vitality −3 |
| 2 | 走 2 步：倒计时 −2 / 耗时 2 · 距离 2 · 新地点 2 · 探索步 2 / 侵蚀：体力 −5，进入后随机侵蚀一件随身道具 | 2 moves: Countdown −2 / Time 2 · Distance 2 · New sites 2 · Exploration 2 / Erosion: Vitality −5, Entering erodes a random carried item | 第 2 步 · 行动 1 · 深度 1 · 下次推进 13 · 不侵蚀道具 · 体力 −2 | Move 2 · cost 1 · depth 1 · next spread at 13 · no item erosion · vitality −2 |
| 3 | 走 3 步：倒计时 −3 / 耗时 3 · 距离 3 · 新地点 3 · 探索步 3 / 侵蚀：体力 −6，进入后随机侵蚀一件随身道具 | 3 moves: Countdown −3 / Time 3 · Distance 3 · New sites 3 · Exploration 3 / Erosion: Vitality −6, Entering erodes a random carried item | 第 3 步 · 行动 1 · 深度 0 · 下次推进 13 · 不侵蚀道具 · 体力 −1 | Move 3 · cost 1 · depth 0 · next spread at 13 · no item erosion · vitality −1 |

- 判：停在第 3 步（end），冻结起始档停在第 3 步（end）；逐步一定 1、可能 0 → **safe**；冻结一定 0 → none；误报 0、漏报 1；剩余层数 [3, 3]（合计 6）
- 一行：侵蚀道具，不会毁掉 / erodes an item, none destroyed
- 开关关：{"why":"off"}；写坏：{"why":"invalid"}
- 反复预览：判两次相同 true，悬停两次相同 true，存档不变 true，随机流不变 true，侵蚀档与推进点不变 true，逐步悬停后局面不变 true
- 实走：走了 true，3 步，侵蚀道具 1 次，毁 0 件，阶段 ON_MAP；侵蚀档 3、推进点 13、体力 9993、金币 0
- 逐步核：第1步@9 档3/3 点13/13 中1/1 对, 第2步@16 档3/3 点13/13 中0/0 对, 第3步@26 档3/3 点13/13 中0/0 对
- 对得上：档 true、推进点 true、命中 true、停点 true、判 true
- 不预览对照：{"field":true,"hits":true,"log":true,"phase":true,"rng":true,"save":false,"save_diff":["/run_id"],"steps":true}
- 记录：[{"bands":3,"eff":1,"sig":"advanced"},{"depth":2,"items":[{"count":1,"destroyed":false,"limit":3,"name":"红果串"}],"node":9,"sig":"erosion"},{"bands":3,"clock":1,"eff":1,"items":{"3":0,"4":1},"money":0,"next_at":13,"node":9,"sig":"stepped","vit":9996},{"depth":1,"items":[],"node":16,"sig":"erosion"},{"bands":3,"clock":2,"eff":2,"items":{"3":0,"4":1},"money":0,"next_at":13,"node":16,"sig":"stepped","vit":9994},{"depth":0,"items":[],"node":26,"sig":"erosion"},{"bands":3,"clock":3,"eff":3,"items":{"3":0,"4":1},"money":0,"next_at":13,"node":26,"sig":"stepped","vit":9993}]

## tick_after

推进后一拍：同一条路，推进点 = 第 1 步落脚那一拍 +1（第 2 步才推进）

人工调整：
- 自由模式、进阶九、种子 7、出生点 1；关猎手；体力抬到 9999
- 路 [9, 16, 26]（侵蚀带 [1, 2, 3]）标走过；侵蚀档拨到 2；下一次推进挪远
- 下一次推进点摆到 2（第 1 步落脚那一拍 +1）
- 背包放 2 件能被侵蚀的道具，预置层数 [0, 0]（上限 3）
- （记）地图连走的路 与布置相同

| 步 | 点 | 行动 | 有效行动点 | 推进前推进点 | 推进 | 时刻 | 已侵蚀档 | 下一推进点 | 深度（逐步 / 冻结） | 侵蚀道具（逐步 / 冻结） | 体力 | 金币 | 道具余层 | 状态 | 差 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 9 | 1 | 1 | 2 | 0 | after（1 拍） | 2 → 2 | 2 | 1 / 1 | 0 / 0 | 2 | 0 | 6 | known | — |
| 2 | 16 | 1 | 2 | 2 | 1 | same | 2 → 3 | 14 | 1 / 0 | 0 / 0 | 2 | 0 | 6 | known | — |
| 3 | 26 | 1 | 3 | 14 | 0 | after（11 拍） | 3 → 3 | 14 | 0 / -1 | 0 / 0 | 1 | 0 | 6 | known | — |

| 步 | 原浮窗（中） | 原浮窗（英） | 本卡（中） | 本卡（英） |
|---|---|---|---|---|
| 1 | 本次行动：倒计时 −1 / 耗时 1 · 距离 1 · 新地点 1 · 探索步 1 / 侵蚀：体力 −2 | This move: Countdown −1 / Time 1 · Distance 1 · New sites 1 · Exploration 1 / Erosion: Vitality −2 | 第 1 步 · 行动 1 · 深度 1 · 下次推进 2 · 不侵蚀道具 · 体力 −2 | Move 1 · cost 1 · depth 1 · next spread at 2 · no item erosion · vitality −2 |
| 2 | 走 2 步：倒计时 −2 / 耗时 2 · 距离 2 · 新地点 2 · 探索步 2 / 侵蚀：体力 −4 | 2 moves: Countdown −2 / Time 2 · Distance 2 · New sites 2 · Exploration 2 / Erosion: Vitality −4 | 第 2 步 · 行动 1 · 深度 1 · 落脚同拍扩散 · 下次推进 14 · 不侵蚀道具 · 体力 −2 | Move 2 · cost 1 · depth 1 · spreads on landing · next spread at 14 · no item erosion · vitality −2 |
| 3 | 走 3 步：倒计时 −3 / 耗时 3 · 距离 3 · 新地点 3 · 探索步 3 / 侵蚀：体力 −5 | 3 moves: Countdown −3 / Time 3 · Distance 3 · New sites 3 · Exploration 3 / Erosion: Vitality −5 | 第 3 步 · 行动 1 · 深度 0 · 下次推进 14 · 不侵蚀道具 · 体力 −1 | Move 3 · cost 1 · depth 0 · next spread at 14 · no item erosion · vitality −1 |

- 判：停在第 3 步（end），冻结起始档停在第 3 步（end）；逐步一定 0、可能 0 → **none**；冻结一定 0 → none；误报 0、漏报 0；剩余层数 [3, 3]（合计 6）
- 一行： / 
- 开关关：{"why":"off"}；写坏：{"why":"invalid"}
- 反复预览：判两次相同 true，悬停两次相同 true，存档不变 true，随机流不变 true，侵蚀档与推进点不变 true，逐步悬停后局面不变 true
- 实走：走了 true，3 步，侵蚀道具 0 次，毁 0 件，阶段 ON_MAP；侵蚀档 3、推进点 14、体力 9994、金币 0
- 逐步核：第1步@9 档2/2 点2/2 中0/0 对, 第2步@16 档3/3 点14/14 中0/0 对, 第3步@26 档3/3 点14/14 中0/0 对
- 对得上：档 true、推进点 true、命中 true、停点 true、判 true
- 不预览对照：{"field":true,"hits":true,"log":true,"phase":true,"rng":true,"save":false,"save_diff":["/run_id"],"steps":true}
- 记录：[{"depth":1,"items":[],"node":9,"sig":"erosion"},{"bands":2,"clock":1,"eff":1,"items":{"3":0,"4":0},"money":0,"next_at":2,"node":9,"sig":"stepped","vit":9997},{"bands":3,"eff":2,"sig":"advanced"},{"depth":1,"items":[],"node":16,"sig":"erosion"},{"bands":3,"clock":2,"eff":2,"items":{"3":0,"4":0},"money":0,"next_at":14,"node":16,"sig":"stepped","vit":9995},{"depth":0,"items":[],"node":26,"sig":"erosion"},{"bands":3,"clock":3,"eff":3,"items":{"3":0,"4":0},"money":0,"next_at":14,"node":26,"sig":"stepped","vit":9994}]

## shallow_deep

浅转深：先走到 26（侵蚀未开始），再 26 → 16 → 9 → 1，侵蚀档 2，第 1 步同拍推进（深度 1 / 2 / 3）

人工调整：
- 自由模式、进阶九、种子 7、出生点 1；关猎手；体力抬到 9999
- 路 [9, 16, 26]（侵蚀带 [1, 2, 3]）标走过；侵蚀档拨到 -1；下一次推进挪远
- 路 [16, 9, 1]（侵蚀带 [2, 1, 0]）标走过；侵蚀档拨到 2；下一次推进挪远
- 下一次推进点摆到 4（第 1 步落脚那一拍 +0）
- 背包放 2 件能被侵蚀的道具，预置层数 [0, 0]（上限 3）
- （记）地图连走的路 与布置相同
- （记）地图连走的路 与布置相同
- （先走）[9, 16, 26]：3 步，侵蚀 0 次

| 步 | 点 | 行动 | 有效行动点 | 推进前推进点 | 推进 | 时刻 | 已侵蚀档 | 下一推进点 | 深度（逐步 / 冻结） | 侵蚀道具（逐步 / 冻结） | 体力 | 金币 | 道具余层 | 状态 | 差 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 16 | 1 | 4 | 4 | 1 | same | 2 → 3 | 16 | 1 / 0 | 0 / 0 | 2 | 0 | 6 | known | — |
| 2 | 9 | 1 | 5 | 16 | 0 | after（11 拍） | 3 → 3 | 16 | 2 / 1 | 2 / 0 | 3 | 0 | 5 | known | 漏报 |
| 3 | 1 | 1 | 6 | 16 | 0 | after（10 拍） | 3 → 3 | 16 | 3 / 2 | 2 / 2 | 4 | 0 | 4 | known | — |

| 步 | 原浮窗（中） | 原浮窗（英） | 本卡（中） | 本卡（英） |
|---|---|---|---|---|
| 1 | 本次行动：倒计时 −1 / 耗时 1 · 距离 1 · 新地点 0 · 探索步 0 / 侵蚀：体力 −2 | This move: Countdown −1 / Time 1 · Distance 1 · New sites 0 · Exploration 0 / Erosion: Vitality −2 | 第 1 步 · 行动 1 · 深度 1 · 落脚同拍扩散 · 下次推进 16 · 不侵蚀道具 · 体力 −2 | Move 1 · cost 1 · depth 1 · spreads on landing · next spread at 16 · no item erosion · vitality −2 |
| 2 | 走 2 步：倒计时 −2 / 耗时 2 · 距离 2 · 新地点 0 · 探索步 0 / 侵蚀：体力 −5，进入后随机侵蚀一件随身道具 | 2 moves: Countdown −2 / Time 2 · Distance 2 · New sites 0 · Exploration 0 / Erosion: Vitality −5, Entering erodes a random carried item | 第 2 步 · 行动 1 · 深度 2 · 下次推进 16 · 一定侵蚀道具 · 体力 −3 | Move 2 · cost 1 · depth 2 · next spread at 16 · erodes an item · vitality −3 |
| 3 | 走 3 步：倒计时 −3 / 耗时 3 · 距离 3 · 新地点 0 · 探索步 0 / 侵蚀：体力 −9，进入后随机侵蚀一件随身道具 | 3 moves: Countdown −3 / Time 3 · Distance 3 · New sites 0 · Exploration 0 / Erosion: Vitality −9, Entering erodes a random carried item | 第 3 步 · 行动 1 · 深度 3 · 下次推进 16 · 一定侵蚀道具 · 体力 −4 | Move 3 · cost 1 · depth 3 · next spread at 16 · erodes an item · vitality −4 |

- 判：停在第 3 步（end），冻结起始档停在第 3 步（end）；逐步一定 2、可能 0 → **safe**；冻结一定 1 → safe；误报 0、漏报 1；剩余层数 [3, 3]（合计 6）
- 一行：侵蚀道具，不会毁掉 / erodes an item, none destroyed
- 开关关：{"why":"off"}；写坏：{"why":"invalid"}
- 反复预览：判两次相同 true，悬停两次相同 true，存档不变 true，随机流不变 true，侵蚀档与推进点不变 true，逐步悬停后局面不变 true
- 实走：走了 true，3 步，侵蚀道具 2 次，毁 0 件，阶段 ON_MAP；侵蚀档 3、推进点 16、体力 9990、金币 0
- 逐步核：第1步@16 档3/3 点16/16 中0/0 对, 第2步@9 档3/3 点16/16 中1/1 对, 第3步@1 档3/3 点16/16 中1/1 对
- 对得上：档 true、推进点 true、命中 true、停点 true、判 true
- 不预览对照：{"field":true,"hits":true,"log":true,"phase":true,"rng":true,"save":false,"save_diff":["/run_id"],"steps":true}
- 记录：[{"bands":3,"eff":4,"sig":"advanced"},{"depth":1,"items":[],"node":16,"sig":"erosion"},{"bands":3,"clock":4,"eff":4,"items":{"3":0,"4":0},"money":0,"next_at":16,"node":16,"sig":"stepped","vit":9997},{"depth":2,"items":[{"count":1,"destroyed":false,"limit":3,"name":"红果串"}],"node":9,"sig":"erosion"},{"bands":3,"clock":5,"eff":5,"items":{"3":0,"4":1},"money":0,"next_at":16,"node":9,"sig":"stepped","vit":9994},{"depth":3,"items":[{"count":2,"destroyed":false,"limit":3,"name":"红果串"}],"node":1,"sig":"erosion"},{"bands":3,"clock":6,"eff":6,"items":{"3":0,"4":2},"money":0,"next_at":16,"node":1,"sig":"stepped","vit":9990}]

## final

最终档：1 → 9 → 16 → 26，侵蚀档 3，第 1 步同拍推进到最终档 4；临时打开「仅终局」扣金币

人工调整：
- 自由模式、进阶九、种子 7、出生点 1；关猎手；体力抬到 9999
- 路 [9, 16, 26]（侵蚀带 [1, 2, 3]）标走过；侵蚀档拨到 3；下一次推进挪远
- 下一次推进点摆到 1（第 1 步落脚那一拍 +0）
- 背包放 2 件能被侵蚀的道具，预置层数 [0, 0]（上限 3）
- 临时打开「仅终局」扣金币（数据里关着），钱包摆到 100；走完还原
- （记）地图连走的路 与布置相同

| 步 | 点 | 行动 | 有效行动点 | 推进前推进点 | 推进 | 时刻 | 已侵蚀档 | 下一推进点 | 深度（逐步 / 冻结） | 侵蚀道具（逐步 / 冻结） | 体力 | 金币 | 道具余层 | 状态 | 差 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 9 | 1 | 1 | 1 | 1 | same | 3 → 4 | 无（最终档） | 3 / 2 | 2 / 2 | 4 | 10 | 5 | known | — |
| 2 | 16 | 1 | 2 | 13 | 0 | final | 4 → 4 | 无（最终档） | 2 / 1 | 2 / 0 | 3 | 10 | 4 | known | 漏报 |
| 3 | 26 | 1 | 3 | 13 | 0 | final | 4 → 4 | 无（最终档） | 1 / 0 | 0 / 0 | 2 | 10 | 4 | known | — |

| 步 | 原浮窗（中） | 原浮窗（英） | 本卡（中） | 本卡（英） |
|---|---|---|---|---|
| 1 | 本次行动：倒计时 −1 / 耗时 1 · 距离 1 · 新地点 1 · 探索步 1 / 侵蚀：体力 −4，−res://assets/ui/hud/coin.png10，进入后随机侵蚀一件随身道具 | This move: Countdown −1 / Time 1 · Distance 1 · New sites 1 · Exploration 1 / Erosion: Vitality −4, −res://assets/ui/hud/coin.png10, Entering erodes a random carried item | 第 1 步 · 行动 1 · 深度 3 · 落脚同拍扩散 · 已到最终档 · 一定侵蚀道具 · 体力 −4 · 金币 −10 | Move 1 · cost 1 · depth 3 · spreads on landing · final band · erodes an item · vitality −4 · coins −10 |
| 2 | 走 2 步：倒计时 −2 / 耗时 2 · 距离 2 · 新地点 2 · 探索步 2 / 侵蚀：体力 −7，−res://assets/ui/hud/coin.png20，进入后随机侵蚀一件随身道具 | 2 moves: Countdown −2 / Time 2 · Distance 2 · New sites 2 · Exploration 2 / Erosion: Vitality −7, −res://assets/ui/hud/coin.png20, Entering erodes a random carried item | 第 2 步 · 行动 1 · 深度 2 · 最终档 · 已到最终档 · 一定侵蚀道具 · 体力 −3 · 金币 −10 | Move 2 · cost 1 · depth 2 · final band · final band · erodes an item · vitality −3 · coins −10 |
| 3 | 走 3 步：倒计时 −3 / 耗时 3 · 距离 3 · 新地点 3 · 探索步 3 / 侵蚀：体力 −9，−res://assets/ui/hud/coin.png30，进入后随机侵蚀一件随身道具 | 3 moves: Countdown −3 / Time 3 · Distance 3 · New sites 3 · Exploration 3 / Erosion: Vitality −9, −res://assets/ui/hud/coin.png30, Entering erodes a random carried item | 第 3 步 · 行动 1 · 深度 1 · 最终档 · 已到最终档 · 不侵蚀道具 · 体力 −2 · 金币 −10 | Move 3 · cost 1 · depth 1 · final band · final band · no item erosion · vitality −2 · coins −10 |

- 判：停在第 3 步（end），冻结起始档停在第 3 步（end）；逐步一定 2、可能 0 → **safe**；冻结一定 1 → safe；误报 0、漏报 1；剩余层数 [3, 3]（合计 6）
- 一行：侵蚀道具，不会毁掉 / erodes an item, none destroyed
- 开关关：{"why":"off"}；写坏：{"why":"invalid"}
- 反复预览：判两次相同 true，悬停两次相同 true，存档不变 true，随机流不变 true，侵蚀档与推进点不变 true，逐步悬停后局面不变 true
- 实走：走了 true，3 步，侵蚀道具 2 次，毁 0 件，阶段 ON_MAP；侵蚀档 4、推进点 13、体力 9990、金币 70
- 逐步核：第1步@9 档4/4 点13/13 中1/1 对, 第2步@16 档4/4 点13/13 中1/1 对, 第3步@26 档4/4 点13/13 中0/0 对
- 对得上：档 true、推进点 true、命中 true、停点 true、判 true
- 不预览对照：{"field":true,"hits":true,"log":true,"phase":true,"rng":true,"save":false,"save_diff":["/run_id"],"steps":true}
- 记录：[{"bands":4,"eff":1,"sig":"advanced"},{"depth":3,"items":[{"count":1,"destroyed":false,"limit":3,"name":"红果串"}],"node":9,"sig":"erosion"},{"bands":4,"clock":1,"eff":1,"items":{"3":0,"4":1},"money":90,"next_at":13,"node":9,"sig":"stepped","vit":9995},{"depth":2,"items":[{"count":2,"destroyed":false,"limit":3,"name":"红果串"}],"node":16,"sig":"erosion"},{"bands":4,"clock":2,"eff":2,"items":{"3":0,"4":2},"money":80,"next_at":13,"node":16,"sig":"stepped","vit":9992},{"depth":1,"items":[],"node":26,"sig":"erosion"},{"bands":4,"clock":3,"eff":3,"items":{"3":0,"4":2},"money":70,"next_at":13,"node":26,"sig":"stepped","vit":9990}]

## vit_first

体力先到：先走到 26，再 26 → 16 → 9 → 1，侵蚀档 2，第 1 步同拍推进，体力摆到逐步第 2 步扣光

人工调整：
- 自由模式、进阶九、种子 7、出生点 1；关猎手；体力抬到 9999
- 路 [9, 16, 26]（侵蚀带 [1, 2, 3]）标走过；侵蚀档拨到 -1；下一次推进挪远
- 路 [16, 9, 1]（侵蚀带 [2, 1, 0]）标走过；侵蚀档拨到 2；下一次推进挪远
- 下一次推进点摆到 4（第 1 步落脚那一拍 +0）
- 背包放 2 件能被侵蚀的道具，预置层数 [0, 0]（上限 3）
- 体力摆到 5（逐步时钟下第 2 步扣光）
- （记）地图连走的路 与布置相同
- （记）地图连走的路 与布置相同
- （先走）[9, 16, 26]：3 步，侵蚀 0 次

| 步 | 点 | 行动 | 有效行动点 | 推进前推进点 | 推进 | 时刻 | 已侵蚀档 | 下一推进点 | 深度（逐步 / 冻结） | 侵蚀道具（逐步 / 冻结） | 体力 | 金币 | 道具余层 | 状态 | 差 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 16 | 1 | 4 | 4 | 1 | same | 2 → 3 | 16 | 1 / 0 | 0 / 0 | 2 | 0 | 6 | known | — |
| 2 | 9 | 1 | 5 | 16 | 0 | after（11 拍） | 3 → 3 | 16 | 2 / 1 | 2 / 0 | 3 | 0 | 5 | known | 漏报 |
| 3 | 1 | 1 | 6 | 16 | 0 | after（10 拍） | 3 → 3 | 16 | 3 / 2 | 2 / 2 | 4 | 0 | 5 | cut | 误报 |

| 步 | 原浮窗（中） | 原浮窗（英） | 本卡（中） | 本卡（英） |
|---|---|---|---|---|
| 1 | 本次行动：倒计时 −1 / 耗时 1 · 距离 1 · 新地点 0 · 探索步 0 / 侵蚀：体力 −2 | This move: Countdown −1 / Time 1 · Distance 1 · New sites 0 · Exploration 0 / Erosion: Vitality −2 | 第 1 步 · 行动 1 · 深度 1 · 落脚同拍扩散 · 下次推进 16 · 不侵蚀道具 · 体力 −2 | Move 1 · cost 1 · depth 1 · spreads on landing · next spread at 16 · no item erosion · vitality −2 |
| 2 | 走 2 步：倒计时 −2 / 耗时 2 · 距离 2 · 新地点 0 · 探索步 0 / 侵蚀：体力 −5，进入后随机侵蚀一件随身道具 | 2 moves: Countdown −2 / Time 2 · Distance 2 · New sites 0 · Exploration 0 / Erosion: Vitality −5, Entering erodes a random carried item | 第 2 步 · 行动 1 · 深度 2 · 下次推进 16 · 一定侵蚀道具 · 体力 −3 | Move 2 · cost 1 · depth 2 · next spread at 16 · erodes an item · vitality −3 |
| 3 | 走 3 步：倒计时 −3 / 耗时 3 · 距离 3 · 新地点 0 · 探索步 0 / 侵蚀：体力 −5，进入后随机侵蚀一件随身道具 | 3 moves: Countdown −3 / Time 3 · Distance 3 · New sites 0 · Exploration 0 / Erosion: Vitality −5, Entering erodes a random carried item | 第 3 步 · 行动 1 · 不会走到 | Move 3 · cost 1 · not reached |

- 判：停在第 2 步（vitality），冻结起始档停在第 3 步（vitality）；逐步一定 1、可能 0 → **safe**；冻结一定 1 → safe；误报 1、漏报 1；剩余层数 [3, 3]（合计 6）
- 一行：停在第 2 步（体力耗尽）：侵蚀道具，不会毁掉 / Stops at move 2 (out of vitality): erodes an item, none destroyed
- 开关关：{"why":"off"}；写坏：{"why":"invalid"}
- 反复预览：判两次相同 true，悬停两次相同 true，存档不变 true，随机流不变 true，侵蚀档与推进点不变 true，逐步悬停后局面不变 true
- 实走：走了 true，2 步，侵蚀道具 1 次，毁 0 件，阶段 DEFEATED；侵蚀档 3、推进点 16、体力 0、金币 0
- 逐步核：第1步@16 档3/3 点16/16 中0/0 对, 第2步@9 档3/3 点16/16 中1/1 对
- 对得上：档 true、推进点 true、命中 true、停点 true、判 true
- 不预览对照：{"field":true,"hits":true,"log":true,"phase":true,"rng":true,"save":false,"save_diff":["/run_id"],"steps":true}
- 记录：[{"bands":3,"eff":4,"sig":"advanced"},{"depth":1,"items":[],"node":16,"sig":"erosion"},{"bands":3,"clock":4,"eff":4,"items":{"3":0,"4":0},"money":0,"next_at":16,"node":16,"sig":"stepped","vit":3},{"depth":2,"items":[{"count":1,"destroyed":false,"limit":3,"name":"红果串"}],"node":9,"sig":"erosion"},{"bands":3,"clock":5,"eff":5,"items":{"3":0,"4":1},"money":0,"next_at":16,"node":9,"sig":"stepped","vit":0}]

## cd_first

倒计时先到：先走到 26，再 26 → 16 → 9 → 1，侵蚀档 2，第 1 步同拍推进，行动时钟拨到第 2 步倒计时归零

人工调整：
- 自由模式、进阶九、种子 7、出生点 1；关猎手；体力抬到 9999
- 路 [9, 16, 26]（侵蚀带 [1, 2, 3]）标走过；侵蚀档拨到 -1；下一次推进挪远
- 路 [16, 9, 1]（侵蚀带 [2, 1, 0]）标走过；侵蚀档拨到 2；下一次推进挪远
- 下一次推进点摆到 4（第 1 步落脚那一拍 +0）
- 背包放 2 件能被侵蚀的道具，预置层数 [0, 0]（上限 3）
- 行动时钟从 3 拨到 31（倒计时剩 2，第 2 步归零）；侵蚀推进点跟着平移
- （记）地图连走的路 与布置相同
- （记）地图连走的路 与布置相同
- （先走）[9, 16, 26]：3 步，侵蚀 0 次

| 步 | 点 | 行动 | 有效行动点 | 推进前推进点 | 推进 | 时刻 | 已侵蚀档 | 下一推进点 | 深度（逐步 / 冻结） | 侵蚀道具（逐步 / 冻结） | 体力 | 金币 | 道具余层 | 状态 | 差 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 16 | 1 | 32 | 32 | 1 | same | 2 → 3 | 44 | 1 / 0 | 0 / 0 | 2 | 0 | 6 | known | — |
| 2 | 9 | 1 | 33 | 44 | 0 | after（11 拍） | 3 → 3 | 44 | 2 / 1 | 2 / 0 | 3 | 0 | 5 | known | 漏报 |
| 3 | 1 | 1 | 34 | 44 | 0 | after（10 拍） | 3 → 3 | 44 | 3 / 2 | 2 / 2 | 4 | 0 | 5 | cut | — |

| 步 | 原浮窗（中） | 原浮窗（英） | 本卡（中） | 本卡（英） |
|---|---|---|---|---|
| 1 | 本次行动：倒计时 −1 / 耗时 1 · 距离 1 · 新地点 0 · 探索步 0 / 侵蚀：体力 −2 | This move: Countdown −1 / Time 1 · Distance 1 · New sites 0 · Exploration 0 / Erosion: Vitality −2 | 第 1 步 · 行动 1 · 深度 1 · 落脚同拍扩散 · 下次推进 44 · 不侵蚀道具 · 体力 −2 | Move 1 · cost 1 · depth 1 · spreads on landing · next spread at 44 · no item erosion · vitality −2 |
| 2 | 走 2 步：倒计时 −2 / 耗时 2 · 距离 2 · 新地点 0 · 探索步 0 / 侵蚀：体力 −5，进入后随机侵蚀一件随身道具 | 2 moves: Countdown −2 / Time 2 · Distance 2 · New sites 0 · Exploration 0 / Erosion: Vitality −5, Entering erodes a random carried item | 第 2 步 · 行动 1 · 深度 2 · 下次推进 44 · 一定侵蚀道具 · 体力 −3 | Move 2 · cost 1 · depth 2 · next spread at 44 · erodes an item · vitality −3 |
| 3 | 走 3 步：倒计时 −3 / 耗时 3 · 距离 3 · 新地点 0 · 探索步 0 / 侵蚀：体力 −9，进入后随机侵蚀一件随身道具 | 3 moves: Countdown −3 / Time 3 · Distance 3 · New sites 0 · Exploration 0 / Erosion: Vitality −9, Entering erodes a random carried item | 第 3 步 · 行动 1 · 不会走到 | Move 3 · cost 1 · not reached |

- 判：停在第 2 步（countdown），冻结起始档停在第 2 步（countdown）；逐步一定 1、可能 0 → **safe**；冻结一定 0 → none；误报 0、漏报 1；剩余层数 [3, 3]（合计 6）
- 一行：停在第 2 步（倒计时归零）：侵蚀道具，不会毁掉 / Stops at move 2 (countdown ends): erodes an item, none destroyed
- 开关关：{"why":"off"}；写坏：{"why":"invalid"}
- 反复预览：判两次相同 true，悬停两次相同 true，存档不变 true，随机流不变 true，侵蚀档与推进点不变 true，逐步悬停后局面不变 true
- 实走：走了 true，2 步，侵蚀道具 1 次，毁 0 件，阶段 DEFEATED；侵蚀档 3、推进点 44、体力 9994、金币 0
- 逐步核：第1步@16 档3/3 点44/44 中0/0 对, 第2步@9 档3/3 点44/44 中1/1 对
- 对得上：档 true、推进点 true、命中 true、停点 true、判 true
- 不预览对照：{"field":true,"hits":true,"log":true,"phase":true,"rng":true,"save":false,"save_diff":["/run_id"],"steps":true}
- 记录：[{"bands":3,"eff":32,"sig":"advanced"},{"depth":1,"items":[],"node":16,"sig":"erosion"},{"bands":3,"clock":32,"eff":32,"items":{"3":0,"4":0},"money":0,"next_at":44,"node":16,"sig":"stepped","vit":9997},{"depth":2,"items":[{"count":1,"destroyed":false,"limit":3,"name":"红果串"}],"node":9,"sig":"erosion"},{"bands":3,"clock":33,"eff":33,"items":{"3":0,"4":1},"money":0,"next_at":44,"node":9,"sig":"stepped","vit":9994}]

## exhausted

合格道具耗尽：先走到 26，再 26 → 16 → 9 → 1，侵蚀档 3（不推进），只有一件差 1 层的道具

人工调整：
- 自由模式、进阶九、种子 7、出生点 1；关猎手；体力抬到 9999
- 路 [9, 16, 26]（侵蚀带 [1, 2, 3]）标走过；侵蚀档拨到 -1；下一次推进挪远
- 路 [16, 9, 1]（侵蚀带 [2, 1, 0]）标走过；侵蚀档拨到 3；下一次推进挪远
- 背包放 1 件能被侵蚀的道具，预置层数 [2]（上限 3）
- （记）地图连走的路 与布置相同
- （记）地图连走的路 与布置相同
- （先走）[9, 16, 26]：3 步，侵蚀 0 次

| 步 | 点 | 行动 | 有效行动点 | 推进前推进点 | 推进 | 时刻 | 已侵蚀档 | 下一推进点 | 深度（逐步 / 冻结） | 侵蚀道具（逐步 / 冻结） | 体力 | 金币 | 道具余层 | 状态 | 差 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 16 | 1 | 4 | 100003 | 0 | after（99999 拍） | 3 → 3 | 100003 | 1 / 1 | 0 / 0 | 2 | 0 | 1 | known | — |
| 2 | 9 | 1 | 5 | 100003 | 0 | after（99998 拍） | 3 → 3 | 100003 | 2 / 2 | 2 / 2 | 3 | 0 | 0，耗尽 | known | — |
| 3 | 1 | 1 | 6 | 100003 | 0 | after（99997 拍） | 3 → 3 | 100003 | 3 / 3 | 2 / 2 | 4 | 0 | 0，耗尽 | known | — |

| 步 | 原浮窗（中） | 原浮窗（英） | 本卡（中） | 本卡（英） |
|---|---|---|---|---|
| 1 | 本次行动：倒计时 −1 / 耗时 1 · 距离 1 · 新地点 0 · 探索步 0 / 侵蚀：体力 −2 | This move: Countdown −1 / Time 1 · Distance 1 · New sites 0 · Exploration 0 / Erosion: Vitality −2 | 第 1 步 · 行动 1 · 深度 1 · 下次推进 100003 · 不侵蚀道具 · 体力 −2 | Move 1 · cost 1 · depth 1 · next spread at 100003 · no item erosion · vitality −2 |
| 2 | 走 2 步：倒计时 −2 / 耗时 2 · 距离 2 · 新地点 0 · 探索步 0 / 侵蚀：体力 −5，进入后随机侵蚀一件随身道具 | 2 moves: Countdown −2 / Time 2 · Distance 2 · New sites 0 · Exploration 0 / Erosion: Vitality −5, Entering erodes a random carried item | 第 2 步 · 行动 1 · 深度 2 · 下次推进 100003 · 一定侵蚀道具 · 体力 −3 · 合格道具已耗尽 | Move 2 · cost 1 · depth 2 · next spread at 100003 · erodes an item · vitality −3 · no item left to erode |
| 3 | 走 3 步：倒计时 −3 / 耗时 3 · 距离 3 · 新地点 0 · 探索步 0 / 侵蚀：体力 −9，进入后随机侵蚀一件随身道具 | 3 moves: Countdown −3 / Time 3 · Distance 3 · New sites 0 · Exploration 0 / Erosion: Vitality −9, Entering erodes a random carried item | 第 3 步 · 行动 1 · 深度 3 · 下次推进 100003 · 一定侵蚀道具 · 体力 −4 · 合格道具已耗尽 | Move 3 · cost 1 · depth 3 · next spread at 100003 · erodes an item · vitality −4 · no item left to erode |

- 判：停在第 3 步（end），冻结起始档停在第 3 步（end）；逐步一定 2、可能 0 → **sure**；冻结一定 2 → sure；误报 0、漏报 0；剩余层数 [1]（合计 1）
- 一行：会毁掉一件道具 / will destroy an item
- 开关关：{"why":"off"}；写坏：{"why":"invalid"}
- 反复预览：判两次相同 true，悬停两次相同 true，存档不变 true，随机流不变 true，侵蚀档与推进点不变 true，逐步悬停后局面不变 true
- 实走：走了 true，3 步，侵蚀道具 1 次，毁 1 件，阶段 ON_MAP；侵蚀档 3、推进点 100003、体力 9990、金币 0
- 逐步核：第1步@16 档3/3 点100003/100003 中0/0 对, 第2步@9 档3/3 点100003/100003 中1/1 对, 第3步@1 档3/3 点100003/100003 中0/1 对
- 对得上：档 true、推进点 true、命中 true、停点 true、判 true
- 不预览对照：{"field":true,"hits":true,"log":true,"phase":true,"rng":true,"save":false,"save_diff":["/run_id"],"steps":true}
- 记录：[{"depth":1,"items":[],"node":16,"sig":"erosion"},{"bands":3,"clock":4,"eff":4,"items":{"3":2},"money":0,"next_at":100003,"node":16,"sig":"stepped","vit":9997},{"sig":"destroyed","uid":3,"why":"erosion"},{"depth":2,"items":[{"count":3,"destroyed":true,"limit":3,"name":"蜜柚"}],"node":9,"sig":"erosion"},{"bands":3,"clock":5,"eff":5,"items":{},"money":0,"next_at":100003,"node":9,"sig":"stepped","vit":9994},{"depth":3,"items":[],"node":1,"sig":"erosion"},{"bands":3,"clock":6,"eff":6,"items":{},"money":0,"next_at":100003,"node":1,"sig":"stepped","vit":9990}]

