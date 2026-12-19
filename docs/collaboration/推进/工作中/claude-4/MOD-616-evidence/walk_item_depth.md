# MOD-616 连走毁物按逐步深度判（真实地图屏）

自由模式、进阶九、种子 7、出生点 1；关猎手。悬停 = 地图屏 `_on_node_hovered` 的原浮窗；走 = `walk_to` + `_walk_next`。

## deep_shallow

交深转浅：1 → 9 → 16，侵蚀档 3（深度 2 / 1），一件差 2 层（多报的最小路径）

- 布置：自由模式、进阶九、种子 7、出生点 1；关猎手；体力抬到 9999
- 布置：路 [9, 16]（侵蚀带 [1, 2]）标走过；侵蚀档拨到 3（各点深度 [2, 1]）；下一次推进挪远；地图连走的路 相同
- 布置：背包放 1 件能被侵蚀的道具，预置层数 [1]（上限 3）

| 步 | 点 | 侵蚀带 | 原浮窗（中） | 原浮窗（英） | 本卡（中） | 本卡（英） | 确定次数 | 前缀估算 |
|---|---|---|---|---|---|---|---|---|
| 1 | 9 | 1 | 本次行动：倒计时 −1 / 耗时 1 · 距离 1 · 新地点 1 · 探索步 1 / 侵蚀：体力 −3，进入后随机侵蚀一件随身道具 | This move: Countdown −1 / Time 1 · Distance 1 · New sites 1 · Exploration 1 / Erosion: Vitality −3, Entering erodes a random carried item | 侵蚀道具，不会毁掉 | erodes an item, none destroyed | 1 | 1 |
| 2 | 16 | 2 | 走 2 步：倒计时 −2 / 耗时 2 · 距离 2 · 新地点 2 · 探索步 2 / 侵蚀：体力 −5，进入后随机侵蚀一件随身道具 | 2 moves: Countdown −2 / Time 2 · Distance 2 · New sites 2 · Exploration 2 / Erosion: Vitality −5, Entering erodes a random carried item | 侵蚀道具，不会毁掉 | erodes an item, none destroyed | 1 | 2 |

逐步：9@["深2·2"], 16@["深1·0"]

- 判：剩余层数 [2]，停在第 2 步（end），确定侵蚀 1、可能再多 0 → **safe**；前缀估算 2 次 → maybe；多报 true
- 一行：侵蚀道具，不会毁掉 / erodes an item, none destroyed
- 开关关：{"why":"off"}；判两次相同 true，悬停两次相同 true，存档不变 true，随机流不变 true，look 不动局面 true
- 实走：走了 true，2 步，侵蚀 1 次，存活件加层 1，毁 0 件；停在 16；阶段 ON_MAP；随机流 {"counters":{"erosion":2},"seed":7}
- 对得上：次数 true、判 true、停点 true
- 记录：[{"items":[{"count":2,"destroyed":false,"limit":3,"name":"蜜柚"}],"node":9,"sig":"erosion"},{"node":9,"sig":"stepped"},{"items":[],"node":16,"sig":"erosion"},{"node":16,"sig":"stepped"}]

## shallow_deep

浅转深：先走到 26（不侵蚀），再 26 → 16 → 9 → 1，侵蚀档 3（深度 1 / 2 / 3），一件差 2 层

- 布置：自由模式、进阶九、种子 7、出生点 1；关猎手；体力抬到 9999
- 布置：路 [9, 16, 26]（侵蚀带 [1, 2, 3]）标走过；侵蚀档拨到 0（各点深度 [-1, -2, -3]）；下一次推进挪远；地图连走的路 相同
- 布置：路 [16, 9, 1]（侵蚀带 [2, 1, 0]）标走过；侵蚀档拨到 3（各点深度 [1, 2, 3]）；下一次推进挪远；地图连走的路 相同
- 布置：背包放 1 件能被侵蚀的道具，预置层数 [1]（上限 3）
- 先走 [9, 16, 26]：侵蚀 0 次、毁 0 件，停在 26

| 步 | 点 | 侵蚀带 | 原浮窗（中） | 原浮窗（英） | 本卡（中） | 本卡（英） | 确定次数 | 前缀估算 |
|---|---|---|---|---|---|---|---|---|
| 1 | 16 | 2 | 本次行动：倒计时 −1 / 耗时 1 · 距离 1 · 新地点 0 · 探索步 0 / 侵蚀：体力 −2 | This move: Countdown −1 / Time 1 · Distance 1 · New sites 0 · Exploration 0 / Erosion: Vitality −2 |  |  | 0 | 0 |
| 2 | 9 | 1 | 走 2 步：倒计时 −2 / 耗时 2 · 距离 2 · 新地点 0 · 探索步 0 / 侵蚀：体力 −5，进入后随机侵蚀一件随身道具 | 2 moves: Countdown −2 / Time 2 · Distance 2 · New sites 0 · Exploration 0 / Erosion: Vitality −5, Entering erodes a random carried item | 侵蚀道具，不会毁掉 | erodes an item, none destroyed | 1 | 1 |
| 3 | 1 | 0 | 走 3 步：倒计时 −3 / 耗时 3 · 距离 3 · 新地点 0 · 探索步 0 / 侵蚀：体力 −9，进入后随机侵蚀一件随身道具 | 3 moves: Countdown −3 / Time 3 · Distance 3 · New sites 0 · Exploration 0 / Erosion: Vitality −9, Entering erodes a random carried item | 会毁掉一件道具 | will destroy an item | 2 | 2 |

逐步：16@["深1·0"], 9@["深2·2"], 1@["深3·2"]

- 判：剩余层数 [2]，停在第 3 步（end），确定侵蚀 2、可能再多 0 → **sure**；前缀估算 2 次 → maybe；多报 false
- 一行：会毁掉一件道具 / will destroy an item
- 开关关：{"why":"off"}；判两次相同 true，悬停两次相同 true，存档不变 true，随机流不变 true，look 不动局面 true
- 实走：走了 true，3 步，侵蚀 2 次，存活件加层 0，毁 1 件；停在 1；阶段 ON_MAP；随机流 {"counters":{"erosion":3},"seed":7}
- 对得上：次数 true、判 true、停点 true
- 记录：[{"items":[],"node":16,"sig":"erosion"},{"node":16,"sig":"stepped"},{"items":[{"count":2,"destroyed":false,"limit":3,"name":"蜜柚"}],"node":9,"sig":"erosion"},{"node":9,"sig":"stepped"},{"sig":"destroyed","uid":3,"why":"erosion"},{"items":[{"count":3,"destroyed":true,"limit":3,"name":"蜜柚"}],"node":1,"sig":"erosion"},{"node":1,"sig":"stepped"}]

