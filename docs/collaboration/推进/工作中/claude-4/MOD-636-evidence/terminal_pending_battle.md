# MOD-636 体力耗尽结算后残留待战与迟到输入

真实游戏屏：自由模式种子 9、第 1 个入口，点 6 搜到遇敌（幼年焰狼），按「逃跑」（成功率摆成 0）→ 结果页「继续」→ 天平「不求饶」。背包放战斧 + 锁子甲（构造）。

## 总表

| 场景 | 版本 | 结束在第几步 | 阶段 | 终局后开战 | 终局后掉落 | 终局后会话关闭 | 终局后进账 | 结算次数 | 待战残留 | 副本请求 |
|---|---|---|---|---|---|---|---|---|---|---|
| default_3 | 原样 | -1 | on_map | 0 | 0 | 0 | 0 | 0 | 无 | — |
| default_3 | 副本 | -1 | on_map | 0 | 0 | 0 | 0 | 0 | 无 | button:放行 |
| default_4 | 原样 | -1 | on_map | 0 | 0 | 0 | 0 | 0 | 无 | — |
| default_4 | 副本 | -1 | on_map | 0 | 0 | 0 | 0 | 0 | 无 | button:放行 |
| cost_4 | 原样 | -1 | on_map | 0 | 0 | 0 | 0 | 0 | 无 | — |
| cost_4 | 副本 | -1 | on_map | 0 | 0 | 0 | 0 | 0 | 无 | button:放行 |
| same_frame | 原样 | 5 | defeated | 1 | 1 | 1 | 0 | 1 | 无 | — |
| same_frame | 副本 | 5 | defeated | 0 | 0 | 0 | 0 | 1 | 有 | direct:拒绝 run_over |
| next_frame | 原样 | 5 | defeated | 1 | 1 | 1 | 10 | 1 | 无 | — |
| next_frame | 副本 | 5 | defeated | 0 | 0 | 0 | 0 | 1 | 有 | direct:拒绝 run_over |
| repeat | 原样 | 5 | defeated | 1 | 1 | 1 | 10 | 1 | 无 | — |
| repeat | 副本 | 5 | defeated | 0 | 0 | 0 | 0 | 1 | 有 | direct:拒绝 run_over, direct:拒绝 run_over |
| ambush | 原样 | 5 | defeated | 0 | 0 | 0 | 0 | 1 | 有 | — |
| ambush | 副本 | 5 | defeated | 0 | 0 | 0 | 0 | 1 | 有 | ambush:拒绝 run_over |
| smite | 原样 | 5 | defeated | 1 | 1 | 1 | 10 | 1 | 无 | — |
| smite | 副本 | 5 | defeated | 0 | 0 | 0 | 0 | 1 | 有 | smite:拒绝 run_over |
| result_buttons | 原样 | 5 | defeated | 0 | 0 | 0 | 0 | 1 | 有 | — |
| result_buttons | 副本 | 5 | defeated | 0 | 0 | 0 | 0 | 1 | 有 | — |
| setup_late | 原样 | 5 | defeated | 1 | 1 | 1 | 10 | 1 | 无 | — |
| setup_late | 副本 | 5 | defeated | 0 | 0 | 0 | 0 | 1 | 有 | direct:拒绝 run_over |
| new_run | 原样 | 5 | defeated | 0 | 0 | 0 | 0 | 1 | 有 | — |
| new_run | 副本 | 5 | defeated | 0 | 0 | 0 | 0 | 1 | 有 | direct:拒绝 no_battle |

## 延迟回调（真实帧）

- 原样：回调跑了 1 次（返回 true）；不求饶后阶段 defeated、待战 true → 下一帧后待战 false、战利品箱 [12, 13, 14]、开战信号共 1 次
- 副本：回调跑了 1 次（返回 refused:run_over）；不求饶后阶段 defeated、待战 true → 下一帧后待战 true、战利品箱 []、开战信号共 0 次

## 详细

### default_3 · 原样

默认规则（失败扣 0、无 buff），体力 3：逃跑没逃掉 → 战前屏开战。布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999；布置：逃跑规则改为成功率 0.00、失败扣体力 0、失败 buff 空（原 {"chance":0.5,"fail_buff":"","fail_vitality":0}）；布置：背包放 [&"battle_axe", &"chain_mail"]（放下 2 件，编号 [3, 4]）；布置：体力摆到 3 / 9999

