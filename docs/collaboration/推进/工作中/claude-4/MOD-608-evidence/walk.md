# MOD-608 体力、倒计时与重进节点同时限制连走时的预览

真实游戏屏：自由模式、进阶九、种子 7、关猎手。路的中间点标走过、侵蚀推到满档（布置）；三类限制各摆到第几步到线。
每一场：地图屏真实悬停（中英，原浮窗 = 截断前）→ 本卡分段预览（中英 = 截断后）→ 再预览一次 → 地图屏点击连走（walk_to / _walk_next）。

### 体力先到（1 / 重进 2 / 倒计时 3）

- 布置：自由模式、进阶九、种子 7、出生点 4；关猎手
- 布置：路 [3, 11, 18]（类型 ["search", "search", "junction"]）标走过；侵蚀推到满档 4
- 布置：背包放 2 件可被侵蚀的道具，各预置侵蚀 1 / 3
- 布置：第 2 步的点 11（search）挂上「先回地图」
- 布置：已用行动拨到 30（倒计时上限 36、剩 3），第 3 步扣完归零
- 布置：每步累计扣体力 [5, 9, 12]，体力摆到 5（第 1 步扣光）
- 路 [3, 11, 18]；地图屏连走的路 [3, 11, 18]（一致 true）
- 体力 5，倒计时剩 3

| 步 | 点 | 类型 | 走过 | 累计行动 | 累计倒计时 | 累计体力 | 到线 | 可能 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 3 | search | true | 1 | 1 | 5 | vitality |  |

- 预测：第 1 步停，说了算的是 vitality；同一步到线 ["vitality"]；不计入的 { "steps": 2, "actions": 2, "countdown": 2, "vit": 0, "item_layer_full": 2, "item_layer_seg": 2, "item_loss_full": 0, "item_loss_seg": 0, "item_steps_full": 3 }
- 可被侵蚀的道具 2 件；最快 2 层到上限，这一段侵蚀道具的步 1
- 截断前 · 原悬停（中）：`[color=#8b93a1]走 3 步：[/color]倒计时 −3 // 耗时 3 · 距离 3 · 新地点 3 · 探索步 3 // [color=#fa8a86]侵蚀：[/color]体力 −5，进入后随机侵蚀一件随身道具`
- 截断前 · 原悬停（英）：`[color=#8b93a1]3 moves: [/color]Countdown −3 // Time 3 · Distance 3 · New sites 3 · Exploration 3 // [color=#fa8a86]Erosion: [/color]Vitality −5, Entering erodes a random carried item`
- 截断后 · 本卡（中）：`停在第 1 步：体力耗尽 // [color=@dim]本次行动：[/color]倒计时 −1 // 耗时 1 · 距离 1 · 新地点 1 · 探索步 1 // [color=@danger]侵蚀：[/color]体力 −5，进入后随机侵蚀一件随身道具 // 之后 2 步不计入这一段`
- 截断后 · 本卡（英）：`Stops at move 1: vitality runs out // [color=@dim]This move: [/color]Countdown −1 // Time 1 · Distance 1 · New sites 1 · Exploration 1 // [color=@danger]Erosion: [/color]Vitality −5, Entering erodes a random carried item // The 2 moves after it are not counted`
- 预览两次一致 true，存档不变 true，随机流不变 true，语言还原 true
- 点击连走：走了 1 步，停在 3；阶段 DEFEATED、屏 RESULT、原因 `erosion`
- 实际：行动 1、倒计时 1、体力 −5、道具侵蚀 +1 层、损毁 0 件
- 核：停点 true，行动 true，倒计时 true，体力 true
- 信号先后：phase DEFEATED erosion → defeated erosion → stepped 3 step → screen RESULT

### 重进先到（重进 1 / 体力 2 / 倒计时 3）

- 布置：自由模式、进阶九、种子 7、出生点 4；关猎手
- 布置：路 [3, 11, 18]（类型 ["search", "search", "junction"]）标走过；侵蚀推到满档 4
- 布置：背包放 2 件可被侵蚀的道具，各预置侵蚀 1 / 3
- 布置：第 1 步的点 3（search）挂上「先回地图」
- 布置：已用行动拨到 30（倒计时上限 36、剩 3），第 3 步扣完归零
- 布置：每步累计扣体力 [5, 9, 12]，体力摆到 9（第 2 步扣光）
- 路 [3, 11, 18]；地图屏连走的路 [3, 11, 18]（一致 true）
- 体力 9，倒计时剩 3

| 步 | 点 | 类型 | 走过 | 累计行动 | 累计倒计时 | 累计体力 | 到线 | 可能 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 3 | search | true | 1 | 1 | 5 | revisit_event |  |

- 预测：第 1 步停，说了算的是 revisit_event；同一步到线 ["revisit_event"]；不计入的 { "steps": 2, "actions": 2, "countdown": 2, "vit": 4, "item_layer_full": 2, "item_layer_seg": 2, "item_loss_full": 0, "item_loss_seg": 0, "item_steps_full": 3 }
- 可被侵蚀的道具 2 件；最快 2 层到上限，这一段侵蚀道具的步 1
- 截断前 · 原悬停（中）：`[color=#8b93a1]走 3 步：[/color]倒计时 −3 // 耗时 3 · 距离 3 · 新地点 3 · 探索步 3 // [color=#fa8a86]侵蚀：[/color]体力 −9，进入后随机侵蚀一件随身道具`
- 截断前 · 原悬停（英）：`[color=#8b93a1]3 moves: [/color]Countdown −3 // Time 3 · Distance 3 · New sites 3 · Exploration 3 // [color=#fa8a86]Erosion: [/color]Vitality −9, Entering erodes a random carried item`
- 截断后 · 本卡（中）：`停在第 1 步：回到先回地图的点，事件再弹 // [color=@dim]本次行动：[/color]倒计时 −1 // 耗时 1 · 距离 1 · 新地点 1 · 探索步 1 // [color=@danger]侵蚀：[/color]体力 −5，进入后随机侵蚀一件随身道具 // 之后 2 步不计入这一段`
- 截断后 · 本卡（英）：`Stops at move 1: the event you left reopens // [color=@dim]This move: [/color]Countdown −1 // Time 1 · Distance 1 · New sites 1 · Exploration 1 // [color=@danger]Erosion: [/color]Vitality −5, Entering erodes a random carried item // The 2 moves after it are not counted`
- 预览两次一致 true，存档不变 true，随机流不变 true，语言还原 true
- 点击连走：走了 1 步，停在 3；阶段 ON_MAP、屏 EVENT、原因 ``
- 实际：行动 1、倒计时 1、体力 −5、道具侵蚀 +1 层、损毁 0 件
- 核：停点 true，行动 true，倒计时 true，体力 true
- 信号先后：stepped 3 step → screen EVENT

