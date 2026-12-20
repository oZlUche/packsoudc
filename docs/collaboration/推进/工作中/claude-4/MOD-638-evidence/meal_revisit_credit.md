# MOD-638 未结事件折返时的餐食消耗与进点信仰计分

真实游戏屏：自由模式种子 9、第 1 个入口（出生在点 4，点 5 = 休息点，点 6 = 搜索点）。出征前食堂开张、锅里摆食材（布置），出征时宿主自己把这锅带进局。
EnterNodeDeed 现有信仰数据里没有一位带它，本表按缺省 20 / 1 单独算，「宿主」= 按 first_visit 原样，「实际首到」= 未结事件再入算再踩。

## 总表

| 场景 | 来源 | 宿主扣饱腹次数 | 副本扣次数 | 宿主剩 | 副本剩 | 宿主第几步到零 | 第几步加成失效 | 进点信仰（宿主 / 实际首到） | 信仰点变化 | 行动 | 进事件屏 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| full | 自然 | 3 | 1 | 21 | 23 | — | — | 2 / 4 | 0 | 5 | 3 |
| hungry | 自然 | 0 | 0 | 0 | 0 | — | — | 2 / 4 | 0 | 5 | 3 |
| to_zero | 自然 | 3 | 1 | 0 | 1 | 3 | 3 | 2 / 4 | 0 | 5 | 3 |
| settle_first | 自然 | 1 | 1 | 23 | 23 | — | — | 4 / 4 | 0 | 5 | 1 |
| other_node | 自然 | 3 | 2 | 21 | 22 | — | — | 1 / 2 | 0 | 4 | 3 |
| fork | 布置 | 3 | 2 | 21 | 22 | — | — | 21 / 22 | 8 | 4 | 2 |
| expel | 布置 | 2 | 1 | 22 | 23 | — | — | 1 / 2 | 0 | 4 | 2 |
| new_run | 自然 | 3 | 2 | 22 | 23 | — | — | 2 / 3 | 0 | 5 | 3 |

## 宿主入口

- `core/run/map_travel.gd apply / _arrive`：first_visit = 目的地还没标走过；头一回才交给点的事件，然后发 moved(first_visit)
- `core/run/node_events.gd 「先回地图」/ 休息点「不算用掉」`：不标走过（只记 revisit_event），走回来 first_visit 仍为真
- `core/run/modules/meal_module.gd install / step`：moved 的 first_visit 为真就 step()：饱腹减 1，归零那一步留负重宽限，之后加成失效
- `core/run/run_state.gd travel.moved / arrival_cancelled`：信仰 travel 事件 {steps, first_visit, node_type}；取消抵达不带 first_visit
- `core/run/faith/deeds/enter_node_deed.gd gain`：首访岔路 first_amount、再踩 again_amount、不带 first_visit 不认；现有信仰数据里没有一位带它
- `core/run/hunters/hunter_system.gd expel_player`：挂起的进点 cancel_arrival → arrival_cancelled，再退回上一个点
- `core/run/game_flow.gd meal_snapshot`：出征时食堂开张且锅里有食材 → 这锅进 module_inputs.meal
- `save / load`：Mod638Run.save / restore（开关）

## 详细

### full（自然）

带足饱腹：4 → 5「不算用掉」→ 4 → 5「不算用掉」→ 4 → 5，最后在 5 休息 + 祷告结清。布置：食堂开张（委托 grants 记 canteen）、锅里摆 [&"big_pumpkin"]（摆下 1 件）；自由模式种子 9、起点 4、开局信仰 nature、关猎手、体力抬满 9999；出征饱腹 24；神坛献祭：造一件 honey_pomelo 直接交给 AltarModule.offer（神坛屏献祭同一入口）