| 这一下 | 返回 | 屏 | 阶段 | 体力 | 钱 | 待战 | 会话 / 关闭 | 总账 | 战利品箱 | 随机 | 结算 | 按得到的 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | pressed | search | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 关屏 | option_chosen → search_opened → search_shown |
| 搜·关屏1 | true | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | event_pending |
| 搜·搜2 | pressed | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 迎战, 逃跑（0%）, 整理背包（B） | option_chosen → event_pending |
| 逃跑 | pressed | event | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 继续 | option_chosen → battle_pending |
| 结果页「继续」 | pressed | prebattle | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 开战 | — |
| 天平「不求饶」 | no_screen | prebattle | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 开战 | — |
| 战前屏「开战」 | true | battle | on_map | 3/9999 | 10 | 无 | 开 / 0 | 0/2 | [12, 13, 14] | 770186 | 0 | @Button@2097, @Button@2099, @Button@2100, @Button@2101 | battle_finished → loot_ready → event_pending |
| 旧战前屏「开战」再按 | no_screen | event | on_map | 3/9999 | 10 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | — |

### default_3 · 副本

默认规则（失败扣 0、无 buff），体力 3：逃跑没逃掉 → 战前屏开战。布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999；布置：逃跑规则改为成功率 0.00、失败扣体力 0、失败 buff 空（原 {"chance":0.5,"fail_buff":"","fail_vitality":0}）；布置：背包放 [&"battle_axe", &"chain_mail"]（放下 2 件，编号 [3, 4]）；布置：体力摆到 3 / 9999

| 这一下 | 返回 | 屏 | 阶段 | 体力 | 钱 | 待战 | 会话 / 关闭 | 总账 | 战利品箱 | 随机 | 结算 | 按得到的 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | pressed | search | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 关屏 | option_chosen → search_opened → search_shown |
| 搜·关屏1 | true | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | event_pending |
| 搜·搜2 | pressed | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 迎战, 逃跑（0%）, 整理背包（B） | option_chosen → event_pending |
| 逃跑 | pressed | event | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 继续 | option_chosen → battle_pending |
| 结果页「继续」 | pressed | prebattle | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 开战 | — |
| 天平「不求饶」 | no_screen | prebattle | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 开战 | — |
| 战前屏「开战」 | true | battle | on_map | 3/9999 | 10 | 无 | 开 / 0 | 0/2 | [12, 13, 14] | 770186 | 0 | @Button@4738, @Button@4740, @Button@4741, @Button@4742 | battle_finished → loot_ready → event_pending |
| 旧战前屏「开战」再按 | no_screen | event | on_map | 3/9999 | 10 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | — |

### default_4 · 原样

默认规则，体力 4：同上。布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999；布置：逃跑规则改为成功率 0.00、失败扣体力 0、失败 buff 空（原 {"chance":0.5,"fail_buff":"","fail_vitality":0}）；布置：背包放 [&"battle_axe", &"chain_mail"]（放下 2 件，编号 [3, 4]）；布置：体力摆到 4 / 9999

| 这一下 | 返回 | 屏 | 阶段 | 体力 | 钱 | 待战 | 会话 / 关闭 | 总账 | 战利品箱 | 随机 | 结算 | 按得到的 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | pressed | search | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 关屏 | option_chosen → search_opened → search_shown |
| 搜·关屏1 | true | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | event_pending |
| 搜·搜2 | pressed | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 迎战, 逃跑（0%）, 整理背包（B） | option_chosen → event_pending |
| 逃跑 | pressed | event | on_map | 4/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 继续 | option_chosen → battle_pending |
| 结果页「继续」 | pressed | prebattle | on_map | 4/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 开战 | — |
| 天平「不求饶」 | no_screen | prebattle | on_map | 4/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 开战 | — |
| 战前屏「开战」 | true | battle | on_map | 4/9999 | 10 | 无 | 开 / 0 | 0/2 | [12, 13, 14] | 770186 | 0 | @Button@7379, @Button@7381, @Button@7382, @Button@7383 | battle_finished → loot_ready → event_pending |
| 旧战前屏「开战」再按 | no_screen | event | on_map | 4/9999 | 10 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | — |

### default_4 · 副本

默认规则，体力 4：同上。布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999；布置：逃跑规则改为成功率 0.00、失败扣体力 0、失败 buff 空（原 {"chance":0.5,"fail_buff":"","fail_vitality":0}）；布置：背包放 [&"battle_axe", &"chain_mail"]（放下 2 件，编号 [3, 4]）；布置：体力摆到 4 / 9999

| 这一下 | 返回 | 屏 | 阶段 | 体力 | 钱 | 待战 | 会话 / 关闭 | 总账 | 战利品箱 | 随机 | 结算 | 按得到的 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | pressed | search | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 关屏 | option_chosen → search_opened → search_shown |
| 搜·关屏1 | true | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | event_pending |
| 搜·搜2 | pressed | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 迎战, 逃跑（0%）, 整理背包（B） | option_chosen → event_pending |
| 逃跑 | pressed | event | on_map | 4/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 继续 | option_chosen → battle_pending |
| 结果页「继续」 | pressed | prebattle | on_map | 4/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 开战 | — |
| 天平「不求饶」 | no_screen | prebattle | on_map | 4/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 开战 | — |
| 战前屏「开战」 | true | battle | on_map | 4/9999 | 10 | 无 | 开 / 0 | 0/2 | [12, 13, 14] | 770186 | 0 | @Button@10020, @Button@10022, @Button@10023, @Button@10024 | battle_finished → loot_ready → event_pending |
| 旧战前屏「开战」再按 | no_screen | event | on_map | 4/9999 | 10 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | — |

### cost_4 · 原样

构造失败扣 3、背虚弱，体力 4：不求饶剩 1 → 战前屏开战（正常未耗尽）。布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999；布置：逃跑规则改为成功率 0.00、失败扣体力 3、失败 buff weakened（原 {"chance":0.5,"fail_buff":"","fail_vitality":0}）；布置：背包放 [&"battle_axe", &"chain_mail"]（放下 2 件，编号 [3, 4]）；布置：体力摆到 4 / 9999

| 这一下 | 返回 | 屏 | 阶段 | 体力 | 钱 | 待战 | 会话 / 关闭 | 总账 | 战利品箱 | 随机 | 结算 | 按得到的 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | pressed | search | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 关屏 | option_chosen → search_opened → search_shown |
| 搜·关屏1 | true | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | event_pending |
| 搜·搜2 | pressed | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 迎战, 逃跑（0%）, 整理背包（B） | option_chosen → event_pending |
| 逃跑 | pressed | event | on_map | 4/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 继续 | option_chosen → ransom_offered → battle_pending |
| 结果页「继续」 | pressed | ransom | on_map | 4/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 不求饶 | — |
| 天平「不求饶」 | true | prebattle | on_map | 1/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 开战 | vitality(flee) → ransom_settled |
| 战前屏「开战」 | true | battle | on_map | 1/9999 | 10 | 无 | 开 / 0 | 0/2 | [12, 13, 14] | 770186 | 0 | @Button@12957, @Button@12959, @Button@12960, @Button@12961 | battle_finished → loot_ready → event_pending |
| 旧战前屏「开战」再按 | no_screen | event | on_map | 1/9999 | 10 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | — |

### cost_4 · 副本

构造失败扣 3、背虚弱，体力 4：不求饶剩 1 → 战前屏开战（正常未耗尽）。布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999；布置：逃跑规则改为成功率 0.00、失败扣体力 3、失败 buff weakened（原 {"chance":0.5,"fail_buff":"","fail_vitality":0}）；布置：背包放 [&"battle_axe", &"chain_mail"]（放下 2 件，编号 [3, 4]）；布置：体力摆到 4 / 9999

| 这一下 | 返回 | 屏 | 阶段 | 体力 | 钱 | 待战 | 会话 / 关闭 | 总账 | 战利品箱 | 随机 | 结算 | 按得到的 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | pressed | search | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 关屏 | option_chosen → search_opened → search_shown |
| 搜·关屏1 | true | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | event_pending |
| 搜·搜2 | pressed | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 迎战, 逃跑（0%）, 整理背包（B） | option_chosen → event_pending |
| 逃跑 | pressed | event | on_map | 4/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 继续 | option_chosen → ransom_offered → battle_pending |
| 结果页「继续」 | pressed | ransom | on_map | 4/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 不求饶 | — |
| 天平「不求饶」 | true | prebattle | on_map | 1/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 开战 | vitality(flee) → ransom_settled |
| 战前屏「开战」 | true | battle | on_map | 1/9999 | 10 | 无 | 开 / 0 | 0/2 | [12, 13, 14] | 770186 | 0 | @Button@15909, @Button@15911, @Button@15912, @Button@15913 | battle_finished → loot_ready → event_pending |
| 旧战前屏「开战」再按 | no_screen | event | on_map | 1/9999 | 10 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | — |

### same_frame · 原样

构造扣 3，体力 3：不求饶扣光，同一下里紧接着直接调流程 start_battle。布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999；布置：逃跑规则改为成功率 0.00、失败扣体力 3、失败 buff weakened（原 {"chance":0.5,"fail_buff":"","fail_vitality":0}）；布置：背包放 [&"battle_axe", &"chain_mail"]（放下 2 件，编号 [3, 4]）；布置：体力摆到 3 / 9999