## back

折返：1 → 9 → 16（侵蚀档 3，9 上侵蚀一次），再折回 16 → 9 → 1（深度 2 / 3），按更新后的层数判

- 布置：自由模式、进阶九、种子 7、出生点 1；关猎手；体力抬到 9999
- 布置：路 [9, 16]（侵蚀带 [1, 2]）标走过；侵蚀档拨到 3（各点深度 [2, 1]）；下一次推进挪远；地图连走的路 相同
- 布置：背包放 1 件能被侵蚀的道具，预置层数 [1]（上限 3）
- 布置：路 [9, 1]（侵蚀带 [1, 0]）标走过；侵蚀档拨到 3（各点深度 [2, 3]）；下一次推进挪远；地图连走的路 相同
- 先走 [9, 16]：侵蚀 1 次、毁 0 件，停在 16

| 步 | 点 | 侵蚀带 | 原浮窗（中） | 原浮窗（英） | 本卡（中） | 本卡（英） | 确定次数 | 前缀估算 |
|---|---|---|---|---|---|---|---|---|
| 1 | 9 | 1 | 本次行动：倒计时 −1 / 耗时 1 · 距离 1 · 新地点 0 · 探索步 0 / 侵蚀：体力 −3，进入后随机侵蚀一件随身道具 | This move: Countdown −1 / Time 1 · Distance 1 · New sites 0 · Exploration 0 / Erosion: Vitality −3, Entering erodes a random carried item | 会毁掉一件道具 | will destroy an item | 1 | 1 |
| 2 | 1 | 0 | 走 2 步：倒计时 −2 / 耗时 2 · 距离 2 · 新地点 0 · 探索步 0 / 侵蚀：体力 −7，进入后随机侵蚀一件随身道具 | 2 moves: Countdown −2 / Time 2 · Distance 2 · New sites 0 · Exploration 0 / Erosion: Vitality −7, Entering erodes a random carried item | 会毁掉一件道具 | will destroy an item | 2 | 2 |

逐步：9@["深2·2"], 1@["深3·2"]

- 判：剩余层数 [1]，停在第 2 步（end），确定侵蚀 2、可能再多 0 → **sure**；前缀估算 2 次 → maybe；多报 false
- 一行：会毁掉一件道具 / will destroy an item
- 开关关：{"why":"off"}；判两次相同 true，悬停两次相同 true，存档不变 true，随机流不变 true，look 不动局面 true
- 实走：走了 true，2 步，侵蚀 1 次，存活件加层 0，毁 1 件；停在 1；阶段 ON_MAP；随机流 {"counters":{"erosion":4},"seed":7}
- 对得上：次数 true、判 true、停点 true
- 记录：[{"sig":"destroyed","uid":3,"why":"erosion"},{"items":[{"count":3,"destroyed":true,"limit":3,"name":"蜜柚"}],"node":9,"sig":"erosion"},{"node":9,"sig":"stepped"},{"items":[],"node":1,"sig":"erosion"},{"node":1,"sig":"stepped"}]

## stop_vit

中途停下：1 → 9 → 16 → 26，侵蚀档 4（深度 3 / 2 / 1），一件差 2 层，体力摆到第 1 步扣光

- 布置：自由模式、进阶九、种子 7、出生点 1；关猎手；体力抬到 9999
- 布置：路 [9, 16, 26]（侵蚀带 [1, 2, 3]）标走过；侵蚀档拨到 4（各点深度 [3, 2, 1]）；下一次推进挪远；地图连走的路 相同
- 布置：背包放 1 件能被侵蚀的道具，预置层数 [1]（上限 3）
- 布置：体力摆到 4（第 1 步扣光）

| 步 | 点 | 侵蚀带 | 原浮窗（中） | 原浮窗（英） | 本卡（中） | 本卡（英） | 确定次数 | 前缀估算 |
|---|---|---|---|---|---|---|---|---|
| 1 | 9 | 1 | 本次行动：倒计时 −1 / 耗时 1 · 距离 1 · 新地点 1 · 探索步 1 / 侵蚀：体力 −4，进入后随机侵蚀一件随身道具 | This move: Countdown −1 / Time 1 · Distance 1 · New sites 1 · Exploration 1 / Erosion: Vitality −4, Entering erodes a random carried item | 停在第 1 步（体力耗尽）：侵蚀道具，不会毁掉 | Stops at move 1 (out of vitality): erodes an item, none destroyed | 1 | 1 |
| 2 | 16 | 2 | 走 2 步：倒计时 −2 / 耗时 2 · 距离 2 · 新地点 2 · 探索步 2 / 侵蚀：体力 −4，进入后随机侵蚀一件随身道具 | 2 moves: Countdown −2 / Time 2 · Distance 2 · New sites 2 · Exploration 2 / Erosion: Vitality −4, Entering erodes a random carried item | 停在第 1 步（体力耗尽）：侵蚀道具，不会毁掉 | Stops at move 1 (out of vitality): erodes an item, none destroyed | 1 | 1 |
| 3 | 26 | 3 | 走 3 步：倒计时 −3 / 耗时 3 · 距离 3 · 新地点 3 · 探索步 3 / 侵蚀：体力 −4，进入后随机侵蚀一件随身道具 | 3 moves: Countdown −3 / Time 3 · Distance 3 · New sites 3 · Exploration 3 / Erosion: Vitality −4, Entering erodes a random carried item | 停在第 1 步（体力耗尽）：侵蚀道具，不会毁掉 | Stops at move 1 (out of vitality): erodes an item, none destroyed | 1 | 1 |

逐步：9@["深3·2"], 16@["深2·2"], 26@["深1·0"]