### 倒计时先到（倒计时 1 / 重进 2 / 体力 3）

- 布置：自由模式、进阶九、种子 7、出生点 4；关猎手
- 布置：路 [3, 11, 18]（类型 ["search", "search", "junction"]）标走过；侵蚀推到满档 4
- 布置：背包放 2 件可被侵蚀的道具，各预置侵蚀 1 / 3
- 布置：第 2 步的点 11（search）挂上「先回地图」
- 布置：已用行动拨到 32（倒计时上限 36、剩 1），第 1 步扣完归零
- 布置：每步累计扣体力 [5, 9, 12]，体力摆到 12（第 3 步扣光）
- 路 [3, 11, 18]；地图屏连走的路 [3, 11, 18]（一致 true）
- 体力 12，倒计时剩 1

| 步 | 点 | 类型 | 走过 | 累计行动 | 累计倒计时 | 累计体力 | 到线 | 可能 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 3 | search | true | 1 | 1 | 5 | countdown |  |

- 预测：第 1 步停，说了算的是 countdown；同一步到线 ["countdown"]；不计入的 { "steps": 2, "actions": 2, "countdown": 2, "vit": 7, "item_layer_full": 2, "item_layer_seg": 2, "item_loss_full": 0, "item_loss_seg": 0, "item_steps_full": 3 }
- 可被侵蚀的道具 2 件；最快 2 层到上限，这一段侵蚀道具的步 1
- 截断前 · 原悬停（中）：`[color=#8b93a1]走 3 步：[/color]倒计时 −3 // 耗时 3 · 距离 3 · 新地点 3 · 探索步 3 // [color=#fa8a86]侵蚀：[/color]体力 −12，进入后随机侵蚀一件随身道具`
- 截断前 · 原悬停（英）：`[color=#8b93a1]3 moves: [/color]Countdown −3 // Time 3 · Distance 3 · New sites 3 · Exploration 3 // [color=#fa8a86]Erosion: [/color]Vitality −12, Entering erodes a random carried item`
- 截断后 · 本卡（中）：`停在第 1 步：倒计时归零 // [color=@dim]本次行动：[/color]倒计时 −1 // 耗时 1 · 距离 1 · 新地点 1 · 探索步 1 // [color=@danger]侵蚀：[/color]体力 −5，进入后随机侵蚀一件随身道具 // 之后 2 步不计入这一段`
- 截断后 · 本卡（英）：`Stops at move 1: countdown hits zero // [color=@dim]This move: [/color]Countdown −1 // Time 1 · Distance 1 · New sites 1 · Exploration 1 // [color=@danger]Erosion: [/color]Vitality −5, Entering erodes a random carried item // The 2 moves after it are not counted`
- 预览两次一致 true，存档不变 true，随机流不变 true，语言还原 true
- 点击连走：走了 1 步，停在 3；阶段 DEFEATED、屏 RESULT、原因 `time_out`
- 实际：行动 1、倒计时 1、体力 −5、道具侵蚀 +1 层、损毁 0 件
- 核：停点 true，行动 true，倒计时 true，体力 true
- 信号先后：phase DEFEATED time_out → stepped 3 step → screen RESULT

### 同一步撞线：三类都在第 2 步

- 布置：自由模式、进阶九、种子 7、出生点 4；关猎手
- 布置：路 [3, 11, 18]（类型 ["search", "search", "junction"]）标走过；侵蚀推到满档 4
- 布置：背包放 2 件可被侵蚀的道具，各预置侵蚀 1 / 3
- 布置：第 2 步的点 11（search）挂上「先回地图」
- 布置：已用行动拨到 31（倒计时上限 36、剩 2），第 2 步扣完归零
- 布置：每步累计扣体力 [5, 9, 12]，体力摆到 9（第 2 步扣光）
- 路 [3, 11, 18]；地图屏连走的路 [3, 11, 18]（一致 true）
- 体力 9，倒计时剩 2

| 步 | 点 | 类型 | 走过 | 累计行动 | 累计倒计时 | 累计体力 | 到线 | 可能 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 3 | search | true | 1 | 1 | 5 |  |  |
| 2 | 11 | search | true | 2 | 2 | 9 | vitality, revisit_event, countdown | loss_maybe |