| 这一下 | 返回 | 屏 | 阶段 | 体力 | 钱 | 待战 | 会话 / 关闭 | 总账 | 战利品箱 | 随机 | 结算 | 按得到的 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | pressed | search | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 关屏 | option_chosen → search_opened → search_shown |
| 搜·关屏1 | true | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | event_pending |
| 搜·搜2 | pressed | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 迎战, 逃跑（0%）, 整理背包（B） | option_chosen → event_pending |
| 逃跑 | pressed | event | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 继续 | option_chosen → ransom_offered → battle_pending |
| 结果页「继续」 | pressed | ransom | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 不求饶 | — |
| 不求饶 + 同一下 start_battle | [true, true] | battle | defeated | 0/9999 | 10 | 无 | 无 / 1 | 2/2 | [12, 13, 14] | 770186 | 1 | @Button@18727, @Button@18729, @Button@18730, @Button@18731 | vitality(flee) → phase(vitality_depleted) → defeated(vitality_depleted) → ransom_settled → battle_finished → loot_ready → search_closed(encounter) |

### same_frame · 副本

构造扣 3，体力 3：不求饶扣光，同一下里紧接着直接调流程 start_battle。布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999；布置：逃跑规则改为成功率 0.00、失败扣体力 3、失败 buff weakened（原 {"chance":0.5,"fail_buff":"","fail_vitality":0}）；布置：背包放 [&"battle_axe", &"chain_mail"]（放下 2 件，编号 [3, 4]）；布置：体力摆到 3 / 9999

| 这一下 | 返回 | 屏 | 阶段 | 体力 | 钱 | 待战 | 会话 / 关闭 | 总账 | 战利品箱 | 随机 | 结算 | 按得到的 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | pressed | search | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 关屏 | option_chosen → search_opened → search_shown |
| 搜·关屏1 | true | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | event_pending |
| 搜·搜2 | pressed | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 迎战, 逃跑（0%）, 整理背包（B） | option_chosen → event_pending |
| 逃跑 | pressed | event | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 继续 | option_chosen → ransom_offered → battle_pending |
| 结果页「继续」 | pressed | ransom | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 不求饶 | — |
| 不求饶 + 同一下 start_battle | [true, "refused:run_over"] | result | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | 继续（看不见或灰） | vitality(flee) → phase(vitality_depleted) → defeated(vitality_depleted) → ransom_settled |

### next_frame · 原样

同上，下一帧直接调 start_battle。布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999；布置：逃跑规则改为成功率 0.00、失败扣体力 3、失败 buff weakened（原 {"chance":0.5,"fail_buff":"","fail_vitality":0}）；布置：背包放 [&"battle_axe", &"chain_mail"]（放下 2 件，编号 [3, 4]）；布置：体力摆到 3 / 9999

不求饶后屏上按得到的：继续（看不见或灰）

| 这一下 | 返回 | 屏 | 阶段 | 体力 | 钱 | 待战 | 会话 / 关闭 | 总账 | 战利品箱 | 随机 | 结算 | 按得到的 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | pressed | search | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 关屏 | option_chosen → search_opened → search_shown |
| 搜·关屏1 | true | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | event_pending |
| 搜·搜2 | pressed | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 迎战, 逃跑（0%）, 整理背包（B） | option_chosen → event_pending |
| 逃跑 | pressed | event | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 继续 | option_chosen → ransom_offered → battle_pending |
| 结果页「继续」 | pressed | ransom | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 不求饶 | — |
| 天平「不求饶」 | true | result | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | 继续（看不见或灰） | vitality(flee) → phase(vitality_depleted) → defeated(vitality_depleted) → ransom_settled |
| 下一帧 start_battle | true | battle | defeated | 0/9999 | 10 | 无 | 无 / 1 | 2/2 | [12, 13, 14] | 770186 | 1 | @Button@23233, @Button@23235, @Button@23236, @Button@23237 | battle_finished → loot_ready → search_closed(encounter) |

### next_frame · 副本

同上，下一帧直接调 start_battle。布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999；布置：逃跑规则改为成功率 0.00、失败扣体力 3、失败 buff weakened（原 {"chance":0.5,"fail_buff":"","fail_vitality":0}）；布置：背包放 [&"battle_axe", &"chain_mail"]（放下 2 件，编号 [3, 4]）；布置：体力摆到 3 / 9999

不求饶后屏上按得到的：继续（看不见或灰）

| 这一下 | 返回 | 屏 | 阶段 | 体力 | 钱 | 待战 | 会话 / 关闭 | 总账 | 战利品箱 | 随机 | 结算 | 按得到的 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | pressed | search | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 关屏 | option_chosen → search_opened → search_shown |
| 搜·关屏1 | true | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | event_pending |
| 搜·搜2 | pressed | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 迎战, 逃跑（0%）, 整理背包（B） | option_chosen → event_pending |
| 逃跑 | pressed | event | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 继续 | option_chosen → ransom_offered → battle_pending |
| 结果页「继续」 | pressed | ransom | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 不求饶 | — |
| 天平「不求饶」 | true | result | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | 继续（看不见或灰） | vitality(flee) → phase(vitality_depleted) → defeated(vitality_depleted) → ransom_settled |
| 下一帧 start_battle | refused:run_over | result | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | 继续（看不见或灰） | — |

