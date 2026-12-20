# MOD-625 搜索遭遇打赢后接着搜

真实游戏屏（导演 + 叠层）。事件选项按事件屏上真实的墨线按钮（pressed），战前屏「开战」走屏上 start_battle，叠层收起走 flow.hide_overlay（战利品屏收起时没拿的落地）。每步之间等两个真实帧。
编号三类：遭遇前搜索屏亮出来的 = 本次搜索收获；loot_ready 的战利品箱 = 战斗掉落；打赢后再搜亮出来的 = 下一搜新物品。

### 自然输入

| 场景 | 遇敌（第几次搜） | 挂起 / 结束（赢） / 掉落 | 搜索屏亮 / 会话开 | 会话结束原因 | 总账（closed / total） | 点用过 | 体力变动 | buff | 收获在哪 | 掉落在哪 | 下一搜在哪 | 末屏 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| win_again | flame_wolf（2） | 2 / 2（2） / 2 | 1 / 1 | exhausted | 3 / 3 | 是 | — | — | 5 地上、6 地上 | 12 地上、13 地上、14 地上、20 地上、21 地上、22 地上 | — | map |
| win_leave | flame_wolf（2） | 1 / 1（1） / 1 | 1 / 1 | left | 2 / 2 | 是 | — | — | 5 地上、6 地上 | 12 地上、13 地上、14 地上 | — | map |
| win_next | frost_toad（2） | 1 / 1（1） / 1 | 2 / 1 | — | 3 / 3 | 是 | — | — | 5 地上、6 地上 | 13 地上、14 地上、15 地上 | 16 地上、17 地上 | map |
| flee_fail_win | flame_wolf（2） | 1 / 1（1） / 1 | 1 / 1 | left | 2 / 2 | 是 | — | — | 5 地上、6 地上 | 12 地上、13 地上、14 地上 | — | map |
| flee_ok | flame_wolf（2） | 0 / 0（0） / 0 | 1 / 1 | slipped | 2 / 2 | 是 | — | — | 3 地上、4 地上 | — | — | map |

### 布置

| 场景 | 遇敌（第几次搜） | 挂起 / 结束（赢） / 掉落 | 搜索屏亮 / 会话开 | 会话结束原因 | 总账（closed / total） | 点用过 | 体力变动 | buff | 收获在哪 | 掉落在哪 | 下一搜在哪 | 末屏 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| exhausted_win | flame_wolf（2） | 1 / 1（1） / 1 | 1 / 1 | exhausted | 2 / 2 | 是 | — | — | 5 地上、6 地上 | 12 地上、13 地上、14 地上 | — | map |
| flee_cost_win | flame_wolf（2） | 1 / 1（1） / 1 | 1 / 1 | left | 2 / 2 | 是 | -3 flee | weakened:5 | 5 地上、6 地上 | 12 地上、13 地上、14 地上 | — | map |
| flee_drain | flame_wolf（2） | 1 / 1（1） / 1 | 1 / 1 | encounter | 2 / 2 | 是 | -3 flee | weakened:5 | 5 地上、6 地上 | 12 战利品箱、13 战利品箱、14 战利品箱 | — | battle（局结束） |

## win_again：直接迎战获胜：「有人来了」→ 迎战 → 战前屏开战 → 战利品屏收起 →「再搜 / 走」；旧「开战」、旧「迎战」各再按一次；真实再搜（第三次搜又遇上）→ 迎战获胜 → 回的是「搜完了」；旧「开战」、旧「再搜一次」再按；走

- 布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999
- 布置：背包放 ["battle_axe", "chain_mail"]（放下 2 件，编号 [3, 4]）
- 走到点 6：是（路 [5, 6]）
- 编号：本次搜索收获 [5, 6]；战斗掉落 [12, 13, 14, 20, 21, 22]；下一搜新物品 []