- 判：剩余层数 [2]，停在第 1 步（vitality），确定侵蚀 1、可能再多 0 → **safe**；前缀估算 1 次 → safe；多报 false
- 不停时：确定侵蚀 2 → sure
- 一行：停在第 1 步（体力耗尽）：侵蚀道具，不会毁掉 / Stops at move 1 (out of vitality): erodes an item, none destroyed
- 开关关：{"why":"off"}；判两次相同 true，悬停两次相同 true，存档不变 true，随机流不变 true，look 不动局面 true
- 实走：走了 true，1 步，侵蚀 1 次，存活件加层 1，毁 0 件；停在 9；阶段 DEFEATED；随机流 {"counters":{"erosion":1},"seed":7}
- 对得上：次数 true、判 true、停点 true
- 记录：[{"items":[{"count":2,"destroyed":false,"limit":3,"name":"蜜柚"}],"node":9,"sig":"erosion"},{"node":9,"sig":"stepped"}]

## empty

空背包：1 → 9 → 16，侵蚀档 3，背包没有能被侵蚀的道具

- 布置：自由模式、进阶九、种子 7、出生点 1；关猎手；体力抬到 9999
- 布置：路 [9, 16]（侵蚀带 [1, 2]）标走过；侵蚀档拨到 3（各点深度 [2, 1]）；下一次推进挪远；地图连走的路 相同

| 步 | 点 | 侵蚀带 | 原浮窗（中） | 原浮窗（英） | 本卡（中） | 本卡（英） | 确定次数 | 前缀估算 |
|---|---|---|---|---|---|---|---|---|
| 1 | 9 | 1 | 本次行动：倒计时 −1 / 耗时 1 · 距离 1 · 新地点 1 · 探索步 1 / 侵蚀：体力 −3，进入后随机侵蚀一件随身道具 | This move: Countdown −1 / Time 1 · Distance 1 · New sites 1 · Exploration 1 / Erosion: Vitality −3, Entering erodes a random carried item |  |  | 1 | 1 |
| 2 | 16 | 2 | 走 2 步：倒计时 −2 / 耗时 2 · 距离 2 · 新地点 2 · 探索步 2 / 侵蚀：体力 −5，进入后随机侵蚀一件随身道具 | 2 moves: Countdown −2 / Time 2 · Distance 2 · New sites 2 · Exploration 2 / Erosion: Vitality −5, Entering erodes a random carried item |  |  | 1 | 2 |

逐步：9@["深2·2"], 16@["深1·0"]

- 判：剩余层数 []，停在第 2 步（end），确定侵蚀 1、可能再多 0 → **none**；前缀估算 2 次 → none；多报 false
- 一行： / 
- 开关关：{"why":"off"}；判两次相同 true，悬停两次相同 true，存档不变 true，随机流不变 true，look 不动局面 true
- 实走：走了 true，2 步，侵蚀 0 次，存活件加层 0，毁 0 件；停在 16；阶段 ON_MAP；随机流 {"counters":{"erosion":2},"seed":7}
- 对得上：次数 true、判 true、停点 true
- 记录：[{"items":[],"node":9,"sig":"erosion"},{"node":9,"sig":"stepped"},{"items":[],"node":16,"sig":"erosion"},{"node":16,"sig":"stepped"}]

## pinned

不可侵蚀：同一条路，背包只有一件钉住的道具

- 布置：自由模式、进阶九、种子 7、出生点 1；关猎手；体力抬到 9999
- 布置：路 [9, 16]（侵蚀带 [1, 2]）标走过；侵蚀档拨到 3（各点深度 [2, 1]）；下一次推进挪远；地图连走的路 相同
- 布置：背包放一件钉住的道具（honey_pomelo，不可侵蚀 true）

| 步 | 点 | 侵蚀带 | 原浮窗（中） | 原浮窗（英） | 本卡（中） | 本卡（英） | 确定次数 | 前缀估算 |
|---|---|---|---|---|---|---|---|---|
| 1 | 9 | 1 | 本次行动：倒计时 −1 / 耗时 1 · 距离 1 · 新地点 1 · 探索步 1 / 侵蚀：体力 −3，进入后随机侵蚀一件随身道具 | This move: Countdown −1 / Time 1 · Distance 1 · New sites 1 · Exploration 1 / Erosion: Vitality −3, Entering erodes a random carried item |  |  | 1 | 1 |
| 2 | 16 | 2 | 走 2 步：倒计时 −2 / 耗时 2 · 距离 2 · 新地点 2 · 探索步 2 / 侵蚀：体力 −5，进入后随机侵蚀一件随身道具 | 2 moves: Countdown −2 / Time 2 · Distance 2 · New sites 2 · Exploration 2 / Erosion: Vitality −5, Entering erodes a random carried item |  |  | 1 | 2 |

逐步：9@["深2·2"], 16@["深1·0"]

- 判：剩余层数 []，停在第 2 步（end），确定侵蚀 1、可能再多 0 → **none**；前缀估算 2 次 → none；多报 false
- 一行： / 
- 开关关：{"why":"off"}；判两次相同 true，悬停两次相同 true，存档不变 true，随机流不变 true，look 不动局面 true
- 实走：走了 true，2 步，侵蚀 0 次，存活件加层 0，毁 0 件；停在 16；阶段 ON_MAP；随机流 {"counters":{"erosion":2},"seed":7}
- 对得上：次数 true、判 true、停点 true
- 记录：[{"items":[],"node":9,"sig":"erosion"},{"node":9,"sig":"stepped"},{"items":[],"node":16,"sig":"erosion"},{"node":16,"sig":"stepped"}]

## single

单件临界：同一条路，一件差 1 层（一次就毁）

- 布置：自由模式、进阶九、种子 7、出生点 1；关猎手；体力抬到 9999
- 布置：路 [9, 16]（侵蚀带 [1, 2]）标走过；侵蚀档拨到 3（各点深度 [2, 1]）；下一次推进挪远；地图连走的路 相同
- 布置：背包放 1 件能被侵蚀的道具，预置层数 [2]（上限 3）