- 预测：第 2 步停，说了算的是 vitality；同一步到线 ["vitality", "revisit_event", "countdown"]；不计入的 { "steps": 1, "actions": 1, "countdown": 1, "vit": 0, "item_layer_full": 2, "item_layer_seg": 2, "item_loss_full": 0, "item_loss_seg": 0, "item_steps_full": 3 }
- 可被侵蚀的道具 2 件；最快 2 层到上限，这一段侵蚀道具的步 2
- 截断前 · 原悬停（中）：`[color=#8b93a1]走 3 步：[/color]倒计时 −3 // 耗时 3 · 距离 3 · 新地点 3 · 探索步 3 // [color=#fa8a86]侵蚀：[/color]体力 −9，进入后随机侵蚀一件随身道具`
- 截断前 · 原悬停（英）：`[color=#8b93a1]3 moves: [/color]Countdown −3 // Time 3 · Distance 3 · New sites 3 · Exploration 3 // [color=#fa8a86]Erosion: [/color]Vitality −9, Entering erodes a random carried item`
- 截断后 · 本卡（中）：`停在第 2 步：体力耗尽 // [color=@dim]走 2 步：[/color]倒计时 −2 // 耗时 2 · 距离 2 · 新地点 2 · 探索步 2 // [color=@danger]侵蚀：[/color]体力 −9，进入后随机侵蚀一件随身道具 // 同一步也到线、不再生效：回到先回地图的点，事件再弹，倒计时归零 // 之后 1 步不计入这一段 // 可能：毁掉一件道具`
- 截断后 · 本卡（英）：`Stops at move 2: vitality runs out // [color=@dim]2 moves: [/color]Countdown −2 // Time 2 · Distance 2 · New sites 2 · Exploration 2 // [color=@danger]Erosion: [/color]Vitality −9, Entering erodes a random carried item // Also reached on that move, no effect: the event you left reopens, countdown hits zero // The 1 moves after it are not counted // Maybe: destroys an item`
- 预览两次一致 true，存档不变 true，随机流不变 true，语言还原 true
- 点击连走：走了 2 步，停在 11；阶段 DEFEATED、屏 RESULT、原因 `erosion`
- 实际：行动 2、倒计时 2、体力 −9、道具侵蚀 -1 层、损毁 1 件
- 核：停点 true，行动 true，倒计时 true，体力 true
- 信号先后：stepped 3 step → screen MAP → phase DEFEATED erosion → defeated erosion → stepped 11 step → screen RESULT

### 同一步撞线：体力 + 倒计时（第 2 步）

- 布置：自由模式、进阶九、种子 7、出生点 4；关猎手
- 布置：路 [3, 11, 18]（类型 ["search", "search", "junction"]）标走过；侵蚀推到满档 4
- 布置：背包放 2 件可被侵蚀的道具，各预置侵蚀 1 / 3
- 布置：已用行动拨到 31（倒计时上限 36、剩 2），第 2 步扣完归零
- 布置：每步累计扣体力 [5, 9, 12]，体力摆到 9（第 2 步扣光）
- 路 [3, 11, 18]；地图屏连走的路 [3, 11, 18]（一致 true）
- 体力 9，倒计时剩 2

| 步 | 点 | 类型 | 走过 | 累计行动 | 累计倒计时 | 累计体力 | 到线 | 可能 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 3 | search | true | 1 | 1 | 5 |  |  |
| 2 | 11 | search | true | 2 | 2 | 9 | vitality, countdown | loss_maybe |

- 预测：第 2 步停，说了算的是 vitality；同一步到线 ["vitality", "countdown"]；不计入的 { "steps": 1, "actions": 1, "countdown": 1, "vit": 0, "item_layer_full": 2, "item_layer_seg": 2, "item_loss_full": 0, "item_loss_seg": 0, "item_steps_full": 3 }
- 可被侵蚀的道具 2 件；最快 2 层到上限，这一段侵蚀道具的步 2
- 截断前 · 原悬停（中）：`[color=#8b93a1]走 3 步：[/color]倒计时 −3 // 耗时 3 · 距离 3 · 新地点 3 · 探索步 3 // [color=#fa8a86]侵蚀：[/color]体力 −9，进入后随机侵蚀一件随身道具`
- 截断前 · 原悬停（英）：`[color=#8b93a1]3 moves: [/color]Countdown −3 // Time 3 · Distance 3 · New sites 3 · Exploration 3 // [color=#fa8a86]Erosion: [/color]Vitality −9, Entering erodes a random carried item`
- 截断后 · 本卡（中）：`停在第 2 步：体力耗尽 // [color=@dim]走 2 步：[/color]倒计时 −2 // 耗时 2 · 距离 2 · 新地点 2 · 探索步 2 // [color=@danger]侵蚀：[/color]体力 −9，进入后随机侵蚀一件随身道具 // 同一步也到线、不再生效：倒计时归零 // 之后 1 步不计入这一段 // 可能：毁掉一件道具`
- 截断后 · 本卡（英）：`Stops at move 2: vitality runs out // [color=@dim]2 moves: [/color]Countdown −2 // Time 2 · Distance 2 · New sites 2 · Exploration 2 // [color=@danger]Erosion: [/color]Vitality −9, Entering erodes a random carried item // Also reached on that move, no effect: countdown hits zero // The 1 moves after it are not counted // Maybe: destroys an item`
- 预览两次一致 true，存档不变 true，随机流不变 true，语言还原 true
- 点击连走：走了 2 步，停在 11；阶段 DEFEATED、屏 RESULT、原因 `erosion`
- 实际：行动 2、倒计时 2、体力 −9、道具侵蚀 -1 层、损毁 1 件
- 核：停点 true，行动 true，倒计时 true，体力 true
- 信号先后：stepped 3 step → screen MAP → phase DEFEATED erosion → defeated erosion → stepped 11 step → screen RESULT

### 同一步撞线：重进 + 倒计时（第 2 步）

- 布置：自由模式、进阶九、种子 7、出生点 4；关猎手
- 布置：路 [3, 11, 18]（类型 ["search", "search", "junction"]）标走过；侵蚀推到满档 4
- 布置：背包放 2 件可被侵蚀的道具，各预置侵蚀 1 / 3
- 布置：第 2 步的点 11（search）挂上「先回地图」
- 布置：已用行动拨到 31（倒计时上限 36、剩 2），第 2 步扣完归零
- 布置：每步累计扣体力 [5, 9, 12]，体力摆到 13（走完还剩）
- 路 [3, 11, 18]；地图屏连走的路 [3, 11, 18]（一致 true）
- 体力 13，倒计时剩 2