| 步 | 做法 | 返回 | 屏 前 → 后 | 按钮（后） | 待战 | 会话（同一个 / 开着 / 搜过 / 上限） | 搜索次数 变化 / 总账 | 体力 后（变化） | buff 新增 | 收获箱 | 战利品箱 | 新落地 | 点用过 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | press_search | pressed | event → search | 关屏 | — | 否 / 是 / 1 / 3 | +1 / 0→1 | 9999（+0） | — | [5, 6] | [] | [] | false→false | option_chosen(搜索)、search_opened、search_shown([5, 6]) |
| 搜·关屏1 | close_search | true | search → event | 再搜一次（倒计时 −1）、离开、整理背包（B） | — | 是 / 是 / 1 / 3 | +0 / 1→1 | 9999（+0） | — | [] | [] | [5, 6] | false→false | event_pending(search_again) |
| 搜·搜2 | press_search | pressed | event → event | 迎战、逃跑（50%）、整理背包（B） | — | 是 / 否 / 2 / 3 | +1 / 1→2 | 9999（+0） | — | [] | [] | [] | false→false | option_chosen(再搜一次)、event_pending(search_encounter) |
| 迎战 | press_option | pressed | event → prebattle | 开战 | flame_wolf | 是 / 否 / 2 / 3 | +0 / 2→2 | 9999（+0） | — | [] | [] | [] | false→false | option_chosen(迎战)、battle_pending(flame_wolf) |
| 开战 | press_fight | true | prebattle → battle | — | — | 是 / 是 / 2 / 3 | +0 / 2→2 | 9999（+0） | — | [] | [12, 13, 14] | [] | false→false | battle_finished(赢)、loot_ready([12, 13, 14])、event_pending(search_again) |
| 看完叠层 | view_overlays | battle、loot | battle → event | 再搜一次（倒计时 −1）、离开、整理背包（B） | — | 是 / 是 / 2 / 3 | +0 / 2→2 | 9999（+0） | — | [] | [] | [12, 13, 14] | false→false | — |
| 旧战前屏「开战」再按（战前屏已释放 → 流程入口 start_battle） | old_fight | false | event → event | 再搜一次（倒计时 −1）、离开、整理背包（B） | — | 是 / 是 / 2 / 3 | +0 / 2→2 | 9999（+0） | — | [] | [] | [] | false→false | — |
| 旧「迎战」按钮再按（按钮已释放） | old_option | gone | event → event | 再搜一次（倒计时 −1）、离开、整理背包（B） | — | 是 / 是 / 2 / 3 | +0 / 2→2 | 9999（+0） | — | [] | [] | [] | false→false | — |
| 再搜 | press_option | pressed | event → event | 迎战、逃跑（50%）、整理背包（B） | — | 是 / 否 / 3 / 3 | +1 / 2→3 | 9999（+0） | — | [] | [] | [] | false→false | option_chosen(再搜一次)、event_pending(search_encounter) |
| 迎战 | press_option | pressed | event → prebattle | 开战 | flame_wolf | 是 / 否 / 3 / 3 | +0 / 3→3 | 9999（+0） | — | [] | [] | [] | false→false | option_chosen(迎战)、battle_pending(flame_wolf) |
| 开战 | press_fight | true | prebattle → battle | — | — | 是 / 是 / 3 / 3 | +0 / 3→3 | 9999（+0） | — | [] | [20, 21, 22] | [] | false→false | battle_finished(赢)、loot_ready([20, 21, 22])、event_pending(search_done) |
| 看完叠层 | view_overlays | battle、loot | battle → event | 离开、整理背包（B） | — | 是 / 是 / 3 / 3 | +0 / 3→3 | 9999（+0） | — | [] | [] | [20, 21, 22] | false→false | — |
| 旧战前屏「开战」再按（战前屏已释放 → 流程入口 start_battle） | old_fight | false | event → event | 离开、整理背包（B） | — | 是 / 是 / 3 / 3 | +0 / 3→3 | 9999（+0） | — | [] | [] | [] | false→false | — |
| 旧「再搜一次」按钮再按（按钮已释放） | old_option | gone | event → event | 离开、整理背包（B） | — | 是 / 是 / 3 / 3 | +0 / 3→3 | 9999（+0） | — | [] | [] | [] | false→false | — |
| 走 | press_option | pressed | event → map | — | — | 否 / 否 / 0 / 0 | -3 / 3→3 | 9999（+0） | — | [] | [] | [] | false→true | option_chosen(离开)、search_closed(exhausted) |
| 看完叠层 | view_overlays | — | map → map | — | — | 否 / 否 / 0 / 0 | +0 / 3→3 | 9999（+0） | — | [] | [] | [] | true→true | — |

## win_leave：直接迎战获胜后在「再搜 / 走」上直接走