### repeat · 原样

同上，下一帧连调两次 start_battle。布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999；布置：逃跑规则改为成功率 0.00、失败扣体力 3、失败 buff weakened（原 {"chance":0.5,"fail_buff":"","fail_vitality":0}）；布置：背包放 [&"battle_axe", &"chain_mail"]（放下 2 件，编号 [3, 4]）；布置：体力摆到 3 / 9999

不求饶后屏上按得到的：继续（看不见或灰）

| 这一下 | 返回 | 屏 | 阶段 | 体力 | 钱 | 待战 | 会话 / 关闭 | 总账 | 战利品箱 | 随机 | 结算 | 按得到的 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | pressed | search | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 关屏 | option_chosen → search_opened → search_shown |
| 搜·关屏1 | true | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | event_pending |
| 搜·搜2 | pressed | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 迎战, 逃跑（0%）, 整理背包（B） | option_chosen → event_pending |
| 逃跑 | pressed | event | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 继续 | option_chosen → ransom_offered → battle_pending |
| 结果页「继续」 | pressed | ransom | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 不求饶 | — |
| 天平「不求饶」 | true | result | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | 继续（看不见或灰） | vitality(flee) → phase(vitality_depleted) → defeated(vitality_depleted) → ransom_settled |
| 下一帧 start_battle | true | battle | defeated | 0/9999 | 10 | 无 | 无 / 1 | 2/2 | [12, 13, 14] | 770186 | 1 | @Button@27739, @Button@27741, @Button@27742, @Button@27743 | battle_finished → loot_ready → search_closed(encounter) |
| 再调 start_battle | false | battle | defeated | 0/9999 | 10 | 无 | 无 / 1 | 2/2 | [12, 13, 14] | 770186 | 1 | @Button@27739, @Button@27741, @Button@27742, @Button@27743 | — |

### repeat · 副本

同上，下一帧连调两次 start_battle。布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999；布置：逃跑规则改为成功率 0.00、失败扣体力 3、失败 buff weakened（原 {"chance":0.5,"fail_buff":"","fail_vitality":0}）；布置：背包放 [&"battle_axe", &"chain_mail"]（放下 2 件，编号 [3, 4]）；布置：体力摆到 3 / 9999

不求饶后屏上按得到的：继续（看不见或灰）

| 这一下 | 返回 | 屏 | 阶段 | 体力 | 钱 | 待战 | 会话 / 关闭 | 总账 | 战利品箱 | 随机 | 结算 | 按得到的 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | pressed | search | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 关屏 | option_chosen → search_opened → search_shown |
| 搜·关屏1 | true | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | event_pending |
| 搜·搜2 | pressed | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 迎战, 逃跑（0%）, 整理背包（B） | option_chosen → event_pending |
| 逃跑 | pressed | event | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 继续 | option_chosen → ransom_offered → battle_pending |
| 结果页「继续」 | pressed | ransom | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 不求饶 | — |
| 天平「不求饶」 | true | result | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | 继续（看不见或灰） | vitality(flee) → phase(vitality_depleted) → defeated(vitality_depleted) → ransom_settled |
| 下一帧 start_battle | refused:run_over | result | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | 继续（看不见或灰） | — |
| 再调 start_battle | refused:run_over | result | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | 继续（看不见或灰） | — |

### ambush · 原样

同上，下一帧调战前屏「偷袭」的流程入口 ambush_battle。布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999；布置：逃跑规则改为成功率 0.00、失败扣体力 3、失败 buff weakened（原 {"chance":0.5,"fail_buff":"","fail_vitality":0}）；布置：背包放 [&"battle_axe", &"chain_mail"]（放下 2 件，编号 [3, 4]）；布置：体力摆到 3 / 9999

不求饶后屏上按得到的：继续（看不见或灰）

| 这一下 | 返回 | 屏 | 阶段 | 体力 | 钱 | 待战 | 会话 / 关闭 | 总账 | 战利品箱 | 随机 | 结算 | 按得到的 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | pressed | search | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 关屏 | option_chosen → search_opened → search_shown |
| 搜·关屏1 | true | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | event_pending |
| 搜·搜2 | pressed | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 迎战, 逃跑（0%）, 整理背包（B） | option_chosen → event_pending |
| 逃跑 | pressed | event | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 继续 | option_chosen → ransom_offered → battle_pending |
| 结果页「继续」 | pressed | ransom | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 不求饶 | — |
| 天平「不求饶」 | true | result | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | 继续（看不见或灰） | vitality(flee) → phase(vitality_depleted) → defeated(vitality_depleted) → ransom_settled |
| 下一帧 ambush_battle | 不在图上 | result | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | 继续（看不见或灰） | — |

### ambush · 副本