| 步 | 点 | 侵蚀带 | 原浮窗（中） | 原浮窗（英） | 本卡（中） | 本卡（英） | 确定次数 | 前缀估算 |
|---|---|---|---|---|---|---|---|---|
| 1 | 9 | 1 | 本次行动：倒计时 −1 / 耗时 1 · 距离 1 · 新地点 1 · 探索步 1 / 侵蚀：体力 −3，进入后随机侵蚀一件随身道具 | This move: Countdown −1 / Time 1 · Distance 1 · New sites 1 · Exploration 1 / Erosion: Vitality −3, Entering erodes a random carried item | 会毁掉一件道具 | will destroy an item | 1 | 1 |
| 2 | 16 | 2 | 走 2 步：倒计时 −2 / 耗时 2 · 距离 2 · 新地点 2 · 探索步 2 / 侵蚀：体力 −5，进入后随机侵蚀一件随身道具 | 2 moves: Countdown −2 / Time 2 · Distance 2 · New sites 2 · Exploration 2 / Erosion: Vitality −5, Entering erodes a random carried item | 会毁掉一件道具 | will destroy an item | 1 | 2 |

逐步：9@["深2·2"], 16@["深1·0"]

- 判：剩余层数 [1]，停在第 2 步（end），确定侵蚀 1、可能再多 0 → **sure**；前缀估算 2 次 → maybe；多报 false
- 一行：会毁掉一件道具 / will destroy an item
- 开关关：{"why":"off"}；判两次相同 true，悬停两次相同 true，存档不变 true，随机流不变 true，look 不动局面 true
- 实走：走了 true，2 步，侵蚀 1 次，存活件加层 0，毁 1 件；停在 16；阶段 ON_MAP；随机流 {"counters":{"erosion":2},"seed":7}
- 对得上：次数 true、判 true、停点 true
- 记录：[{"sig":"destroyed","uid":3,"why":"erosion"},{"items":[{"count":3,"destroyed":true,"limit":3,"name":"蜜柚"}],"node":9,"sig":"erosion"},{"node":9,"sig":"stepped"},{"items":[],"node":16,"sig":"erosion"},{"node":16,"sig":"stepped"}]

## split2

多件分摊与集中：1 → 9 → 16，侵蚀档 4（两次），两件各差 2 层

- 布置：自由模式、进阶九、种子 7、出生点 1；关猎手；体力抬到 9999
- 布置：路 [9, 16]（侵蚀带 [1, 2]）标走过；侵蚀档拨到 4（各点深度 [3, 2]）；下一次推进挪远；地图连走的路 相同
- 布置：背包放 2 件能被侵蚀的道具，预置层数 [1, 1]（上限 3）

| 步 | 点 | 侵蚀带 | 原浮窗（中） | 原浮窗（英） | 本卡（中） | 本卡（英） | 确定次数 | 前缀估算 |
|---|---|---|---|---|---|---|---|---|
| 1 | 9 | 1 | 本次行动：倒计时 −1 / 耗时 1 · 距离 1 · 新地点 1 · 探索步 1 / 侵蚀：体力 −4，进入后随机侵蚀一件随身道具 | This move: Countdown −1 / Time 1 · Distance 1 · New sites 1 · Exploration 1 / Erosion: Vitality −4, Entering erodes a random carried item | 侵蚀道具，不会毁掉 | erodes an item, none destroyed | 1 | 1 |
| 2 | 16 | 2 | 走 2 步：倒计时 −2 / 耗时 2 · 距离 2 · 新地点 2 · 探索步 2 / 侵蚀：体力 −7，进入后随机侵蚀一件随身道具 | 2 moves: Countdown −2 / Time 2 · Distance 2 · New sites 2 · Exploration 2 / Erosion: Vitality −7, Entering erodes a random carried item | 可能毁掉一件道具 | may destroy an item | 2 | 2 |

逐步：9@["深3·2"], 16@["深2·2"]

- 判：剩余层数 [2, 2]，停在第 2 步（end），确定侵蚀 2、可能再多 0 → **maybe**；前缀估算 2 次 → maybe；多报 false
- 一行：可能毁掉一件道具 / may destroy an item
- 开关关：{"why":"off"}；判两次相同 true，悬停两次相同 true，存档不变 true，随机流不变 true，look 不动局面 true
- 实走：走了 true，2 步，侵蚀 2 次，存活件加层 0，毁 1 件；停在 16；阶段 ON_MAP；随机流 {"counters":{"erosion":2},"seed":7}
- 对得上：次数 true、判 true、停点 true
- 记录：[{"items":[{"count":2,"destroyed":false,"limit":3,"name":"红果串"}],"node":9,"sig":"erosion"},{"node":9,"sig":"stepped"},{"sig":"destroyed","uid":4,"why":"erosion"},{"items":[{"count":3,"destroyed":true,"limit":3,"name":"红果串"}],"node":16,"sig":"erosion"},{"node":16,"sig":"stepped"}]

## split3

多件三次：先走到 16（不侵蚀），再 16 → 9 → 1 → 7，侵蚀档 4（三次），两件各差 2 层

- 布置：自由模式、进阶九、种子 7、出生点 1；关猎手；体力抬到 9999
- 布置：路 [9, 16]（侵蚀带 [1, 2]）标走过；侵蚀档拨到 1（各点深度 [0, -1]）；下一次推进挪远；地图连走的路 相同
- 布置：路 [9, 1, 7]（侵蚀带 [1, 0, 0]）标走过；侵蚀档拨到 4（各点深度 [3, 4, 4]）；下一次推进挪远；地图连走的路 相同
- 布置：背包放 2 件能被侵蚀的道具，预置层数 [1, 1]（上限 3）
- 先走 [9, 16]：侵蚀 0 次、毁 0 件，停在 16