- 布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999
- 布置：背包放 ["battle_axe", "chain_mail"]（放下 2 件，编号 [3, 4]）
- 走到点 6：是（路 [5, 6]）
- 编号：本次搜索收获 [5, 6]；战斗掉落 [12, 13, 14]；下一搜新物品 []

| 步 | 做法 | 返回 | 屏 前 → 后 | 按钮（后） | 待战 | 会话（同一个 / 开着 / 搜过 / 上限） | 搜索次数 变化 / 总账 | 体力 后（变化） | buff 新增 | 收获箱 | 战利品箱 | 新落地 | 点用过 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | press_search | pressed | event → search | 关屏 | — | 否 / 是 / 1 / 3 | +1 / 0→1 | 9999（+0） | — | [5, 6] | [] | [] | false→false | option_chosen(搜索)、search_opened、search_shown([5, 6]) |
| 搜·关屏1 | close_search | true | search → event | 再搜一次（倒计时 −1）、离开、整理背包（B） | — | 是 / 是 / 1 / 3 | +0 / 1→1 | 9999（+0） | — | [] | [] | [5, 6] | false→false | event_pending(search_again) |
| 搜·搜2 | press_search | pressed | event → event | 迎战、逃跑（50%）、整理背包（B） | — | 是 / 否 / 2 / 3 | +1 / 1→2 | 9999（+0） | — | [] | [] | [] | false→false | option_chosen(再搜一次)、event_pending(search_encounter) |
| 迎战 | press_option | pressed | event → prebattle | 开战 | flame_wolf | 是 / 否 / 2 / 3 | +0 / 2→2 | 9999（+0） | — | [] | [] | [] | false→false | option_chosen(迎战)、battle_pending(flame_wolf) |
| 开战 | press_fight | true | prebattle → battle | — | — | 是 / 是 / 2 / 3 | +0 / 2→2 | 9999（+0） | — | [] | [12, 13, 14] | [] | false→false | battle_finished(赢)、loot_ready([12, 13, 14])、event_pending(search_again) |
| 看完叠层 | view_overlays | battle、loot | battle → event | 再搜一次（倒计时 −1）、离开、整理背包（B） | — | 是 / 是 / 2 / 3 | +0 / 2→2 | 9999（+0） | — | [] | [] | [12, 13, 14] | false→false | — |
| 旧战前屏「开战」再按（战前屏已释放 → 流程入口 start_battle） | old_fight | false | event → event | 再搜一次（倒计时 −1）、离开、整理背包（B） | — | 是 / 是 / 2 / 3 | +0 / 2→2 | 9999（+0） | — | [] | [] | [] | false→false | — |
| 旧「迎战」按钮再按（按钮已释放） | old_option | gone | event → event | 再搜一次（倒计时 −1）、离开、整理背包（B） | — | 是 / 是 / 2 / 3 | +0 / 2→2 | 9999（+0） | — | [] | [] | [] | false→false | — |
| 走 | press_option | pressed | event → map | — | — | 否 / 否 / 0 / 0 | -2 / 2→2 | 9999（+0） | — | [] | [] | [] | false→true | option_chosen(离开)、search_closed(left) |
| 看完叠层 | view_overlays | — | map → map | — | — | 否 / 否 / 0 / 0 | +0 / 2→2 | 9999（+0） | — | [] | [] | [] | true→true | — |

## win_next：种子 3 点 18：第一次搜翻到东西、第二次遇敌 → 迎战获胜 → 真实再搜（第三次，翻到东西、也是最后一次）→ 关屏 → 旧「开战」、旧「再搜一次」再按 → 走

- 布置：自由模式种子 3、起点 2、关猎手、体力抬满 9999
- 布置：背包放 ["battle_axe", "chain_mail"]（放下 2 件，编号 [3, 4]）
- 走到点 18：是（路 [1, 9, 18]）
- 编号：本次搜索收获 [5, 6]；战斗掉落 [13, 14, 15]；下一搜新物品 [16, 17]