同上，下一帧调战前屏「偷袭」的流程入口 ambush_battle。布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999；布置：逃跑规则改为成功率 0.00、失败扣体力 3、失败 buff weakened（原 {"chance":0.5,"fail_buff":"","fail_vitality":0}）；布置：背包放 [&"battle_axe", &"chain_mail"]（放下 2 件，编号 [3, 4]）；布置：体力摆到 3 / 9999

不求饶后屏上按得到的：继续（看不见或灰）

| 这一下 | 返回 | 屏 | 阶段 | 体力 | 钱 | 待战 | 会话 / 关闭 | 总账 | 战利品箱 | 随机 | 结算 | 按得到的 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | pressed | search | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 关屏 | option_chosen → search_opened → search_shown |
| 搜·关屏1 | true | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | event_pending |
| 搜·搜2 | pressed | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 迎战, 逃跑（0%）, 整理背包（B） | option_chosen → event_pending |
| 逃跑 | pressed | event | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 继续 | option_chosen → ransom_offered → battle_pending |
| 结果页「继续」 | pressed | ransom | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 不求饶 | — |
| 天平「不求饶」 | true | result | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | 继续（看不见或灰） | vitality(flee) → phase(vitality_depleted) → defeated(vitality_depleted) → ransom_settled |
| 下一帧 ambush_battle | refused:run_over | result | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | 继续（看不见或灰） | — |

### smite · 原样

同上，下一帧调事件入口 smite_pending_battle（秒杀）。布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999；布置：逃跑规则改为成功率 0.00、失败扣体力 3、失败 buff weakened（原 {"chance":0.5,"fail_buff":"","fail_vitality":0}）；布置：背包放 [&"battle_axe", &"chain_mail"]（放下 2 件，编号 [3, 4]）；布置：体力摆到 3 / 9999

不求饶后屏上按得到的：继续（看不见或灰）

| 这一下 | 返回 | 屏 | 阶段 | 体力 | 钱 | 待战 | 会话 / 关闭 | 总账 | 战利品箱 | 随机 | 结算 | 按得到的 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | pressed | search | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 关屏 | option_chosen → search_opened → search_shown |
| 搜·关屏1 | true | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | event_pending |
| 搜·搜2 | pressed | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 迎战, 逃跑（0%）, 整理背包（B） | option_chosen → event_pending |
| 逃跑 | pressed | event | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 继续 | option_chosen → ransom_offered → battle_pending |
| 结果页「继续」 | pressed | ransom | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 不求饶 | — |
| 天平「不求饶」 | true | result | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | 继续（看不见或灰） | vitality(flee) → phase(vitality_depleted) → defeated(vitality_depleted) → ransom_settled |
| 下一帧 smite_pending_battle | true | result | defeated | 0/9999 | 10 | 无 | 无 / 1 | 2/2 | [12, 13, 14] | 770186 | 1 | 继续（看不见或灰） | battle_finished → loot_ready → search_closed(encounter) |

### smite · 副本

同上，下一帧调事件入口 smite_pending_battle（秒杀）。布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999；布置：逃跑规则改为成功率 0.00、失败扣体力 3、失败 buff weakened（原 {"chance":0.5,"fail_buff":"","fail_vitality":0}）；布置：背包放 [&"battle_axe", &"chain_mail"]（放下 2 件，编号 [3, 4]）；布置：体力摆到 3 / 9999

不求饶后屏上按得到的：继续（看不见或灰）

| 这一下 | 返回 | 屏 | 阶段 | 体力 | 钱 | 待战 | 会话 / 关闭 | 总账 | 战利品箱 | 随机 | 结算 | 按得到的 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | pressed | search | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 关屏 | option_chosen → search_opened → search_shown |
| 搜·关屏1 | true | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | event_pending |
| 搜·搜2 | pressed | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 迎战, 逃跑（0%）, 整理背包（B） | option_chosen → event_pending |
| 逃跑 | pressed | event | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 继续 | option_chosen → ransom_offered → battle_pending |
| 结果页「继续」 | pressed | ransom | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 不求饶 | — |
| 天平「不求饶」 | true | result | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | 继续（看不见或灰） | vitality(flee) → phase(vitality_depleted) → defeated(vitality_depleted) → ransom_settled |
| 下一帧 smite_pending_battle | refused:run_over | result | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | 继续（看不见或灰） | — |

### result_buttons · 原样

同上，只看结算屏上按得到的按钮，再按一下旧「逃跑」按钮。布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999；布置：逃跑规则改为成功率 0.00、失败扣体力 3、失败 buff weakened（原 {"chance":0.5,"fail_buff":"","fail_vitality":0}）；布置：背包放 [&"battle_axe", &"chain_mail"]（放下 2 件，编号 [3, 4]）；布置：体力摆到 3 / 9999

不求饶后屏上按得到的：继续（看不见或灰）