| # | 到 | 局 | 宿主首访 | 取消 | 走前 visited / 暂离 | 走后 visited / 暂离 | 饱腹 | 吃饱 | 宽限 | 加成（后） | 副本 | 信仰类 | 原始事件 | 进点分 宿主 / 实际 | 信仰点 | 行动 / 累计 | 探索步 | 进屏 / 事件 | 随机不变 | 屏 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 5 | 95a1c3 | 真 | 假 | 假/假 | 假/假 | 24→23 | 真→真 | 假→假 | 负重 +7 / 上限 55；{} | first_actual 扣 剩 23 | first_plain | {"first_visit":true,"node_type":"rest","steps":1} | 0 / 0 | 0→0 | 1 / 1 | 0→1 | 1 / 1 | 真 | event |
| 2 | 4 | 95a1c3 | 假 | 假 | 真/假 | 真/假 | 23→23 | 真→真 | 假→假 | 负重 +7 / 上限 55；{} | seen 不扣 剩 23 | used_again | {"first_visit":false,"node_type":"spawn","steps":2} | 1 / 1 | 0→0 | 1 / 2 | 1→1 | 0 / 0 | 真 | map |
| 3 | 5 | 95a1c3 | 真 | 假 | 假/假 | 假/假 | 23→22 | 真→真 | 假→假 | 负重 +7 / 上限 55；{} | seen 不扣 剩 23 | unresolved_again | {"first_visit":true,"node_type":"rest","steps":3} | 0 / 1 | 0→0 | 1 / 3 | 1→1 | 1 / 1 | 真 | event |
| 4 | 4 | 95a1c3 | 假 | 假 | 真/假 | 真/假 | 22→22 | 真→真 | 假→假 | 负重 +7 / 上限 55；{} | seen 不扣 剩 23 | used_again | {"first_visit":false,"node_type":"spawn","steps":4} | 1 / 1 | 0→0 | 1 / 4 | 1→1 | 0 / 0 | 真 | map |
| 5 | 5 | 95a1c3 | 真 | 假 | 假/假 | 假/假 | 22→21 | 真→真 | 假→假 | 负重 +7 / 上限 55；{} | seen 不扣 剩 23 | unresolved_again | {"first_visit":true,"node_type":"rest","steps":5} | 0 / 1 | 0→0 | 1 / 5 | 1→1 | 1 / 1 | 真 | event |

事件选择：点 5「不算用掉」成 行动 0 饱腹 23 visited 假；点 5「不算用掉」成 行动 0 饱腹 22 visited 假；点 5「倒计时 −{pass_time_actions}，回 {rest_total} 点体力」成 行动 2 饱腹 21 visited 假；点 5「献祭或特殊操作，二选一」成 行动 0 饱腹 21 visited 假

### hungry（自然）

空腹：同上（锅空着）。布置：食堂开张、锅空着（空腹出征）；自由模式种子 9、起点 4、开局信仰 nature、关猎手、体力抬满 9999；出征饱腹 0；神坛献祭：造一件 honey_pomelo 直接交给 AltarModule.offer（神坛屏献祭同一入口）

| # | 到 | 局 | 宿主首访 | 取消 | 走前 visited / 暂离 | 走后 visited / 暂离 | 饱腹 | 吃饱 | 宽限 | 加成（后） | 副本 | 信仰类 | 原始事件 | 进点分 宿主 / 实际 | 信仰点 | 行动 / 累计 | 探索步 | 进屏 / 事件 | 随机不变 | 屏 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 5 | 66e6f7 | 真 | 假 | 假/假 | 假/假 | 0→0 | 假→假 | 假→假 | 负重 +0 / 上限 48；{} | no_meal 不扣 剩 0 | first_plain | {"first_visit":true,"node_type":"rest","steps":1} | 0 / 0 | 0→0 | 1 / 1 | 0→1 | 1 / 1 | 真 | event |
| 2 | 4 | 66e6f7 | 假 | 假 | 真/假 | 真/假 | 0→0 | 假→假 | 假→假 | 负重 +0 / 上限 48；{} | seen 不扣 剩 0 | used_again | {"first_visit":false,"node_type":"spawn","steps":2} | 1 / 1 | 0→0 | 1 / 2 | 1→1 | 0 / 0 | 真 | map |
| 3 | 5 | 66e6f7 | 真 | 假 | 假/假 | 假/假 | 0→0 | 假→假 | 假→假 | 负重 +0 / 上限 48；{} | seen 不扣 剩 0 | unresolved_again | {"first_visit":true,"node_type":"rest","steps":3} | 0 / 1 | 0→0 | 1 / 3 | 1→1 | 1 / 1 | 真 | event |
| 4 | 4 | 66e6f7 | 假 | 假 | 真/假 | 真/假 | 0→0 | 假→假 | 假→假 | 负重 +0 / 上限 48；{} | seen 不扣 剩 0 | used_again | {"first_visit":false,"node_type":"spawn","steps":4} | 1 / 1 | 0→0 | 1 / 4 | 1→1 | 0 / 0 | 真 | map |
| 5 | 5 | 66e6f7 | 真 | 假 | 假/假 | 假/假 | 0→0 | 假→假 | 假→假 | 负重 +0 / 上限 48；{} | seen 不扣 剩 0 | unresolved_again | {"first_visit":true,"node_type":"rest","steps":5} | 0 / 1 | 0→0 | 1 / 5 | 1→1 | 1 / 1 | 真 | event |