| 步 | 做法 | 返回 | 屏 前 → 后 | 按钮（后） | 待战 | 会话（同一个 / 开着 / 搜过 / 上限） | 搜索次数 变化 / 总账 | 体力 后（变化） | buff 新增 | 收获箱 | 战利品箱 | 新落地 | 点用过 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | press_search | pressed | event → search | 关屏 | — | 否 / 是 / 1 / 3 | +1 / 0→1 | 9999（+0） | — | [5, 6] | [] | [] | false→false | option_chosen(搜索)、search_opened、search_shown([5, 6]) |
| 搜·关屏1 | close_search | true | search → event | 再搜一次（倒计时 −1）、离开、整理背包（B） | — | 是 / 是 / 1 / 3 | +0 / 1→1 | 9999（+0） | — | [] | [] | [5, 6] | false→false | event_pending(search_again) |
| 搜·搜2 | press_search | pressed | event → event | 迎战、逃跑（50%）、整理背包（B） | — | 是 / 否 / 2 / 3 | +1 / 1→2 | 9999（+0） | — | [] | [] | [] | false→false | option_chosen(再搜一次)、event_pending(search_encounter) |
| 迎战 | press_option | pressed | event → prebattle | 开战 | frost_toad | 是 / 否 / 2 / 3 | +0 / 2→2 | 9999（+0） | — | [] | [] | [] | false→false | option_chosen(迎战)、battle_pending(frost_toad) |
| 开战 | press_fight | true | prebattle → battle | — | — | 是 / 是 / 2 / 3 | +0 / 2→2 | 9999（+0） | — | [] | [13, 14, 15] | [] | false→false | battle_finished(赢)、loot_ready([13, 14, 15])、event_pending(search_again) |
| 看完叠层 | view_overlays | battle、loot | battle → event | 再搜一次（倒计时 −1）、离开、整理背包（B） | — | 是 / 是 / 2 / 3 | +0 / 2→2 | 9999（+0） | — | [] | [] | [13, 14, 15] | false→false | — |
| 旧战前屏「开战」再按（战前屏已释放 → 流程入口 start_battle） | old_fight | false | event → event | 再搜一次（倒计时 −1）、离开、整理背包（B） | — | 是 / 是 / 2 / 3 | +0 / 2→2 | 9999（+0） | — | [] | [] | [] | false→false | — |
| 旧「迎战」按钮再按（按钮已释放） | old_option | gone | event → event | 再搜一次（倒计时 −1）、离开、整理背包（B） | — | 是 / 是 / 2 / 3 | +0 / 2→2 | 9999（+0） | — | [] | [] | [] | false→false | — |
| 再搜 | press_option | pressed | event → search | 关屏 | — | 是 / 是 / 3 / 3 | +1 / 2→3 | 9999（+0） | — | [16, 17] | [] | [] | false→false | option_chosen(再搜一次)、search_shown([16, 17]) |
| 关搜索屏 | close_search | true | search → event | 离开、整理背包（B） | — | 是 / 是 / 3 / 3 | +0 / 3→3 | 9999（+0） | — | [] | [] | [16, 17] | false→false | event_pending(search_done) |
| 旧战前屏「开战」再按（战前屏已释放 → 流程入口 start_battle） | old_fight | false | event → event | 离开、整理背包（B） | — | 是 / 是 / 3 / 3 | +0 / 3→3 | 9999（+0） | — | [] | [] | [] | false→false | — |
| 旧「再搜一次」按钮再按（按钮已释放） | old_option | gone | event → event | 离开、整理背包（B） | — | 是 / 是 / 3 / 3 | +0 / 3→3 | 9999（+0） | — | [] | [] | [] | false→false | — |
| 走 | press_option | pressed | event → map | — | — | 否 / 否 / 0 / 0 | -3 / 3→3 | 9999（+0） | — | [] | [] | [] | false→true | option_chosen(离开)、search_closed(exhausted) |
| 看完叠层 | view_overlays | — | map → map | — | — | 否 / 否 / 0 / 0 | +0 / 3→3 | 9999（+0） | — | [] | [] | [] | true→true | — |

## flee_fail_win：5 → 4 → 5 → 4 → 5 再到点 6：逃跑没逃掉（自由模式规则失败扣 0、无 buff）→ 结果页继续 → 战前屏开战获胜 → 旧「开战」、旧「逃跑」再按 → 走

- 布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999
- 布置：背包放 ["battle_axe", "chain_mail"]（放下 2 件，编号 [3, 4]）
- 先走 [5, 4, 5, 4, 5]
- 走到点 6：是（路 [6]）
- 编号：本次搜索收获 [5, 6]；战斗掉落 [12, 13, 14]；下一搜新物品 []