| 步 | 点 | 侵蚀带 | 原浮窗（中） | 原浮窗（英） | 本卡（中） | 本卡（英） | 确定次数 | 前缀估算 |
|---|---|---|---|---|---|---|---|---|
| 1 | 9 | 1 | 本次行动：倒计时 −1 / 耗时 1 · 距离 1 · 新地点 0 · 探索步 0 / 侵蚀：体力 −4，进入后随机侵蚀一件随身道具 | This move: Countdown −1 / Time 1 · Distance 1 · New sites 0 · Exploration 0 / Erosion: Vitality −4, Entering erodes a random carried item | 侵蚀道具，不会毁掉 | erodes an item, none destroyed | 1 | 1 |
| 2 | 1 | 0 | 走 2 步：倒计时 −2 / 耗时 2 · 距离 2 · 新地点 0 · 探索步 0 / 侵蚀：体力 −9，进入后随机侵蚀一件随身道具 | 2 moves: Countdown −2 / Time 2 · Distance 2 · New sites 0 · Exploration 0 / Erosion: Vitality −9, Entering erodes a random carried item | 可能毁掉一件道具 | may destroy an item | 2 | 2 |
| 3 | 7 | 0 | 走 3 步：倒计时 −3 / 耗时 3 · 距离 3 · 新地点 1 · 探索步 1 / 侵蚀：体力 −14，进入后随机侵蚀一件随身道具 | 3 moves: Countdown −3 / Time 3 · Distance 3 · New sites 1 · Exploration 1 / Erosion: Vitality −14, Entering erodes a random carried item | 会毁掉一件道具 | will destroy an item | 3 | 3 |

逐步：9@["深3·2"], 1@["深4·2"], 7@["深4·2"]

- 判：剩余层数 [2, 2]，停在第 3 步（end），确定侵蚀 3、可能再多 0 → **sure**；前缀估算 3 次 → maybe；多报 false
- 一行：会毁掉一件道具 / will destroy an item
- 开关关：{"why":"off"}；判两次相同 true，悬停两次相同 true，存档不变 true，随机流不变 true，look 不动局面 true
- 实走：走了 true，3 步，侵蚀 3 次，存活件加层 1，毁 1 件；停在 7；阶段 ON_MAP；随机流 {"counters":{"erosion":4},"seed":7}
- 对得上：次数 true、判 true、停点 true
- 记录：[{"items":[{"count":2,"destroyed":false,"limit":3,"name":"红果串"}],"node":9,"sig":"erosion"},{"node":9,"sig":"stepped"},{"sig":"destroyed","uid":4,"why":"erosion"},{"items":[{"count":3,"destroyed":true,"limit":3,"name":"红果串"}],"node":1,"sig":"erosion"},{"node":1,"sig":"stepped"},{"items":[{"count":2,"destroyed":false,"limit":3,"name":"蜜柚"}],"node":7,"sig":"erosion"},{"node":7,"sig":"stepped"}]

## gone

毁后移出：1 → 9 → 16，侵蚀档 4（两次），一件差 1 层、一件差 3 层

- 布置：自由模式、进阶九、种子 7、出生点 1；关猎手；体力抬到 9999
- 布置：路 [9, 16]（侵蚀带 [1, 2]）标走过；侵蚀档拨到 4（各点深度 [3, 2]）；下一次推进挪远；地图连走的路 相同
- 布置：背包放 2 件能被侵蚀的道具，预置层数 [2, 0]（上限 3）

| 步 | 点 | 侵蚀带 | 原浮窗（中） | 原浮窗（英） | 本卡（中） | 本卡（英） | 确定次数 | 前缀估算 |
|---|---|---|---|---|---|---|---|---|
| 1 | 9 | 1 | 本次行动：倒计时 −1 / 耗时 1 · 距离 1 · 新地点 1 · 探索步 1 / 侵蚀：体力 −4，进入后随机侵蚀一件随身道具 | This move: Countdown −1 / Time 1 · Distance 1 · New sites 1 · Exploration 1 / Erosion: Vitality −4, Entering erodes a random carried item | 可能毁掉一件道具 | may destroy an item | 1 | 1 |
| 2 | 16 | 2 | 走 2 步：倒计时 −2 / 耗时 2 · 距离 2 · 新地点 2 · 探索步 2 / 侵蚀：体力 −7，进入后随机侵蚀一件随身道具 | 2 moves: Countdown −2 / Time 2 · Distance 2 · New sites 2 · Exploration 2 / Erosion: Vitality −7, Entering erodes a random carried item | 可能毁掉一件道具 | may destroy an item | 2 | 2 |

逐步：9@["深3·2"], 16@["深2·2"]

- 判：剩余层数 [1, 3]，停在第 2 步（end），确定侵蚀 2、可能再多 0 → **maybe**；前缀估算 2 次 → maybe；多报 false
- 一行：可能毁掉一件道具 / may destroy an item
- 开关关：{"why":"off"}；判两次相同 true，悬停两次相同 true，存档不变 true，随机流不变 true，look 不动局面 true
- 实走：走了 true，2 步，侵蚀 2 次，存活件加层 2，毁 0 件；停在 16；阶段 ON_MAP；随机流 {"counters":{"erosion":2},"seed":7}
- 对得上：次数 true、判 true、停点 true
- 记录：[{"items":[{"count":1,"destroyed":false,"limit":3,"name":"红果串"}],"node":9,"sig":"erosion"},{"node":9,"sig":"stepped"},{"items":[{"count":2,"destroyed":false,"limit":3,"name":"红果串"}],"node":16,"sig":"erosion"},{"node":16,"sig":"stepped"}]

## 多报搜表（链 1 → 9 → 16 → 26 → 22）

最小多报：{"depths":[2,1],"eroded":3,"exact":"safe","k":1,"lefts":[2],"n":2,"over":true,"pre":"maybe","prefix":2}