| 步 | 点 | 类型 | 走过 | 累计行动 | 累计倒计时 | 累计体力 | 到线 | 可能 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 3 | search | true | 1 | 1 | 5 |  |  |
| 2 | 11 | search | true | 2 | 2 | 9 | revisit_event, countdown | loss_maybe |

- 预测：第 2 步停，说了算的是 countdown；同一步到线 ["revisit_event", "countdown"]；不计入的 { "steps": 1, "actions": 1, "countdown": 1, "vit": 3, "item_layer_full": 2, "item_layer_seg": 2, "item_loss_full": 0, "item_loss_seg": 0, "item_steps_full": 3 }
- 可被侵蚀的道具 2 件；最快 2 层到上限，这一段侵蚀道具的步 2
- 截断前 · 原悬停（中）：`[color=#8b93a1]走 3 步：[/color]倒计时 −3 // 耗时 3 · 距离 3 · 新地点 3 · 探索步 3 // [color=#fa8a86]侵蚀：[/color]体力 −12，进入后随机侵蚀一件随身道具`
- 截断前 · 原悬停（英）：`[color=#8b93a1]3 moves: [/color]Countdown −3 // Time 3 · Distance 3 · New sites 3 · Exploration 3 // [color=#fa8a86]Erosion: [/color]Vitality −12, Entering erodes a random carried item`
- 截断后 · 本卡（中）：`停在第 2 步：倒计时归零 // [color=@dim]走 2 步：[/color]倒计时 −2 // 耗时 2 · 距离 2 · 新地点 2 · 探索步 2 // [color=@danger]侵蚀：[/color]体力 −9，进入后随机侵蚀一件随身道具 // 同一步也到线、不再生效：回到先回地图的点，事件再弹 // 之后 1 步不计入这一段 // 可能：毁掉一件道具`
- 截断后 · 本卡（英）：`Stops at move 2: countdown hits zero // [color=@dim]2 moves: [/color]Countdown −2 // Time 2 · Distance 2 · New sites 2 · Exploration 2 // [color=@danger]Erosion: [/color]Vitality −9, Entering erodes a random carried item // Also reached on that move, no effect: the event you left reopens // The 1 moves after it are not counted // Maybe: destroys an item`
- 预览两次一致 true，存档不变 true，随机流不变 true，语言还原 true
- 点击连走：走了 2 步，停在 11；阶段 DEFEATED、屏 RESULT、原因 `time_out`
- 实际：行动 2、倒计时 2、体力 −9、道具侵蚀 -1 层、损毁 1 件
- 核：停点 true，行动 true，倒计时 true，体力 true
- 信号先后：stepped 3 step → screen MAP → phase DEFEATED time_out → stepped 11 step → screen RESULT

### 同一步撞线：体力 + 重进（第 2 步）

- 布置：自由模式、进阶九、种子 7、出生点 4；关猎手
- 布置：路 [3, 11, 18]（类型 ["search", "search", "junction"]）标走过；侵蚀推到满档 4
- 布置：背包放 2 件可被侵蚀的道具，各预置侵蚀 1 / 3
- 布置：第 2 步的点 11（search）挂上「先回地图」
- 布置：倒计时不拨（剩 36，整条路扣 3）
- 布置：每步累计扣体力 [5, 9, 12]，体力摆到 9（第 2 步扣光）
- 路 [3, 11, 18]；地图屏连走的路 [3, 11, 18]（一致 true）
- 体力 9，倒计时剩 36

| 步 | 点 | 类型 | 走过 | 累计行动 | 累计倒计时 | 累计体力 | 到线 | 可能 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 3 | search | true | 1 | 1 | 5 |  |  |
| 2 | 11 | search | true | 2 | 2 | 9 | vitality, revisit_event | loss_maybe |

- 预测：第 2 步停，说了算的是 vitality；同一步到线 ["vitality", "revisit_event"]；不计入的 { "steps": 1, "actions": 1, "countdown": 1, "vit": 0, "item_layer_full": 2, "item_layer_seg": 2, "item_loss_full": 0, "item_loss_seg": 0, "item_steps_full": 3 }
- 可被侵蚀的道具 2 件；最快 2 层到上限，这一段侵蚀道具的步 2
- 截断前 · 原悬停（中）：`[color=#8b93a1]走 3 步：[/color]倒计时 −3 // 耗时 3 · 距离 3 · 新地点 3 · 探索步 3 // [color=#fa8a86]侵蚀：[/color]体力 −9，进入后随机侵蚀一件随身道具`
- 截断前 · 原悬停（英）：`[color=#8b93a1]3 moves: [/color]Countdown −3 // Time 3 · Distance 3 · New sites 3 · Exploration 3 // [color=#fa8a86]Erosion: [/color]Vitality −9, Entering erodes a random carried item`
- 截断后 · 本卡（中）：`停在第 2 步：体力耗尽 // [color=@dim]走 2 步：[/color]倒计时 −2 // 耗时 2 · 距离 2 · 新地点 2 · 探索步 2 // [color=@danger]侵蚀：[/color]体力 −9，进入后随机侵蚀一件随身道具 // 同一步也到线、不再生效：回到先回地图的点，事件再弹 // 之后 1 步不计入这一段 // 可能：毁掉一件道具`
- 截断后 · 本卡（英）：`Stops at move 2: vitality runs out // [color=@dim]2 moves: [/color]Countdown −2 // Time 2 · Distance 2 · New sites 2 · Exploration 2 // [color=@danger]Erosion: [/color]Vitality −9, Entering erodes a random carried item // Also reached on that move, no effect: the event you left reopens // The 1 moves after it are not counted // Maybe: destroys an item`
- 预览两次一致 true，存档不变 true，随机流不变 true，语言还原 true
- 点击连走：走了 2 步，停在 11；阶段 DEFEATED、屏 RESULT、原因 `erosion`
- 实际：行动 2、倒计时 2、体力 −9、道具侵蚀 -1 层、损毁 1 件
- 核：停点 true，行动 true，倒计时 true，体力 true
- 信号先后：stepped 3 step → screen MAP → phase DEFEATED erosion → defeated erosion → stepped 11 step → screen RESULT