| 步 | 做法 | 返回 | 屏 前 → 后 | 按钮（后） | 待战 | 会话（同一个 / 开着 / 搜过 / 上限） | 搜索次数 变化 / 总账 | 体力 后（变化） | buff 新增 | 收获箱 | 战利品箱 | 新落地 | 点用过 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | press_search | pressed | event → search | 关屏 | — | 否 / 是 / 1 / 3 | +1 / 0→1 | 9999（+0） | — | [5, 6] | [] | [] | false→false | option_chosen(搜索)、search_opened、search_shown([5, 6]) |
| 搜·关屏1 | close_search | true | search → event | 再搜一次（倒计时 −1）、离开、整理背包（B） | — | 是 / 是 / 1 / 3 | +0 / 1→1 | 9999（+0） | — | [] | [] | [5, 6] | false→false | event_pending(search_again) |
| 搜·搜2 | press_search | pressed | event → event | 迎战、逃跑（50%）、整理背包（B） | — | 是 / 否 / 2 / 3 | +1 / 1→2 | 9999（+0） | — | [] | [] | [] | false→false | option_chosen(再搜一次)、event_pending(search_encounter) |
| 逃跑 | press_option | pressed | event → event | 继续 | flame_wolf | 是 / 否 / 2 / 3 | +0 / 2→2 | 9999（+0） | — | [] | [] | [] | false→false | option_chosen(逃跑)、battle_pending(flame_wolf) |
| 结果页「继续」 | press_option | pressed | event → prebattle | 开战 | flame_wolf | 是 / 否 / 2 / 3 | +0 / 2→2 | 9999（+0） | — | [] | [] | [] | false→false | — |
| 开战 | press_fight | true | prebattle → battle | — | — | 是 / 是 / 2 / 3 | +0 / 2→2 | 9999（+0） | — | [] | [12, 13, 14] | [] | false→false | battle_finished(赢)、loot_ready([12, 13, 14])、event_pending(search_again) |
| 看完叠层 | view_overlays | battle、loot | battle → event | 再搜一次（倒计时 −1）、离开、整理背包（B） | — | 是 / 是 / 2 / 3 | +0 / 2→2 | 9999（+0） | — | [] | [] | [12, 13, 14] | false→false | — |
| 旧战前屏「开战」再按（战前屏已释放 → 流程入口 start_battle） | old_fight | false | event → event | 再搜一次（倒计时 −1）、离开、整理背包（B） | — | 是 / 是 / 2 / 3 | +0 / 2→2 | 9999（+0） | — | [] | [] | [] | false→false | — |
| 旧「逃跑」按钮再按（按钮已释放） | old_option | gone | event → event | 再搜一次（倒计时 −1）、离开、整理背包（B） | — | 是 / 是 / 2 / 3 | +0 / 2→2 | 9999（+0） | — | [] | [] | [] | false→false | — |
| 走 | press_option | pressed | event → map | — | — | 否 / 否 / 0 / 0 | -2 / 2→2 | 9999（+0） | — | [] | [] | [] | false→true | option_chosen(离开)、search_closed(left) |
| 看完叠层 | view_overlays | — | map → map | — | — | 否 / 否 / 0 / 0 | +0 / 2→2 | 9999（+0） | — | [] | [] | [] | true→true | — |

## flee_ok：5 → 4 → 5 再到点 6：逃跑逃掉（会话 slipped、点用过）；旧「迎战」「逃跑」按钮再按

- 布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999
- 先走 [5, 4, 5]
- 走到点 6：是（路 [6]）
- 编号：本次搜索收获 [3, 4]；战斗掉落 []；下一搜新物品 []