| 步数 | 侵蚀档 | 各步深度 | 逐步确定次数 | 前缀估算次数 | 剩余层数 | 逐步判 | 前缀判 | 多报 |
|---|---|---|---|---|---|---|---|---|
| 1 | 0 | [-1] | 0 | 0 | [1] | none | none |  |
| 1 | 0 | [-1] | 0 | 0 | [2] | none | none |  |
| 1 | 0 | [-1] | 0 | 0 | [3] | none | none |  |
| 1 | 0 | [-1] | 0 | 0 | [2, 2] | none | none |  |
| 1 | 0 | [-1] | 0 | 0 | [3, 3] | none | none |  |
| 1 | 1 | [0] | 0 | 0 | [1] | none | none |  |
| 1 | 1 | [0] | 0 | 0 | [2] | none | none |  |
| 1 | 1 | [0] | 0 | 0 | [3] | none | none |  |
| 1 | 1 | [0] | 0 | 0 | [2, 2] | none | none |  |
| 1 | 1 | [0] | 0 | 0 | [3, 3] | none | none |  |
| 1 | 2 | [1] | 0 | 0 | [1] | none | none |  |
| 1 | 2 | [1] | 0 | 0 | [2] | none | none |  |
| 1 | 2 | [1] | 0 | 0 | [3] | none | none |  |
| 1 | 2 | [1] | 0 | 0 | [2, 2] | none | none |  |
| 1 | 2 | [1] | 0 | 0 | [3, 3] | none | none |  |
| 1 | 3 | [2] | 1 | 1 | [1] | sure | maybe |  |
| 1 | 3 | [2] | 1 | 1 | [2] | safe | safe |  |
| 1 | 3 | [2] | 1 | 1 | [3] | safe | safe |  |
| 1 | 3 | [2] | 1 | 1 | [2, 2] | safe | safe |  |
| 1 | 3 | [2] | 1 | 1 | [3, 3] | safe | safe |  |
| 1 | 4 | [3] | 1 | 1 | [1] | sure | maybe |  |
| 1 | 4 | [3] | 1 | 1 | [2] | safe | safe |  |
| 1 | 4 | [3] | 1 | 1 | [3] | safe | safe |  |
| 1 | 4 | [3] | 1 | 1 | [2, 2] | safe | safe |  |
| 1 | 4 | [3] | 1 | 1 | [3, 3] | safe | safe |  |
| 2 | 0 | [-1, -1] | 0 | 0 | [1] | none | none |  |
| 2 | 0 | [-1, -1] | 0 | 0 | [2] | none | none |  |
| 2 | 0 | [-1, -1] | 0 | 0 | [3] | none | none |  |
| 2 | 0 | [-1, -1] | 0 | 0 | [2, 2] | none | none |  |
| 2 | 0 | [-1, -1] | 0 | 0 | [3, 3] | none | none |  |
| 2 | 1 | [0, -1] | 0 | 0 | [1] | none | none |  |
| 2 | 1 | [0, -1] | 0 | 0 | [2] | none | none |  |
| 2 | 1 | [0, -1] | 0 | 0 | [3] | none | none |  |
| 2 | 1 | [0, -1] | 0 | 0 | [2, 2] | none | none |  |
| 2 | 1 | [0, -1] | 0 | 0 | [3, 3] | none | none |  |
| 2 | 2 | [1, 0] | 0 | 0 | [1] | none | none |  |
| 2 | 2 | [1, 0] | 0 | 0 | [2] | none | none |  |
| 2 | 2 | [1, 0] | 0 | 0 | [3] | none | none |  |
| 2 | 2 | [1, 0] | 0 | 0 | [2, 2] | none | none |  |
| 2 | 2 | [1, 0] | 0 | 0 | [3, 3] | none | none |  |
| 2 | 3 | [2, 1] | 1 | 2 | [1] | sure | maybe |  |
| 2 | 3 | [2, 1] | 1 | 2 | [2] | safe | maybe | 是 |
| 2 | 3 | [2, 1] | 1 | 2 | [3] | safe | safe |  |
| 2 | 3 | [2, 1] | 1 | 2 | [2, 2] | safe | maybe | 是 |
| 2 | 3 | [2, 1] | 1 | 2 | [3, 3] | safe | safe |  |
| 2 | 4 | [3, 2] | 2 | 2 | [1] | sure | maybe |  |
| 2 | 4 | [3, 2] | 2 | 2 | [2] | sure | maybe |  |
| 2 | 4 | [3, 2] | 2 | 2 | [3] | safe | safe |  |
| 2 | 4 | [3, 2] | 2 | 2 | [2, 2] | maybe | maybe |  |
| 2 | 4 | [3, 2] | 2 | 2 | [3, 3] | safe | safe |  |
| 3 | 0 | [-1, -1, -1] | 0 | 0 | [1] | none | none |  |
| 3 | 0 | [-1, -1, -1] | 0 | 0 | [2] | none | none |  |
| 3 | 0 | [-1, -1, -1] | 0 | 0 | [3] | none | none |  |
| 3 | 0 | [-1, -1, -1] | 0 | 0 | [2, 2] | none | none |  |
| 3 | 0 | [-1, -1, -1] | 0 | 0 | [3, 3] | none | none |  |
| 3 | 1 | [0, -1, -1] | 0 | 0 | [1] | none | none |  |
| 3 | 1 | [0, -1, -1] | 0 | 0 | [2] | none | none |  |
| 3 | 1 | [0, -1, -1] | 0 | 0 | [3] | none | none |  |
| 3 | 1 | [0, -1, -1] | 0 | 0 | [2, 2] | none | none |  |
| 3 | 1 | [0, -1, -1] | 0 | 0 | [3, 3] | none | none |  |
| 3 | 2 | [1, 0, -1] | 0 | 0 | [1] | none | none |  |
| 3 | 2 | [1, 0, -1] | 0 | 0 | [2] | none | none |  |
| 3 | 2 | [1, 0, -1] | 0 | 0 | [3] | none | none |  |
| 3 | 2 | [1, 0, -1] | 0 | 0 | [2, 2] | none | none |  |
| 3 | 2 | [1, 0, -1] | 0 | 0 | [3, 3] | none | none |  |
| 3 | 3 | [2, 1, 0] | 1 | 3 | [1] | sure | maybe |  |
| 3 | 3 | [2, 1, 0] | 1 | 3 | [2] | safe | maybe | 是 |
| 3 | 3 | [2, 1, 0] | 1 | 3 | [3] | safe | maybe | 是 |
| 3 | 3 | [2, 1, 0] | 1 | 3 | [2, 2] | safe | maybe | 是 |
| 3 | 3 | [2, 1, 0] | 1 | 3 | [3, 3] | safe | maybe | 是 |
| 3 | 4 | [3, 2, 1] | 2 | 3 | [1] | sure | maybe |  |
| 3 | 4 | [3, 2, 1] | 2 | 3 | [2] | sure | maybe |  |
| 3 | 4 | [3, 2, 1] | 2 | 3 | [3] | safe | maybe | 是 |
| 3 | 4 | [3, 2, 1] | 2 | 3 | [2, 2] | maybe | maybe |  |
| 3 | 4 | [3, 2, 1] | 2 | 3 | [3, 3] | safe | maybe | 是 |
| 4 | 0 | [-1, -1, -1, -1] | 0 | 0 | [1] | none | none |  |
| 4 | 0 | [-1, -1, -1, -1] | 0 | 0 | [2] | none | none |  |
| 4 | 0 | [-1, -1, -1, -1] | 0 | 0 | [3] | none | none |  |
| 4 | 0 | [-1, -1, -1, -1] | 0 | 0 | [2, 2] | none | none |  |
| 4 | 0 | [-1, -1, -1, -1] | 0 | 0 | [3, 3] | none | none |  |
| 4 | 1 | [0, -1, -1, -1] | 0 | 0 | [1] | none | none |  |
| 4 | 1 | [0, -1, -1, -1] | 0 | 0 | [2] | none | none |  |
| 4 | 1 | [0, -1, -1, -1] | 0 | 0 | [3] | none | none |  |
| 4 | 1 | [0, -1, -1, -1] | 0 | 0 | [2, 2] | none | none |  |
| 4 | 1 | [0, -1, -1, -1] | 0 | 0 | [3, 3] | none | none |  |
| 4 | 2 | [1, 0, -1, -1] | 0 | 0 | [1] | none | none |  |
| 4 | 2 | [1, 0, -1, -1] | 0 | 0 | [2] | none | none |  |
| 4 | 2 | [1, 0, -1, -1] | 0 | 0 | [3] | none | none |  |
| 4 | 2 | [1, 0, -1, -1] | 0 | 0 | [2, 2] | none | none |  |
| 4 | 2 | [1, 0, -1, -1] | 0 | 0 | [3, 3] | none | none |  |
| 4 | 3 | [2, 1, 0, 0] | 1 | 4 | [1] | sure | maybe |  |
| 4 | 3 | [2, 1, 0, 0] | 1 | 4 | [2] | safe | maybe | 是 |
| 4 | 3 | [2, 1, 0, 0] | 1 | 4 | [3] | safe | maybe | 是 |
| 4 | 3 | [2, 1, 0, 0] | 1 | 4 | [2, 2] | safe | maybe | 是 |
| 4 | 3 | [2, 1, 0, 0] | 1 | 4 | [3, 3] | safe | maybe | 是 |
| 4 | 4 | [3, 2, 1, 1] | 2 | 4 | [1] | sure | maybe |  |
| 4 | 4 | [3, 2, 1, 1] | 2 | 4 | [2] | sure | maybe |  |
| 4 | 4 | [3, 2, 1, 1] | 2 | 4 | [3] | safe | maybe | 是 |
| 4 | 4 | [3, 2, 1, 1] | 2 | 4 | [2, 2] | maybe | maybe |  |
| 4 | 4 | [3, 2, 1, 1] | 2 | 4 | [3, 3] | safe | maybe | 是 |