### 无可侵蚀道具（体力第 1 步，开局背包原样）

- 布置：自由模式、进阶九、种子 7、出生点 4；关猎手
- 布置：路 [3, 11, 18]（类型 ["search", "search", "junction"]）标走过；侵蚀推到满档 4
- 布置：倒计时不拨（剩 36，整条路扣 3）
- 布置：每步累计扣体力 [5, 9, 12]，体力摆到 5（第 1 步扣光）
- 路 [3, 11, 18]；地图屏连走的路 [3, 11, 18]（一致 true）
- 体力 5，倒计时剩 36

| 步 | 点 | 类型 | 走过 | 累计行动 | 累计倒计时 | 累计体力 | 到线 | 可能 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 3 | search | true | 1 | 1 | 5 | vitality |  |

- 预测：第 1 步停，说了算的是 vitality；同一步到线 ["vitality"]；不计入的 { "steps": 2, "actions": 2, "countdown": 2, "vit": 0, "item_layer_full": 2, "item_layer_seg": 0, "item_loss_full": 0, "item_loss_seg": 0 }
- 可被侵蚀的道具 0 件
- 截断前 · 原悬停（中）：`[color=#8b93a1]走 3 步：[/color]倒计时 −3 // 耗时 3 · 距离 3 · 新地点 3 · 探索步 3 // [color=#fa8a86]侵蚀：[/color]体力 −5，进入后随机侵蚀一件随身道具`
- 截断前 · 原悬停（英）：`[color=#8b93a1]3 moves: [/color]Countdown −3 // Time 3 · Distance 3 · New sites 3 · Exploration 3 // [color=#fa8a86]Erosion: [/color]Vitality −5, Entering erodes a random carried item`
- 截断后 · 本卡（中）：`停在第 1 步：体力耗尽 // [color=@dim]本次行动：[/color]倒计时 −1 // 耗时 1 · 距离 1 · 新地点 1 · 探索步 1 // [color=@danger]侵蚀：[/color]体力 −5 // 之后 2 步不计入这一段`
- 截断后 · 本卡（英）：`Stops at move 1: vitality runs out // [color=@dim]This move: [/color]Countdown −1 // Time 1 · Distance 1 · New sites 1 · Exploration 1 // [color=@danger]Erosion: [/color]Vitality −5 // The 2 moves after it are not counted`
- 预览两次一致 true，存档不变 true，随机流不变 true，语言还原 true
- 点击连走：走了 1 步，停在 3；阶段 DEFEATED、屏 RESULT、原因 `erosion`
- 实际：行动 1、倒计时 1、体力 −5、道具侵蚀 +0 层、损毁 0 件
- 核：停点 true，行动 true，倒计时 true，体力 true
- 信号先后：phase DEFEATED erosion → defeated erosion → stepped 3 step → screen RESULT

### 重进 = 路上走过的商店（第 2 步）；倒计时第 3 步；终点没去过

- 布置：自由模式、进阶九、种子 7、出生点 1；关猎手
- 布置：路 [7, 8, 15]（类型 ["battle", "shop", "event"]）标走过（终点不标）；侵蚀推到满档 4
- 布置：背包放 2 件可被侵蚀的道具，各预置侵蚀 1 / 3
- 布置：已用行动拨到 30（倒计时上限 36、剩 3），第 3 步扣完归零
- 布置：每步累计扣体力 [5, 9, 13]，体力摆到 14（走完还剩）
- 路 [7, 8, 15]；地图屏连走的路 [7, 8, 15]（一致 true）
- 体力 14，倒计时剩 3

| 步 | 点 | 类型 | 走过 | 累计行动 | 累计倒计时 | 累计体力 | 到线 | 可能 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7 | battle | true | 1 | 1 | 5 |  |  |
| 2 | 8 | shop | true | 2 | 2 | 9 | shop | loss_maybe |

- 预测：第 2 步停，说了算的是 shop；同一步到线 ["shop"]；不计入的 { "steps": 1, "actions": 1, "countdown": 1, "vit": 4, "item_layer_full": 2, "item_layer_seg": 2, "item_loss_full": 0, "item_loss_seg": 0, "item_steps_full": 3 }
- 可被侵蚀的道具 2 件；最快 2 层到上限，这一段侵蚀道具的步 2
- 截断前 · 原悬停（中）：`[color=#8b93a1]走 3 步：[/color]倒计时 −3 // 耗时 3 · 距离 3 · 新地点 3 · 探索步 3 // [color=#fa8a86]侵蚀：[/color]体力 −13，进入后随机侵蚀一件随身道具`
- 截断前 · 原悬停（英）：`[color=#8b93a1]3 moves: [/color]Countdown −3 // Time 3 · Distance 3 · New sites 3 · Exploration 3 // [color=#fa8a86]Erosion: [/color]Vitality −13, Entering erodes a random carried item`
- 截断后 · 本卡（中）：`停在第 2 步：回到商店，店再开 // [color=@dim]走 2 步：[/color]倒计时 −2 // 耗时 2 · 距离 2 · 新地点 2 · 探索步 2 // [color=@danger]侵蚀：[/color]体力 −9，进入后随机侵蚀一件随身道具 // 之后 1 步不计入这一段 // 可能：毁掉一件道具`
- 截断后 · 本卡（英）：`Stops at move 2: the shop reopens // [color=@dim]2 moves: [/color]Countdown −2 // Time 2 · Distance 2 · New sites 2 · Exploration 2 // [color=@danger]Erosion: [/color]Vitality −9, Entering erodes a random carried item // The 1 moves after it are not counted // Maybe: destroys an item`
- 预览两次一致 true，存档不变 true，随机流不变 true，语言还原 true
- 点击连走：走了 2 步，停在 8；阶段 ON_MAP、屏 SHOP、原因 ``
- 实际：行动 2、倒计时 2、体力 −9、道具侵蚀 -1 层、损毁 1 件
- 核：停点 true，行动 true，倒计时 true，体力 true
- 信号先后：stepped 7 step → screen MAP → stepped 8 step → screen SHOP