事件选择：点 5「不算用掉」成 行动 0 饱腹 0 visited 假；点 5「不算用掉」成 行动 0 饱腹 0 visited 假；点 5「倒计时 −{pass_time_actions}，回 {rest_total} 点体力」成 行动 2 饱腹 0 visited 假；点 5「献祭或特殊操作，二选一」成 行动 0 饱腹 0 visited 假

### to_zero（自然）

饱腹 2：同上折返，看到零那一步与加成。布置：食堂开张（委托 grants 记 canteen）、锅里摆 [&"beast_haunch"]（摆下 1 件）；自由模式种子 9、起点 4、开局信仰 nature、关猎手、体力抬满 9999；出征饱腹 2；神坛献祭：造一件 honey_pomelo 直接交给 AltarModule.offer（神坛屏献祭同一入口）

| # | 到 | 局 | 宿主首访 | 取消 | 走前 visited / 暂离 | 走后 visited / 暂离 | 饱腹 | 吃饱 | 宽限 | 加成（后） | 副本 | 信仰类 | 原始事件 | 进点分 宿主 / 实际 | 信仰点 | 行动 / 累计 | 探索步 | 进屏 / 事件 | 随机不变 | 屏 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 5 | 59a620 | 真 | 假 | 假/假 | 假/假 | 2→1 | 真→真 | 假→假 | 负重 +0 / 上限 48；{"max_stamina":7.0} | first_actual 扣 剩 1 | first_plain | {"first_visit":true,"node_type":"rest","steps":1} | 0 / 0 | 0→0 | 1 / 1 | 0→1 | 1 / 1 | 真 | event |
| 2 | 4 | 59a620 | 假 | 假 | 真/假 | 真/假 | 1→1 | 真→真 | 假→假 | 负重 +0 / 上限 48；{"max_stamina":7.0} | seen 不扣 剩 1 | used_again | {"first_visit":false,"node_type":"spawn","steps":2} | 1 / 1 | 0→0 | 1 / 2 | 1→1 | 0 / 0 | 真 | map |
| 3 | 5 | 59a620 | 真 | 假 | 假/假 | 假/假 | 1→0 | 真→假 | 假→真 | 负重 +0 / 上限 48；{} | seen 不扣 剩 1 | unresolved_again | {"first_visit":true,"node_type":"rest","steps":3} | 0 / 1 | 0→0 | 1 / 3 | 1→1 | 1 / 1 | 真 | event |
| 4 | 4 | 59a620 | 假 | 假 | 真/假 | 真/假 | 0→0 | 假→假 | 真→真 | 负重 +0 / 上限 48；{} | seen 不扣 剩 1 | used_again | {"first_visit":false,"node_type":"spawn","steps":4} | 1 / 1 | 0→0 | 1 / 4 | 1→1 | 0 / 0 | 真 | map |
| 5 | 5 | 59a620 | 真 | 假 | 假/假 | 假/假 | 0→0 | 假→假 | 真→假 | 负重 +0 / 上限 48；{} | seen 不扣 剩 1 | unresolved_again | {"first_visit":true,"node_type":"rest","steps":5} | 0 / 1 | 0→0 | 1 / 5 | 1→1 | 1 / 1 | 真 | event |

事件选择：点 5「不算用掉」成 行动 0 饱腹 1 visited 假；点 5「不算用掉」成 行动 0 饱腹 0 visited 假；点 5「倒计时 −{pass_time_actions}，回 {rest_total} 点体力」成 行动 2 饱腹 0 visited 假；点 5「献祭或特殊操作，二选一」成 行动 0 饱腹 0 visited 假

### settle_first（自然）

先结清：4 → 5 休息 + 祷告 → 4 → 5 → 4 → 5。布置：食堂开张（委托 grants 记 canteen）、锅里摆 [&"big_pumpkin"]（摆下 1 件）；自由模式种子 9、起点 4、开局信仰 nature、关猎手、体力抬满 9999；出征饱腹 24；神坛献祭：造一件 honey_pomelo 直接交给 AltarModule.offer（神坛屏献祭同一入口）