## 小例枚举

| 剩余层数 | 次数 | 逐步判 | 合法序列 | 最少毁 | 最多毁 | 至少毁一件的概率 | 对得上 |
|---|---|---|---|---|---|---|---|
| [1] | 0 | none | 1 | 0 | 0 | 0.0000 | 是 |
| [1] | 1 | sure | 1 | 1 | 1 | 1.0000 | 是 |
| [1] | 2 | sure | 1 | 1 | 1 | 1.0000 | 是 |
| [1] | 3 | sure | 1 | 1 | 1 | 1.0000 | 是 |
| [1] | 4 | sure | 1 | 1 | 1 | 1.0000 | 是 |
| [1, 1] | 0 | none | 1 | 0 | 0 | 0.0000 | 是 |
| [1, 1] | 1 | sure | 2 | 1 | 1 | 1.0000 | 是 |
| [1, 1] | 2 | sure | 2 | 2 | 2 | 1.0000 | 是 |
| [1, 1] | 3 | sure | 2 | 2 | 2 | 1.0000 | 是 |
| [1, 1] | 4 | sure | 2 | 2 | 2 | 1.0000 | 是 |
| [1, 1, 1] | 0 | none | 1 | 0 | 0 | 0.0000 | 是 |
| [1, 1, 1] | 1 | sure | 3 | 1 | 1 | 1.0000 | 是 |
| [1, 1, 1] | 2 | sure | 6 | 2 | 2 | 1.0000 | 是 |
| [1, 1, 1] | 3 | sure | 6 | 3 | 3 | 1.0000 | 是 |
| [1, 1, 1] | 4 | sure | 6 | 3 | 3 | 1.0000 | 是 |
| [1, 1, 2] | 0 | none | 1 | 0 | 0 | 0.0000 | 是 |
| [1, 1, 2] | 1 | maybe | 3 | 0 | 1 | 0.6667 | 是 |
| [1, 1, 2] | 2 | sure | 7 | 1 | 2 | 1.0000 | 是 |
| [1, 1, 2] | 3 | sure | 12 | 2 | 2 | 1.0000 | 是 |
| [1, 1, 2] | 4 | sure | 12 | 3 | 3 | 1.0000 | 是 |
| [1, 1, 3] | 0 | none | 1 | 0 | 0 | 0.0000 | 是 |
| [1, 1, 3] | 1 | maybe | 3 | 0 | 1 | 0.6667 | 是 |
| [1, 1, 3] | 2 | maybe | 7 | 0 | 2 | 0.8889 | 是 |
| [1, 1, 3] | 3 | sure | 13 | 1 | 2 | 1.0000 | 是 |
| [1, 1, 3] | 4 | sure | 20 | 2 | 2 | 1.0000 | 是 |
| [1, 2] | 0 | none | 1 | 0 | 0 | 0.0000 | 是 |
| [1, 2] | 1 | maybe | 2 | 0 | 1 | 0.5000 | 是 |
| [1, 2] | 2 | sure | 3 | 1 | 1 | 1.0000 | 是 |
| [1, 2] | 3 | sure | 3 | 2 | 2 | 1.0000 | 是 |
| [1, 2] | 4 | sure | 3 | 2 | 2 | 1.0000 | 是 |
| [1, 2, 2] | 0 | none | 1 | 0 | 0 | 0.0000 | 是 |
| [1, 2, 2] | 1 | maybe | 3 | 0 | 1 | 0.3333 | 是 |
| [1, 2, 2] | 2 | maybe | 8 | 0 | 1 | 0.7778 | 是 |
| [1, 2, 2] | 3 | sure | 18 | 1 | 2 | 1.0000 | 是 |
| [1, 2, 2] | 4 | sure | 30 | 2 | 2 | 1.0000 | 是 |
| [1, 2, 3] | 0 | none | 1 | 0 | 0 | 0.0000 | 是 |
| [1, 2, 3] | 1 | maybe | 3 | 0 | 1 | 0.3333 | 是 |
| [1, 2, 3] | 2 | maybe | 8 | 0 | 1 | 0.6667 | 是 |
| [1, 2, 3] | 3 | maybe | 19 | 0 | 2 | 0.8889 | 是 |
| [1, 2, 3] | 4 | sure | 38 | 1 | 2 | 1.0000 | 是 |
| [1, 3] | 0 | none | 1 | 0 | 0 | 0.0000 | 是 |
| [1, 3] | 1 | maybe | 2 | 0 | 1 | 0.5000 | 是 |
| [1, 3] | 2 | maybe | 3 | 0 | 1 | 0.7500 | 是 |
| [1, 3] | 3 | sure | 4 | 1 | 1 | 1.0000 | 是 |
| [1, 3] | 4 | sure | 4 | 2 | 2 | 1.0000 | 是 |
| [1, 3, 3] | 0 | none | 1 | 0 | 0 | 0.0000 | 是 |
| [1, 3, 3] | 1 | maybe | 3 | 0 | 1 | 0.3333 | 是 |
| [1, 3, 3] | 2 | maybe | 8 | 0 | 1 | 0.5556 | 是 |
| [1, 3, 3] | 3 | maybe | 20 | 0 | 1 | 0.7778 | 是 |
| [1, 3, 3] | 4 | maybe | 46 | 0 | 2 | 0.9259 | 是 |
| [2] | 0 | none | 1 | 0 | 0 | 0.0000 | 是 |
| [2] | 1 | safe | 1 | 0 | 0 | 0.0000 | 是 |
| [2] | 2 | sure | 1 | 1 | 1 | 1.0000 | 是 |
| [2] | 3 | sure | 1 | 1 | 1 | 1.0000 | 是 |
| [2] | 4 | sure | 1 | 1 | 1 | 1.0000 | 是 |
| [2, 2] | 0 | none | 1 | 0 | 0 | 0.0000 | 是 |
| [2, 2] | 1 | safe | 2 | 0 | 0 | 0.0000 | 是 |
| [2, 2] | 2 | maybe | 4 | 0 | 1 | 0.5000 | 是 |
| [2, 2] | 3 | sure | 6 | 1 | 1 | 1.0000 | 是 |
| [2, 2] | 4 | sure | 6 | 2 | 2 | 1.0000 | 是 |
| [2, 2, 2] | 0 | none | 1 | 0 | 0 | 0.0000 | 是 |
| [2, 2, 2] | 1 | safe | 3 | 0 | 0 | 0.0000 | 是 |
| [2, 2, 2] | 2 | maybe | 9 | 0 | 1 | 0.3333 | 是 |
| [2, 2, 2] | 3 | maybe | 24 | 0 | 1 | 0.7778 | 是 |
| [2, 2, 2] | 4 | sure | 54 | 1 | 2 | 1.0000 | 是 |
| [2, 2, 3] | 0 | none | 1 | 0 | 0 | 0.0000 | 是 |
| [2, 2, 3] | 1 | safe | 3 | 0 | 0 | 0.0000 | 是 |
| [2, 2, 3] | 2 | maybe | 9 | 0 | 1 | 0.2222 | 是 |
| [2, 2, 3] | 3 | maybe | 25 | 0 | 1 | 0.5556 | 是 |
| [2, 2, 3] | 4 | maybe | 62 | 0 | 2 | 0.8519 | 是 |
| [2, 3] | 0 | none | 1 | 0 | 0 | 0.0000 | 是 |
| [2, 3] | 1 | safe | 2 | 0 | 0 | 0.0000 | 是 |
| [2, 3] | 2 | maybe | 4 | 0 | 1 | 0.2500 | 是 |
| [2, 3] | 3 | maybe | 7 | 0 | 1 | 0.6250 | 是 |
| [2, 3] | 4 | sure | 10 | 1 | 1 | 1.0000 | 是 |
| [2, 3, 3] | 0 | none | 1 | 0 | 0 | 0.0000 | 是 |
| [2, 3, 3] | 1 | safe | 3 | 0 | 0 | 0.0000 | 是 |
| [2, 3, 3] | 2 | maybe | 9 | 0 | 1 | 0.1111 | 是 |
| [2, 3, 3] | 3 | maybe | 26 | 0 | 1 | 0.3333 | 是 |
| [2, 3, 3] | 4 | maybe | 70 | 0 | 1 | 0.6296 | 是 |
| [3] | 0 | none | 1 | 0 | 0 | 0.0000 | 是 |
| [3] | 1 | safe | 1 | 0 | 0 | 0.0000 | 是 |
| [3] | 2 | safe | 1 | 0 | 0 | 0.0000 | 是 |
| [3] | 3 | sure | 1 | 1 | 1 | 1.0000 | 是 |
| [3] | 4 | sure | 1 | 1 | 1 | 1.0000 | 是 |
| [3, 3] | 0 | none | 1 | 0 | 0 | 0.0000 | 是 |
| [3, 3] | 1 | safe | 2 | 0 | 0 | 0.0000 | 是 |
| [3, 3] | 2 | safe | 4 | 0 | 0 | 0.0000 | 是 |
| [3, 3] | 3 | maybe | 8 | 0 | 1 | 0.2500 | 是 |
| [3, 3] | 4 | maybe | 14 | 0 | 1 | 0.6250 | 是 |
| [3, 3, 3] | 0 | none | 1 | 0 | 0 | 0.0000 | 是 |
| [3, 3, 3] | 1 | safe | 3 | 0 | 0 | 0.0000 | 是 |
| [3, 3, 3] | 2 | safe | 9 | 0 | 0 | 0.0000 | 是 |
| [3, 3, 3] | 3 | maybe | 27 | 0 | 1 | 0.1111 | 是 |
| [3, 3, 3] | 4 | maybe | 78 | 0 | 1 | 0.3333 | 是 |

枚举不一致：0