### 回头路：先真走完三步，再沿原路往回；重进第 2 步、体力第 3 步

- 布置：自由模式、进阶九、种子 7、出生点 4；关猎手
- 布置：路 [3, 11, 18]（类型 ["search", "search", "junction"]）标走过；侵蚀推到满档 4
- 构造：先真走到 18，回头路 [11, 3, 4]
- 布置：背包放 2 件可被侵蚀的道具，各预置侵蚀 1 / 3
- 布置：第 2 步的点 3（search）挂上「先回地图」
- 布置：倒计时不拨（剩 33，整条路扣 3）
- 布置：每步累计扣体力 [4, 9, 14]，体力摆到 14（第 3 步扣光）
- 路 [11, 3, 4]；地图屏连走的路 [11, 3, 4]（一致 true）
- 体力 14，倒计时剩 33

| 步 | 点 | 类型 | 走过 | 累计行动 | 累计倒计时 | 累计体力 | 到线 | 可能 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 11 | search | true | 1 | 1 | 4 |  |  |
| 2 | 3 | search | true | 2 | 2 | 9 | revisit_event | loss_maybe |

- 预测：第 2 步停，说了算的是 revisit_event；同一步到线 ["revisit_event"]；不计入的 { "steps": 1, "actions": 1, "countdown": 1, "vit": 5, "item_layer_full": 2, "item_layer_seg": 2, "item_loss_full": 0, "item_loss_seg": 0, "item_steps_full": 3 }
- 可被侵蚀的道具 2 件；最快 2 层到上限，这一段侵蚀道具的步 2
- 截断前 · 原悬停（中）：`[color=#8b93a1]走 3 步：[/color]倒计时 −3 // 耗时 3 · 距离 3 · 新地点 0 · 探索步 0 // [color=#fa8a86]侵蚀：[/color]体力 −14，进入后随机侵蚀一件随身道具`
- 截断前 · 原悬停（英）：`[color=#8b93a1]3 moves: [/color]Countdown −3 // Time 3 · Distance 3 · New sites 0 · Exploration 0 // [color=#fa8a86]Erosion: [/color]Vitality −14, Entering erodes a random carried item`
- 截断后 · 本卡（中）：`停在第 2 步：回到先回地图的点，事件再弹 // [color=@dim]走 2 步：[/color]倒计时 −2 // 耗时 2 · 距离 2 · 新地点 0 · 探索步 0 // [color=@danger]侵蚀：[/color]体力 −9，进入后随机侵蚀一件随身道具 // 之后 1 步不计入这一段 // 可能：毁掉一件道具`
- 截断后 · 本卡（英）：`Stops at move 2: the event you left reopens // [color=@dim]2 moves: [/color]Countdown −2 // Time 2 · Distance 2 · New sites 0 · Exploration 0 // [color=@danger]Erosion: [/color]Vitality −9, Entering erodes a random carried item // The 1 moves after it are not counted // Maybe: destroys an item`
- 预览两次一致 true，存档不变 true，随机流不变 true，语言还原 true
- 点击连走：走了 2 步，停在 3；阶段 ON_MAP、屏 EVENT、原因 ``
- 实际：行动 2、倒计时 2、体力 −9、道具侵蚀 -1 层、损毁 1 件
- 核：停点 true，行动 true，倒计时 true，体力 true
- 信号先后：stepped 11 step → screen MAP → stepped 3 step → screen EVENT

### 解除一项再看 · vitality

- 解除前：第 2 步 vitality（到线 ["vitality", "revisit_event", "countdown"]）
- 解除后：第 2 步 countdown（到线 ["revisit_event", "countdown"]）
- 解除前中文：`停在第 2 步：体力耗尽 // [color=@dim]走 2 步：[/color]倒计时 −2 // 耗时 2 · 距离 2 · 新地点 2 · 探索步 2 // [color=@danger]侵蚀：[/color]体力 −9，进入后随机侵蚀一件随身道具 // 同一步也到线、不再生效：回到先回地图的点，事件再弹，倒计时归零 // 之后 1 步不计入这一段 // 可能：毁掉一件道具`

### 三类都在第 2 步，解除 vitality 后

- 布置：自由模式、进阶九、种子 7、出生点 4；关猎手
- 布置：路 [3, 11, 18]（类型 ["search", "search", "junction"]）标走过；侵蚀推到满档 4
- 布置：背包放 2 件可被侵蚀的道具，各预置侵蚀 1 / 3
- 布置：第 2 步的点 11（search）挂上「先回地图」
- 布置：已用行动拨到 31（倒计时上限 36、剩 2），第 2 步扣完归零
- 布置：每步累计扣体力 [5, 9, 12]，体力摆到 9（第 2 步扣光）
- 布置：每步累计扣体力 [5, 9, 12]，体力摆到 13（走完还剩）
- 路 [3, 11, 18]；地图屏连走的路 [3, 11, 18]（一致 true）
- 体力 13，倒计时剩 2

| 步 | 点 | 类型 | 走过 | 累计行动 | 累计倒计时 | 累计体力 | 到线 | 可能 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 3 | search | true | 1 | 1 | 5 |  |  |
| 2 | 11 | search | true | 2 | 2 | 9 | revisit_event, countdown | loss_maybe |