| 这一下 | 返回 | 屏 | 阶段 | 体力 | 钱 | 待战 | 会话 / 关闭 | 总账 | 战利品箱 | 随机 | 结算 | 按得到的 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | pressed | search | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 关屏 | option_chosen → search_opened → search_shown |
| 搜·关屏1 | true | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | event_pending |
| 搜·搜2 | pressed | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 迎战, 逃跑（0%）, 整理背包（B） | option_chosen → event_pending |
| 逃跑 | pressed | event | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 继续 | option_chosen → ransom_offered → battle_pending |
| 结果页「继续」 | pressed | ransom | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 不求饶 | — |
| 天平「不求饶」 | true | result | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | 继续（看不见或灰） | vitality(flee) → phase(vitality_depleted) → defeated(vitality_depleted) → ransom_settled |
| 旧「逃跑」按钮再按 | no_button | result | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | 继续（看不见或灰） | — |

### result_buttons · 副本

同上，只看结算屏上按得到的按钮，再按一下旧「逃跑」按钮。布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999；布置：逃跑规则改为成功率 0.00、失败扣体力 3、失败 buff weakened（原 {"chance":0.5,"fail_buff":"","fail_vitality":0}）；布置：背包放 [&"battle_axe", &"chain_mail"]（放下 2 件，编号 [3, 4]）；布置：体力摆到 3 / 9999

不求饶后屏上按得到的：继续（看不见或灰）

| 这一下 | 返回 | 屏 | 阶段 | 体力 | 钱 | 待战 | 会话 / 关闭 | 总账 | 战利品箱 | 随机 | 结算 | 按得到的 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | pressed | search | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 关屏 | option_chosen → search_opened → search_shown |
| 搜·关屏1 | true | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | event_pending |
| 搜·搜2 | pressed | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 迎战, 逃跑（0%）, 整理背包（B） | option_chosen → event_pending |
| 逃跑 | pressed | event | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 继续 | option_chosen → ransom_offered → battle_pending |
| 结果页「继续」 | pressed | ransom | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 不求饶 | — |
| 天平「不求饶」 | true | result | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | 继续（看不见或灰） | vitality(flee) → phase(vitality_depleted) → defeated(vitality_depleted) → ransom_settled |
| 旧「逃跑」按钮再按 | no_button | result | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | 继续（看不见或灰） | — |

### setup_late · 原样

同上，结算后点「新的一局」停在开局屏（新局还没出发），这时调 start_battle。布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999；布置：逃跑规则改为成功率 0.00、失败扣体力 3、失败 buff weakened（原 {"chance":0.5,"fail_buff":"","fail_vitality":0}）；布置：背包放 [&"battle_axe", &"chain_mail"]（放下 2 件，编号 [3, 4]）；布置：体力摆到 3 / 9999

不求饶后屏上按得到的：继续（看不见或灰）

开局屏上流程手里的局仍是旧局：true

| 这一下 | 返回 | 屏 | 阶段 | 体力 | 钱 | 待战 | 会话 / 关闭 | 总账 | 战利品箱 | 随机 | 结算 | 按得到的 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | pressed | search | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 关屏 | option_chosen → search_opened → search_shown |
| 搜·关屏1 | true | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | event_pending |
| 搜·搜2 | pressed | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 迎战, 逃跑（0%）, 整理背包（B） | option_chosen → event_pending |
| 逃跑 | pressed | event | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 继续 | option_chosen → ransom_offered → battle_pending |
| 结果页「继续」 | pressed | ransom | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 不求饶 | — |
| 天平「不求饶」 | true | result | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | 继续（看不见或灰） | vitality(flee) → phase(vitality_depleted) → defeated(vitality_depleted) → ransom_settled |
| 「新的一局」→ 开局屏 | setup_only | setup | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | @Button@45454, 继续 | — |
| 开局屏上调 start_battle | true | battle | defeated | 0/9999 | 10 | 无 | 无 / 1 | 2/2 | [13, 14, 15] | 770186 | 1 | @Button@45608, @Button@45610, @Button@45611, @Button@45612 | battle_finished → loot_ready → search_closed(encounter) |

### setup_late · 副本

同上，结算后点「新的一局」停在开局屏（新局还没出发），这时调 start_battle。布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999；布置：逃跑规则改为成功率 0.00、失败扣体力 3、失败 buff weakened（原 {"chance":0.5,"fail_buff":"","fail_vitality":0}）；布置：背包放 [&"battle_axe", &"chain_mail"]（放下 2 件，编号 [3, 4]）；布置：体力摆到 3 / 9999

不求饶后屏上按得到的：继续（看不见或灰）

开局屏上流程手里的局仍是旧局：true