| # | 到 | 局 | 宿主首访 | 取消 | 走前 visited / 暂离 | 走后 visited / 暂离 | 饱腹 | 吃饱 | 宽限 | 加成（后） | 副本 | 信仰类 | 原始事件 | 进点分 宿主 / 实际 | 信仰点 | 行动 / 累计 | 探索步 | 进屏 / 事件 | 随机不变 | 屏 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 5 | 8ba745 | 真 | 假 | 假/假 | 假/假 | 24→23 | 真→真 | 假→假 | 负重 +7 / 上限 55；{} | first_actual 扣 剩 23 | first_plain | {"first_visit":true,"node_type":"rest","steps":1} | 0 / 0 | 0→0 | 1 / 1 | 0→1 | 1 / 1 | 真 | event |
| 2 | 4 | 8ba745 | 假 | 假 | 真/假 | 真/假 | 23→23 | 真→真 | 假→假 | 负重 +7 / 上限 55；{} | seen 不扣 剩 23 | used_again | {"first_visit":false,"node_type":"spawn","steps":4} | 1 / 1 | 5→5 | 1 / 4 | 1→1 | 0 / 0 | 真 | map |
| 3 | 5 | 8ba745 | 假 | 假 | 真/假 | 真/假 | 23→23 | 真→真 | 假→假 | 负重 +7 / 上限 55；{} | seen 不扣 剩 23 | used_again | {"first_visit":false,"node_type":"rest","steps":5} | 1 / 1 | 5→5 | 1 / 5 | 1→1 | 0 / 0 | 真 | map |
| 4 | 4 | 8ba745 | 假 | 假 | 真/假 | 真/假 | 23→23 | 真→真 | 假→假 | 负重 +7 / 上限 55；{} | seen 不扣 剩 23 | used_again | {"first_visit":false,"node_type":"spawn","steps":6} | 1 / 1 | 5→5 | 1 / 6 | 1→1 | 0 / 0 | 真 | map |
| 5 | 5 | 8ba745 | 假 | 假 | 真/假 | 真/假 | 23→23 | 真→真 | 假→假 | 负重 +7 / 上限 55；{} | seen 不扣 剩 23 | used_again | {"first_visit":false,"node_type":"rest","steps":7} | 1 / 1 | 5→5 | 1 / 7 | 1→1 | 0 / 0 | 真 | map |

事件选择：点 5「倒计时 −{pass_time_actions}，回 {rest_total} 点体力」成 行动 2 饱腹 23 visited 假；点 5「献祭或特殊操作，二选一」成 行动 0 饱腹 23 visited 假

### other_node（自然）

异点：4 → 5「不算用掉」→ 6（搜索点，「先回地图」）→ 5 → 6。布置：食堂开张（委托 grants 记 canteen）、锅里摆 [&"big_pumpkin"]（摆下 1 件）；自由模式种子 9、起点 4、开局信仰 nature、关猎手、体力抬满 9999；出征饱腹 24

| # | 到 | 局 | 宿主首访 | 取消 | 走前 visited / 暂离 | 走后 visited / 暂离 | 饱腹 | 吃饱 | 宽限 | 加成（后） | 副本 | 信仰类 | 原始事件 | 进点分 宿主 / 实际 | 信仰点 | 行动 / 累计 | 探索步 | 进屏 / 事件 | 随机不变 | 屏 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 5 | fc2093 | 真 | 假 | 假/假 | 假/假 | 24→23 | 真→真 | 假→假 | 负重 +7 / 上限 55；{} | first_actual 扣 剩 23 | first_plain | {"first_visit":true,"node_type":"rest","steps":1} | 0 / 0 | 0→0 | 1 / 1 | 0→1 | 1 / 1 | 真 | event |
| 2 | 6 | fc2093 | 真 | 假 | 假/假 | 假/假 | 23→22 | 真→真 | 假→假 | 负重 +7 / 上限 55；{} | first_actual 扣 剩 22 | first_plain | {"first_visit":true,"node_type":"search","steps":2} | 0 / 0 | 0→0 | 1 / 2 | 1→2 | 1 / 1 | 真 | event |
| 3 | 5 | fc2093 | 真 | 假 | 假/假 | 假/假 | 22→21 | 真→真 | 假→假 | 负重 +7 / 上限 55；{} | seen 不扣 剩 22 | unresolved_again | {"first_visit":true,"node_type":"rest","steps":3} | 0 / 1 | 0→0 | 1 / 3 | 2→2 | 1 / 1 | 真 | event |
| 4 | 6 | fc2093 | 假 | 假 | 真/假 | 真/假 | 21→21 | 真→真 | 假→假 | 负重 +7 / 上限 55；{} | seen 不扣 剩 22 | used_again | {"first_visit":false,"node_type":"search","steps":4} | 1 / 1 | 0→0 | 1 / 4 | 2→2 | 0 / 0 | 真 | map |