| 步 | 做法 | 返回 | 屏 前 → 后 | 按钮（后） | 待战 | 会话（同一个 / 开着 / 搜过 / 上限） | 搜索次数 变化 / 总账 | 体力 后（变化） | buff 新增 | 收获箱 | 战利品箱 | 新落地 | 点用过 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | press_search | pressed | event → search | 关屏 | — | 否 / 是 / 1 / 3 | +1 / 0→1 | 9999（+0） | — | [3, 4] | [] | [] | false→false | option_chosen(搜索)、search_opened、search_shown([3, 4]) |
| 搜·关屏1 | close_search | true | search → event | 再搜一次（倒计时 −1）、离开、整理背包（B） | — | 是 / 是 / 1 / 3 | +0 / 1→1 | 9999（+0） | — | [] | [] | [3, 4] | false→false | event_pending(search_again) |
| 搜·搜2 | press_search | pressed | event → event | 迎战、逃跑（50%）、整理背包（B） | — | 是 / 否 / 2 / 3 | +1 / 1→2 | 9999（+0） | — | [] | [] | [] | false→false | option_chosen(再搜一次)、event_pending(search_encounter) |
| 逃跑 | press_option | pressed | event → event | 继续 | — | 否 / 否 / 0 / 0 | -2 / 2→2 | 9999（+0） | — | [] | [] | [] | false→true | option_chosen(逃跑)、search_closed(slipped) |
| 结果页「继续」 | press_option | pressed | event → map | — | — | 否 / 否 / 0 / 0 | +0 / 2→2 | 9999（+0） | — | [] | [] | [] | true→true | — |
| 旧「迎战」按钮再按（按钮已释放） | old_option | gone | map → map | — | — | 否 / 否 / 0 / 0 | +0 / 2→2 | 9999（+0） | — | [] | [] | [] | true→true | — |
| 旧「逃跑」按钮再按（按钮已释放） | old_option | gone | map → map | — | — | 否 / 否 / 0 / 0 | +0 / 2→2 | 9999（+0） | — | [] | [] | [] | true→true | — |

## exhausted_win：布置：点 6 写 search_max = 2（遇敌那一次就是最后一次）→ 迎战获胜 → 回到的是「搜完了」→ 走

- 布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999
- 布置：点 6 内容写 search_max = 2（遇敌那一次就是最后一次）
- 布置：背包放 ["battle_axe", "chain_mail"]（放下 2 件，编号 [3, 4]）
- 走到点 6：是（路 [5, 6]）
- 编号：本次搜索收获 [5, 6]；战斗掉落 [12, 13, 14]；下一搜新物品 []

| 步 | 做法 | 返回 | 屏 前 → 后 | 按钮（后） | 待战 | 会话（同一个 / 开着 / 搜过 / 上限） | 搜索次数 变化 / 总账 | 体力 后（变化） | buff 新增 | 收获箱 | 战利品箱 | 新落地 | 点用过 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | press_search | pressed | event → search | 关屏 | — | 否 / 是 / 1 / 2 | +1 / 0→1 | 9999（+0） | — | [5, 6] | [] | [] | false→false | option_chosen(搜索)、search_opened、search_shown([5, 6]) |
| 搜·关屏1 | close_search | true | search → event | 再搜一次（倒计时 −1）、离开、整理背包（B） | — | 是 / 是 / 1 / 2 | +0 / 1→1 | 9999（+0） | — | [] | [] | [5, 6] | false→false | event_pending(search_again) |
| 搜·搜2 | press_search | pressed | event → event | 迎战、逃跑（50%）、整理背包（B） | — | 是 / 否 / 2 / 2 | +1 / 1→2 | 9999（+0） | — | [] | [] | [] | false→false | option_chosen(再搜一次)、event_pending(search_encounter) |
| 迎战 | press_option | pressed | event → prebattle | 开战 | flame_wolf | 是 / 否 / 2 / 2 | +0 / 2→2 | 9999（+0） | — | [] | [] | [] | false→false | option_chosen(迎战)、battle_pending(flame_wolf) |
| 开战 | press_fight | true | prebattle → battle | — | — | 是 / 是 / 2 / 2 | +0 / 2→2 | 9999（+0） | — | [] | [12, 13, 14] | [] | false→false | battle_finished(赢)、loot_ready([12, 13, 14])、event_pending(search_done) |
| 看完叠层 | view_overlays | battle、loot | battle → event | 离开、整理背包（B） | — | 是 / 是 / 2 / 2 | +0 / 2→2 | 9999（+0） | — | [] | [] | [12, 13, 14] | false→false | — |
| 旧战前屏「开战」再按（战前屏已释放 → 流程入口 start_battle） | old_fight | false | event → event | 离开、整理背包（B） | — | 是 / 是 / 2 / 2 | +0 / 2→2 | 9999（+0） | — | [] | [] | [] | false→false | — |
| 旧「迎战」按钮再按（按钮已释放） | old_option | gone | event → event | 离开、整理背包（B） | — | 是 / 是 / 2 / 2 | +0 / 2→2 | 9999（+0） | — | [] | [] | [] | false→false | — |
| 走 | press_option | pressed | event → map | — | — | 否 / 否 / 0 / 0 | -2 / 2→2 | 9999（+0） | — | [] | [] | [] | false→true | option_chosen(离开)、search_closed(exhausted) |
| 看完叠层 | view_overlays | — | map → map | — | — | 否 / 否 / 0 / 0 | +0 / 2→2 | 9999（+0） | — | [] | [] | [] | true→true | — |