| 这一下 | 返回 | 屏 | 阶段 | 体力 | 钱 | 待战 | 会话 / 关闭 | 总账 | 战利品箱 | 随机 | 结算 | 按得到的 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | pressed | search | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 关屏 | option_chosen → search_opened → search_shown |
| 搜·关屏1 | true | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | event_pending |
| 搜·搜2 | pressed | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 迎战, 逃跑（0%）, 整理背包（B） | option_chosen → event_pending |
| 逃跑 | pressed | event | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 继续 | option_chosen → ransom_offered → battle_pending |
| 结果页「继续」 | pressed | ransom | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 不求饶 | — |
| 天平「不求饶」 | true | result | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | 继续（看不见或灰） | vitality(flee) → phase(vitality_depleted) → defeated(vitality_depleted) → ransom_settled |
| 「新的一局」→ 开局屏 | setup_only | setup | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | @Button@48140, 继续 | — |
| 开局屏上调 start_battle | refused:run_over | setup | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | @Button@48140, 继续 | — |

### new_run · 原样

同上，结算后开新局（同种子、开局屏出发），新局里调 start_battle。布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999；布置：逃跑规则改为成功率 0.00、失败扣体力 3、失败 buff weakened（原 {"chance":0.5,"fail_buff":"","fail_vitality":0}）；布置：背包放 [&"battle_axe", &"chain_mail"]（放下 2 件，编号 [3, 4]）；布置：体力摆到 3 / 9999

不求饶后屏上按得到的：继续（看不见或灰）

新局是不是旧局 false；旧局待战残留 true；新局待战 false；新局阶段 pick_spawn；闸门判断 no_battle

| 这一下 | 返回 | 屏 | 阶段 | 体力 | 钱 | 待战 | 会话 / 关闭 | 总账 | 战利品箱 | 随机 | 结算 | 按得到的 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | pressed | search | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 关屏 | option_chosen → search_opened → search_shown |
| 搜·关屏1 | true | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | event_pending |
| 搜·搜2 | pressed | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 迎战, 逃跑（0%）, 整理背包（B） | option_chosen → event_pending |
| 逃跑 | pressed | event | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 继续 | option_chosen → ransom_offered → battle_pending |
| 结果页「继续」 | pressed | ransom | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 不求饶 | — |
| 天平「不求饶」 | true | result | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | 继续（看不见或灰） | vitality(flee) → phase(vitality_depleted) → defeated(vitality_depleted) → ransom_settled |
| 开新局（同种子、开局屏出发） | went | map | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | End_left, End_right, @Button@50914, ◂, Card0, Card1, Card2 | — |
| 新局里调 start_battle | false | map | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | End_left, End_right, @Button@50914, ◂, Card0, Card1, Card2 | — |

### new_run · 副本

同上，结算后开新局（同种子、开局屏出发），新局里调 start_battle。布置：自由模式种子 9、起点 4、关猎手、体力抬满 9999；布置：逃跑规则改为成功率 0.00、失败扣体力 3、失败 buff weakened（原 {"chance":0.5,"fail_buff":"","fail_vitality":0}）；布置：背包放 [&"battle_axe", &"chain_mail"]（放下 2 件，编号 [3, 4]）；布置：体力摆到 3 / 9999

不求饶后屏上按得到的：继续（看不见或灰）

新局是不是旧局 false；旧局待战残留 true；新局待战 false；新局阶段 pick_spawn；闸门判断 no_battle

| 这一下 | 返回 | 屏 | 阶段 | 体力 | 钱 | 待战 | 会话 / 关闭 | 总账 | 战利品箱 | 随机 | 结算 | 按得到的 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | pressed | search | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 关屏 | option_chosen → search_opened → search_shown |
| 搜·关屏1 | true | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/1 | [] | 770186 | 0 | 再搜一次（倒计时 −1）, 离开, 整理背包（B） | event_pending |
| 搜·搜2 | pressed | event | on_map | 9999/9999 | 0 | 无 | 开 / 0 | 0/2 | [] | 770186 | 0 | 迎战, 逃跑（0%）, 整理背包（B） | option_chosen → event_pending |
| 逃跑 | pressed | event | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 继续 | option_chosen → ransom_offered → battle_pending |
| 结果页「继续」 | pressed | ransom | on_map | 3/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 0 | 不求饶 | — |
| 天平「不求饶」 | true | result | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | 继续（看不见或灰） | vitality(flee) → phase(vitality_depleted) → defeated(vitality_depleted) → ransom_settled |
| 开新局（同种子、开局屏出发） | went | map | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | End_left, End_right, @Button@53881, ◂, Card0, Card1, Card2 | — |
| 新局里调 start_battle | false | map | defeated | 0/9999 | 0 | 有 flame_wolf | 开 / 0 | 0/2 | [] | 770186 | 1 | End_left, End_right, @Button@53881, ◂, Card0, Card1, Card2 | — |