事件选择：点 5「不算用掉」成 行动 0 饱腹 23 visited 假；点 6「离开」成 行动 0 饱腹 22 visited 真；点 5「不算用掉」成 行动 0 饱腹 21 visited 假

### fork（布置）

岔路：点 14 改成岔路，4 → 5「不算用掉」→ 14 → 5 → 14。布置：食堂开张（委托 grants 记 canteen）、锅里摆 [&"big_pumpkin"]（摆下 1 件）；自由模式种子 9、起点 4、开局信仰 nature、关猎手、体力抬满 9999；出征饱腹 24；点 14 由 search 改成岔路（布置）

| # | 到 | 局 | 宿主首访 | 取消 | 走前 visited / 暂离 | 走后 visited / 暂离 | 饱腹 | 吃饱 | 宽限 | 加成（后） | 副本 | 信仰类 | 原始事件 | 进点分 宿主 / 实际 | 信仰点 | 行动 / 累计 | 探索步 | 进屏 / 事件 | 随机不变 | 屏 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 5 | aa7626 | 真 | 假 | 假/假 | 假/假 | 24→23 | 真→真 | 假→假 | 负重 +7 / 上限 55；{} | first_actual 扣 剩 23 | first_plain | {"first_visit":true,"node_type":"rest","steps":1} | 0 / 0 | 0→0 | 1 / 1 | 0→1 | 1 / 1 | 真 | event |
| 2 | 14 | aa7626 | 真 | 假 | 假/假 | 真/假 | 23→22 | 真→真 | 假→假 | 负重 +7 / 上限 55；{} | first_actual 扣 剩 22 | first_junction | {"first_visit":true,"node_type":"junction","steps":2} | 20 / 20 | 0→8 | 1 / 2 | 1→2 | 0 / 0 | 真 | map |
| 3 | 5 | aa7626 | 真 | 假 | 假/假 | 假/假 | 22→21 | 真→真 | 假→假 | 负重 +7 / 上限 55；{} | seen 不扣 剩 22 | unresolved_again | {"first_visit":true,"node_type":"rest","steps":3} | 0 / 1 | 8→8 | 1 / 3 | 2→2 | 1 / 1 | 真 | event |
| 4 | 14 | aa7626 | 假 | 假 | 真/假 | 真/假 | 21→21 | 真→真 | 假→假 | 负重 +7 / 上限 55；{} | seen 不扣 剩 22 | used_again | {"first_visit":false,"node_type":"junction","steps":4} | 1 / 1 | 8→8 | 1 / 4 | 2→2 | 0 / 0 | 真 | map |

事件选择：点 5「不算用掉」成 行动 0 饱腹 23 visited 假；点 5「不算用掉」成 行动 0 饱腹 21 visited 假

### expel（布置）

驱逐取消：4 → 5 进点前挂起再驱逐回 4 → 5 → 4 → 5。布置：食堂开张（委托 grants 记 canteen）、锅里摆 [&"big_pumpkin"]（摆下 1 件）；自由模式种子 9、起点 4、开局信仰 nature、关猎手、体力抬满 9999；出征饱腹 24；驱逐：进点挂起后走 same_steps