- 预测：第 2 步停，说了算的是 countdown；同一步到线 ["revisit_event", "countdown"]；不计入的 { "steps": 1, "actions": 1, "countdown": 1, "vit": 3, "item_layer_full": 2, "item_layer_seg": 2, "item_loss_full": 0, "item_loss_seg": 0, "item_steps_full": 3 }
- 可被侵蚀的道具 2 件；最快 2 层到上限，这一段侵蚀道具的步 2
- 截断前 · 原悬停（中）：`[color=#8b93a1]走 3 步：[/color]倒计时 −3 // 耗时 3 · 距离 3 · 新地点 3 · 探索步 3 // [color=#fa8a86]侵蚀：[/color]体力 −12，进入后随机侵蚀一件随身道具`
- 截断前 · 原悬停（英）：`[color=#8b93a1]3 moves: [/color]Countdown −3 // Time 3 · Distance 3 · New sites 3 · Exploration 3 // [color=#fa8a86]Erosion: [/color]Vitality −12, Entering erodes a random carried item`
- 截断后 · 本卡（中）：`停在第 2 步：倒计时归零 // [color=@dim]走 2 步：[/color]倒计时 −2 // 耗时 2 · 距离 2 · 新地点 2 · 探索步 2 // [color=@danger]侵蚀：[/color]体力 −9，进入后随机侵蚀一件随身道具 // 同一步也到线、不再生效：回到先回地图的点，事件再弹 // 之后 1 步不计入这一段 // 可能：毁掉一件道具`
- 截断后 · 本卡（英）：`Stops at move 2: countdown hits zero // [color=@dim]2 moves: [/color]Countdown −2 // Time 2 · Distance 2 · New sites 2 · Exploration 2 // [color=@danger]Erosion: [/color]Vitality −9, Entering erodes a random carried item // Also reached on that move, no effect: the event you left reopens // The 1 moves after it are not counted // Maybe: destroys an item`
- 预览两次一致 true，存档不变 true，随机流不变 true，语言还原 true
- 点击连走：走了 2 步，停在 11；阶段 DEFEATED、屏 RESULT、原因 `time_out`
- 实际：行动 2、倒计时 2、体力 −9、道具侵蚀 -1 层、损毁 1 件
- 核：停点 true，行动 true，倒计时 true，体力 true
- 信号先后：stepped 3 step → screen MAP → phase DEFEATED time_out → stepped 11 step → screen RESULT

### 解除一项再看 · countdown

- 解除前：第 2 步 vitality（到线 ["vitality", "revisit_event", "countdown"]）
- 解除后：第 2 步 vitality（到线 ["vitality", "revisit_event"]）
- 解除前中文：`停在第 2 步：体力耗尽 // [color=@dim]走 2 步：[/color]倒计时 −2 // 耗时 2 · 距离 2 · 新地点 2 · 探索步 2 // [color=@danger]侵蚀：[/color]体力 −9，进入后随机侵蚀一件随身道具 // 同一步也到线、不再生效：回到先回地图的点，事件再弹，倒计时归零 // 之后 1 步不计入这一段 // 可能：毁掉一件道具`

### 三类都在第 2 步，解除 countdown 后

- 布置：自由模式、进阶九、种子 7、出生点 4；关猎手
- 布置：路 [3, 11, 18]（类型 ["search", "search", "junction"]）标走过；侵蚀推到满档 4
- 布置：背包放 2 件可被侵蚀的道具，各预置侵蚀 1 / 3
- 布置：第 2 步的点 11（search）挂上「先回地图」
- 布置：已用行动拨到 31（倒计时上限 36、剩 2），第 2 步扣完归零
- 布置：每步累计扣体力 [5, 9, 12]，体力摆到 9（第 2 步扣光）
- 解除：已用行动拨回 0
- 路 [3, 11, 18]；地图屏连走的路 [3, 11, 18]（一致 true）
- 体力 9，倒计时剩 36

| 步 | 点 | 类型 | 走过 | 累计行动 | 累计倒计时 | 累计体力 | 到线 | 可能 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 3 | search | true | 1 | 1 | 5 |  |  |
| 2 | 11 | search | true | 2 | 2 | 9 | vitality, revisit_event | loss_maybe |

- 预测：第 2 步停，说了算的是 vitality；同一步到线 ["vitality", "revisit_event"]；不计入的 { "steps": 1, "actions": 1, "countdown": 1, "vit": 0, "item_layer_full": 2, "item_layer_seg": 2, "item_loss_full": 0, "item_loss_seg": 0, "item_steps_full": 3 }
- 可被侵蚀的道具 2 件；最快 2 层到上限，这一段侵蚀道具的步 2
- 截断前 · 原悬停（中）：`[color=#8b93a1]走 3 步：[/color]倒计时 −3 // 耗时 3 · 距离 3 · 新地点 3 · 探索步 3 // [color=#fa8a86]侵蚀：[/color]体力 −9，进入后随机侵蚀一件随身道具`
- 截断前 · 原悬停（英）：`[color=#8b93a1]3 moves: [/color]Countdown −3 // Time 3 · Distance 3 · New sites 3 · Exploration 3 // [color=#fa8a86]Erosion: [/color]Vitality −9, Entering erodes a random carried item`
- 截断后 · 本卡（中）：`停在第 2 步：体力耗尽 // [color=@dim]走 2 步：[/color]倒计时 −2 // 耗时 2 · 距离 2 · 新地点 2 · 探索步 2 // [color=@danger]侵蚀：[/color]体力 −9，进入后随机侵蚀一件随身道具 // 同一步也到线、不再生效：回到先回地图的点，事件再弹 // 之后 1 步不计入这一段 // 可能：毁掉一件道具`
- 截断后 · 本卡（英）：`Stops at move 2: vitality runs out // [color=@dim]2 moves: [/color]Countdown −2 // Time 2 · Distance 2 · New sites 2 · Exploration 2 // [color=@danger]Erosion: [/color]Vitality −9, Entering erodes a random carried item // Also reached on that move, no effect: the event you left reopens // The 1 moves after it are not counted // Maybe: destroys an item`
- 预览两次一致 true，存档不变 true，随机流不变 true，语言还原 true
- 点击连走：走了 2 步，停在 11；阶段 DEFEATED、屏 RESULT、原因 `erosion`
- 实际：行动 2、倒计时 2、体力 −9、道具侵蚀 -1 层、损毁 1 件
- 核：停点 true，行动 true，倒计时 true，体力 true
- 信号先后：stepped 3 step → screen MAP → phase DEFEATED erosion → defeated erosion → stepped 11 step → screen RESULT