## flee_cost_win：布置：逃跑成功率 0、失败扣 3 体力、背「虚弱」→ 逃跑没逃掉 → 结果页继续 → 天平不求饶 → 开战获胜 → 走

- 布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999
- 布置：逃跑规则改为成功率 0.00、失败扣体力 3、失败 buff weakened（原 {"chance":0.5,"fail_buff":"","fail_vitality":0}）
- 布置：背包放 ["battle_axe", "chain_mail"]（放下 2 件，编号 [3, 4]）
- 走到点 6：是（路 [5, 6]）
- 编号：本次搜索收获 [5, 6]；战斗掉落 [12, 13, 14]；下一搜新物品 []

| 步 | 做法 | 返回 | 屏 前 → 后 | 按钮（后） | 待战 | 会话（同一个 / 开着 / 搜过 / 上限） | 搜索次数 变化 / 总账 | 体力 后（变化） | buff 新增 | 收获箱 | 战利品箱 | 新落地 | 点用过 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | press_search | pressed | event → search | 关屏 | — | 否 / 是 / 1 / 3 | +1 / 0→1 | 9999（+0） | — | [5, 6] | [] | [] | false→false | option_chosen(搜索)、search_opened、search_shown([5, 6]) |
| 搜·关屏1 | close_search | true | search → event | 再搜一次（倒计时 −1）、离开、整理背包（B） | — | 是 / 是 / 1 / 3 | +0 / 1→1 | 9999（+0） | — | [] | [] | [5, 6] | false→false | event_pending(search_again) |
| 搜·搜2 | press_search | pressed | event → event | 迎战、逃跑（0%）、整理背包（B） | — | 是 / 否 / 2 / 3 | +1 / 1→2 | 9999（+0） | — | [] | [] | [] | false→false | option_chosen(再搜一次)、event_pending(search_encounter) |
| 逃跑 | press_option | pressed | event → event | 继续 | flame_wolf | 是 / 否 / 2 / 3 | +0 / 2→2 | 9999（+0） | weakened:5 | [] | [] | [] | false→false | option_chosen(逃跑)、ransom_offered、battle_pending(flame_wolf) |
| 结果页「继续」 | press_option | pressed | event → ransom | 不求饶 | flame_wolf | 是 / 否 / 2 / 3 | +0 / 2→2 | 9999（+0） | — | [] | [] | [] | false→false | — |
| 天平「不求饶」 | press_refuse | true | ransom → prebattle | 开战 | flame_wolf | 是 / 否 / 2 / 3 | +0 / 2→2 | 9996（-3） | — | [] | [] | [] | false→false | vitality(-3 flee)、ransom_settled |
| 开战 | press_fight | true | prebattle → battle | — | — | 是 / 是 / 2 / 3 | +0 / 2→2 | 9996（+0） | — | [] | [12, 13, 14] | [] | false→false | battle_finished(赢)、loot_ready([12, 13, 14])、event_pending(search_again) |
| 看完叠层 | view_overlays | battle、loot | battle → event | 再搜一次（倒计时 −1）、离开、整理背包（B） | — | 是 / 是 / 2 / 3 | +0 / 2→2 | 9996（+0） | — | [] | [] | [12, 13, 14] | false→false | — |
| 旧战前屏「开战」再按（战前屏已释放 → 流程入口 start_battle） | old_fight | false | event → event | 再搜一次（倒计时 −1）、离开、整理背包（B） | — | 是 / 是 / 2 / 3 | +0 / 2→2 | 9996（+0） | — | [] | [] | [] | false→false | — |
| 旧「逃跑」按钮再按（按钮已释放） | old_option | gone | event → event | 再搜一次（倒计时 −1）、离开、整理背包（B） | — | 是 / 是 / 2 / 3 | +0 / 2→2 | 9996（+0） | — | [] | [] | [] | false→false | — |
| 走 | press_option | pressed | event → map | — | — | 否 / 否 / 0 / 0 | -2 / 2→2 | 9996（+0） | — | [] | [] | [] | false→true | option_chosen(离开)、search_closed(left) |
| 看完叠层 | view_overlays | — | map → map | — | — | 否 / 否 / 0 / 0 | +0 / 2→2 | 9996（+0） | — | [] | [] | [] | true→true | — |