| # | 到 | 局 | 宿主首访 | 取消 | 走前 visited / 暂离 | 走后 visited / 暂离 | 饱腹 | 吃饱 | 宽限 | 加成（后） | 副本 | 信仰类 | 原始事件 | 进点分 宿主 / 实际 | 信仰点 | 行动 / 累计 | 探索步 | 进屏 / 事件 | 随机不变 | 屏 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 5 | b70053 | — | 真 | 假/假 | 假/假 | 24→24 | 真→真 | 假→假 | 负重 +7 / 上限 55；{} | cancelled 不扣 剩 24 | cancelled | {"node_type":"rest","steps":1} | 0 / 0 | 0→0 | 1 / 1 | 0→0 | 0 / 0 | 真 | map |
| 2 | 5 | b70053 | 真 | 假 | 假/假 | 假/假 | 24→23 | 真→真 | 假→假 | 负重 +7 / 上限 55；{} | first_actual 扣 剩 23 | first_plain | {"first_visit":true,"node_type":"rest","steps":2} | 0 / 0 | 0→0 | 1 / 2 | 0→1 | 1 / 1 | 真 | event |
| 3 | 4 | b70053 | 假 | 假 | 真/假 | 真/假 | 23→23 | 真→真 | 假→假 | 负重 +7 / 上限 55；{} | seen 不扣 剩 23 | used_again | {"first_visit":false,"node_type":"spawn","steps":3} | 1 / 1 | 0→0 | 1 / 3 | 1→1 | 0 / 0 | 真 | map |
| 4 | 5 | b70053 | 真 | 假 | 假/假 | 假/假 | 23→22 | 真→真 | 假→假 | 负重 +7 / 上限 55；{} | seen 不扣 剩 23 | unresolved_again | {"first_visit":true,"node_type":"rest","steps":4} | 0 / 1 | 0→0 | 1 / 4 | 1→1 | 1 / 1 | 真 | event |

事件选择：点 5「不算用掉」成 行动 0 饱腹 23 visited 假；点 5「不算用掉」成 行动 0 饱腹 22 visited 假

### new_run（自然）

换局同编号：4 → 5「不算用掉」→ 4；另开一局同种子同入口，4 → 5 → 4 → 5。布置：食堂开张（委托 grants 记 canteen）、锅里摆 [&"big_pumpkin"]（摆下 1 件）；自由模式种子 9、起点 4、开局信仰 nature、关猎手、体力抬满 9999；出征饱腹 24；食堂开张（委托 grants 记 canteen）、锅里摆 [&"big_pumpkin"]（摆下 1 件）；自由模式种子 9、起点 4、开局信仰 nature、关猎手、体力抬满 9999；出征饱腹 24

| # | 到 | 局 | 宿主首访 | 取消 | 走前 visited / 暂离 | 走后 visited / 暂离 | 饱腹 | 吃饱 | 宽限 | 加成（后） | 副本 | 信仰类 | 原始事件 | 进点分 宿主 / 实际 | 信仰点 | 行动 / 累计 | 探索步 | 进屏 / 事件 | 随机不变 | 屏 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 5 | 8705bc | 真 | 假 | 假/假 | 假/假 | 24→23 | 真→真 | 假→假 | 负重 +7 / 上限 55；{} | first_actual 扣 剩 23 | first_plain | {"first_visit":true,"node_type":"rest","steps":1} | 0 / 0 | 0→0 | 1 / 1 | 0→1 | 1 / 1 | 真 | event |
| 2 | 4 | 8705bc | 假 | 假 | 真/假 | 真/假 | 23→23 | 真→真 | 假→假 | 负重 +7 / 上限 55；{} | seen 不扣 剩 23 | used_again | {"first_visit":false,"node_type":"spawn","steps":2} | 1 / 1 | 0→0 | 1 / 2 | 1→1 | 0 / 0 | 真 | map |
| 3 | 5 | 69cefd | 真 | 假 | 假/假 | 假/假 | 24→23 | 真→真 | 假→假 | 负重 +7 / 上限 55；{} | first_actual 扣 剩 23 | first_plain | {"first_visit":true,"node_type":"rest","steps":1} | 0 / 0 | 0→0 | 1 / 1 | 0→1 | 1 / 1 | 真 | event |
| 4 | 4 | 69cefd | 假 | 假 | 真/假 | 真/假 | 23→23 | 真→真 | 假→假 | 负重 +7 / 上限 55；{} | seen 不扣 剩 23 | used_again | {"first_visit":false,"node_type":"spawn","steps":2} | 1 / 1 | 0→0 | 1 / 2 | 1→1 | 0 / 0 | 真 | map |
| 5 | 5 | 69cefd | 真 | 假 | 假/假 | 假/假 | 23→22 | 真→真 | 假→假 | 负重 +7 / 上限 55；{} | seen 不扣 剩 23 | unresolved_again | {"first_visit":true,"node_type":"rest","steps":3} | 0 / 1 | 0→0 | 1 / 3 | 1→1 | 1 / 1 | 真 | event |

事件选择：点 5「不算用掉」成 行动 0 饱腹 23 visited 假；点 5「不算用掉」成 行动 0 饱腹 23 visited 假；点 5「不算用掉」成 行动 0 饱腹 22 visited 假