### 解除一项再看 · revisit

- 解除前：第 2 步 vitality（到线 ["vitality", "revisit_event", "countdown"]）
- 解除后：第 2 步 vitality（到线 ["vitality", "countdown"]）
- 解除前中文：`停在第 2 步：体力耗尽 // [color=@dim]走 2 步：[/color]倒计时 −2 // 耗时 2 · 距离 2 · 新地点 2 · 探索步 2 // [color=@danger]侵蚀：[/color]体力 −9，进入后随机侵蚀一件随身道具 // 同一步也到线、不再生效：回到先回地图的点，事件再弹，倒计时归零 // 之后 1 步不计入这一段 // 可能：毁掉一件道具`

### 三类都在第 2 步，解除 revisit 后

- 布置：自由模式、进阶九、种子 7、出生点 4；关猎手
- 布置：路 [3, 11, 18]（类型 ["search", "search", "junction"]）标走过；侵蚀推到满档 4
- 布置：背包放 2 件可被侵蚀的道具，各预置侵蚀 1 / 3
- 布置：第 2 步的点 11（search）挂上「先回地图」
- 布置：已用行动拨到 31（倒计时上限 36、剩 2），第 2 步扣完归零
- 布置：每步累计扣体力 [5, 9, 12]，体力摆到 9（第 2 步扣光）
- 解除：摘掉「先回地图」
- 路 [3, 11, 18]；地图屏连走的路 [3, 11, 18]（一致 true）
- 体力 9，倒计时剩 2

| 步 | 点 | 类型 | 走过 | 累计行动 | 累计倒计时 | 累计体力 | 到线 | 可能 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 3 | search | true | 1 | 1 | 5 |  |  |
| 2 | 11 | search | true | 2 | 2 | 9 | vitality, countdown | loss_maybe |

- 预测：第 2 步停，说了算的是 vitality；同一步到线 ["vitality", "countdown"]；不计入的 { "steps": 1, "actions": 1, "countdown": 1, "vit": 0, "item_layer_full": 2, "item_layer_seg": 2, "item_loss_full": 0, "item_loss_seg": 0, "item_steps_full": 3 }
- 可被侵蚀的道具 2 件；最快 2 层到上限，这一段侵蚀道具的步 2
- 截断前 · 原悬停（中）：`[color=#8b93a1]走 3 步：[/color]倒计时 −3 // 耗时 3 · 距离 3 · 新地点 3 · 探索步 3 // [color=#fa8a86]侵蚀：[/color]体力 −9，进入后随机侵蚀一件随身道具`
- 截断前 · 原悬停（英）：`[color=#8b93a1]3 moves: [/color]Countdown −3 // Time 3 · Distance 3 · New sites 3 · Exploration 3 // [color=#fa8a86]Erosion: [/color]Vitality −9, Entering erodes a random carried item`
- 截断后 · 本卡（中）：`停在第 2 步：体力耗尽 // [color=@dim]走 2 步：[/color]倒计时 −2 // 耗时 2 · 距离 2 · 新地点 2 · 探索步 2 // [color=@danger]侵蚀：[/color]体力 −9，进入后随机侵蚀一件随身道具 // 同一步也到线、不再生效：倒计时归零 // 之后 1 步不计入这一段 // 可能：毁掉一件道具`
- 截断后 · 本卡（英）：`Stops at move 2: vitality runs out // [color=@dim]2 moves: [/color]Countdown −2 // Time 2 · Distance 2 · New sites 2 · Exploration 2 // [color=@danger]Erosion: [/color]Vitality −9, Entering erodes a random carried item // Also reached on that move, no effect: countdown hits zero // The 1 moves after it are not counted // Maybe: destroys an item`
- 预览两次一致 true，存档不变 true，随机流不变 true，语言还原 true
- 点击连走：走了 2 步，停在 11；阶段 DEFEATED、屏 RESULT、原因 `erosion`
- 实际：行动 2、倒计时 2、体力 −9、道具侵蚀 -1 层、损毁 1 件
- 核：停点 true，行动 true，倒计时 true，体力 true
- 信号先后：stepped 3 step → screen MAP → phase DEFEATED erosion → defeated erosion → stepped 11 step → screen RESULT

## 开关

- `{}` → why ``，明细 有；存读回 why ``、未知键 {  }
- `{"map.walk_stop_preview_detail":true}` → why ``，明细 有；存读回 why ``、未知键 {  }
- `{"map.walk_stop_preview_detail":false}` → why `off`，明细 无；存读回 why `off`、未知键 {  }
- `{"map.walk_stop_preview_detail":"yes"}` → why `invalid`，明细 无；存读回 why `invalid`、未知键 {  }
- `{"map.walk_stop_preview_detail":false,"other.key":3}` → why `off`，明细 无；存读回 why `off`、未知键 { "other.key": 3 }
- 开关不碰原浮窗：悬停文字 `[color=#8b93a1]走 3 步：[/color]倒计时 −3 // 耗时 3 · 距离 3 · 新地点 3 · 探索步 3 // [color=#fa8a86]侵蚀：[/color]体力 −9，进入后随机侵蚀一件随身道具`