## flee_drain：布置：同上，遇敌时体力摆到 3 → 逃跑没逃掉 → 天平不求饶、体力扣光 → 整局结束；旧「逃跑」再按；再走流程入口 start_battle（不是真实按钮）

- 布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999
- 布置：逃跑规则改为成功率 0.00、失败扣体力 3、失败 buff weakened（原 {"chance":0.5,"fail_buff":"","fail_vitality":0}）
- 布置：背包放 ["battle_axe", "chain_mail"]（放下 2 件，编号 [3, 4]）
- 布置：体力摆到 3 / 9999
- 走到点 6：是（路 [5, 6]）
- 编号：本次搜索收获 [5, 6]；战斗掉落 [12, 13, 14]；下一搜新物品 []

| 步 | 做法 | 返回 | 屏 前 → 后 | 按钮（后） | 待战 | 会话（同一个 / 开着 / 搜过 / 上限） | 搜索次数 变化 / 总账 | 体力 后（变化） | buff 新增 | 收获箱 | 战利品箱 | 新落地 | 点用过 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | press_search | pressed | event → search | 关屏 | — | 否 / 是 / 1 / 3 | +1 / 0→1 | 9999（+0） | — | [5, 6] | [] | [] | false→false | option_chosen(搜索)、search_opened、search_shown([5, 6]) |
| 搜·关屏1 | close_search | true | search → event | 再搜一次（倒计时 −1）、离开、整理背包（B） | — | 是 / 是 / 1 / 3 | +0 / 1→1 | 9999（+0） | — | [] | [] | [5, 6] | false→false | event_pending(search_again) |
| 搜·搜2 | press_search | pressed | event → event | 迎战、逃跑（0%）、整理背包（B） | — | 是 / 否 / 2 / 3 | +1 / 1→2 | 9999（+0） | — | [] | [] | [] | false→false | option_chosen(再搜一次)、event_pending(search_encounter) |
| 逃跑 | press_option | pressed | event → event | 继续 | flame_wolf | 是 / 否 / 2 / 3 | +0 / 2→2 | 3（+0） | weakened:5 | [] | [] | [] | false→false | option_chosen(逃跑)、ransom_offered、battle_pending(flame_wolf) |
| 结果页「继续」 | press_option | pressed | event → ransom | 不求饶 | flame_wolf | 是 / 否 / 2 / 3 | +0 / 2→2 | 3（+0） | — | [] | [] | [] | false→false | — |
| 天平「不求饶」 | press_refuse | true | ransom → result | — | flame_wolf | 是 / 否 / 2 / 3 | +0 / 2→2 | 0（-3） | — | [] | [] | [] | false→false | vitality(-3 flee)、defeated(vitality_depleted)、ransom_settled |
| 旧「逃跑」按钮再按（按钮已释放） | old_option | gone | result → result | — | flame_wolf | 是 / 否 / 2 / 3 | +0 / 2→2 | 0（+0） | — | [] | [] | [] | false→false | — |
| 流程入口 start_battle（不是真实按钮） | flow_start_battle | true | result → battle | — | — | 否 / 否 / 0 / 0 | -2 / 2→2 | 0（+0） | — | [] | [12, 13, 14] | [] | false→true | battle_finished(赢)、loot_ready([12, 13, 14])、search_closed(encounter) |

## 两轮隔离重放

| 场景 | 第一个差异 |
|---|---|
| win_again | 无 |
| win_leave | 无 |
| win_next | 无 |
| flee_fail_win | 无 |
| flee_ok | 无 |
| exhausted_win | 无 |
| flee_cost_win | 无 |
| flee_drain | 无 |

