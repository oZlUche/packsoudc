# MOD-614 搜索遭遇的交谈收尾

真实游戏屏（导演 + 叠层），事件选项走 flow.choose_event（事件屏按钮同一入口），战前屏「交谈」按真实按钮的 pressed，「开战」走战前屏 start_battle。每步之间等两个真实帧。

| 场景 | 遇敌（第几次搜） | 交谈按钮 | 挂起 / 结束 / 跳过 | 会话结束原因 | 总账（closed / total） | 点用过 | gift_n | 搜索原收获在哪 | 赠物在哪 | 提交 |
|---|---|---|---|---|---|---|---|---|---|---|
| talk | flame_wolf（2） | 是 | 1 / 0 / 1 | slipped | 2 / 2 | 是 | 1 | 3 地上、4 地上 | 5 地上 | 交谈=pressed gift_n+1 |
| fight | flame_wolf（2） | 是 | 1 / 1 / 0 | encounter | 2 / 2 | 是 | 0 | 3 地上、4 地上 | — | — |
| flee | flame_wolf（2） | 否 | 0 / 0 / 0 | slipped | 2 / 2 | 是 | 0 | 3 地上、4 地上 | — | — |
| double | flame_wolf（2） | 是 | 1 / 0 / 1 | slipped | 2 / 2 | 是 | 1 | 3 地上、4 地上 | 5 地上 | 交谈=pressed gift_n+1；旧按钮再按（按钮已释放）=no_button gift_n+0；流程入口 smite(talk)=false gift_n+0 |
| fast | flame_wolf（2） | 是 | 1 / 0 / 1 | slipped | 2 / 2 | 是 | 1 | 3 消失、4 消失 | 5 地上 | 交谈=pressed gift_n+1 |
| fast_leave | 未遇敌 | 否 | 0 / 0 / 0 | left | 1 / 1 | 是 | 0 | 3 消失、4 消失 | — | — |
| revisit | flame_wolf（2） | 是 | 1 / 0 / 1 | slipped | 2 / 3 | 是 | 1 | 3 点 6 地上、4 点 6 地上、6 收获箱、7 收获箱 | 5 点 6 地上 | 交谈=pressed gift_n+1；旧按钮再按（按钮已释放）=no_button gift_n+0；流程入口 smite(talk)=false gift_n+0 |
| reload | flame_wolf（2） | 是 | 1 / 0 / 1 | — | 0 / 0 | 是 | 1 | 3 地上、4 地上 | 5 地上 | 交谈=pressed gift_n+1 |
| human | smuggler（1） | 否 | 1 / 1 / 0 | encounter | 1 / 1 | 是 | 0 | — | — | — |
| built | frost_toad（1） | 是 | 1 / 0 / 1 | slipped | 1 / 1 | 是 | 1 | — | 3 地上 | 交谈=pressed gift_n+1 |

## talk：自然遇野兽：迎战 → 战前屏按「交谈」

- 布置：自由模式种子 9、起点 4、万神院选自然之神 成功、开局信仰 nature、关猎手、体力抬满 9999、「动物交谈」直接记进已拿
- 走到点 6：是（路 [5, 6]）
- 战前屏「交谈」按钮：是 交谈

| 步 | 做法 | 返回 | 屏 前 → 后 | 会话（同一个 / 开着 / 搜过） | 搜索次数 变化 / 总账 变化 | 待取（收获箱） | 新落地 | 新进包 | gift_n 变化 | 点用过 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | choose_search | true | event → search | 否 / 是 / 1 | +1 / +0 | [3, 4] | [] | [] | +0 | false→false | search_opened、search_shown |
| 搜·关屏1 | close_search | true | search → event | 是 / 是 / 1 | +0 / +0 | [] | [3, 4] | [] | +0 | false→false |  |
| 搜·搜2 | choose_search | true | event → event | 是 / 否 / 2 | +1 / +0 | [] | [] | [] | +0 | false→false |  |
| 迎战 | choose_fight | true | event → prebattle | 是 / 否 / 2 | +0 / +0 | [] | [] | [] | +0 | false→false | battle_pending(flame_wolf) |
| 交谈 | press_talk | pressed | prebattle → map | 否 / 否 / 0 | -2 / +2 | [] | [5] | [] | +1 | false→true | search_closed(slipped)、battle_skipped、gifted(5 antler) |
| 看完叠层 | settle_overlays | [] | map → map | 否 / 否 / 0 | +0 / +0 | [] | [] | [] | +0 | true→true |  |

## fight：同一起点：迎战 → 战前屏按「开战」，打完回「再搜 / 走」就走

- 布置：自由模式种子 9、起点 4、万神院选自然之神 成功、开局信仰 nature、关猎手、体力抬满 9999、「动物交谈」直接记进已拿
- 走到点 6：是（路 [5, 6]）
- 战前屏「交谈」按钮：是 交谈

| 步 | 做法 | 返回 | 屏 前 → 后 | 会话（同一个 / 开着 / 搜过） | 搜索次数 变化 / 总账 变化 | 待取（收获箱） | 新落地 | 新进包 | gift_n 变化 | 点用过 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | choose_search | true | event → search | 否 / 是 / 1 | +1 / +0 | [3, 4] | [] | [] | +0 | false→false | search_opened、search_shown |
| 搜·关屏1 | close_search | true | search → event | 是 / 是 / 1 | +0 / +0 | [] | [3, 4] | [] | +0 | false→false |  |
| 搜·搜2 | choose_search | true | event → event | 是 / 否 / 2 | +1 / +0 | [] | [] | [] | +0 | false→false |  |
| 迎战 | choose_fight | true | event → prebattle | 是 / 否 / 2 | +0 / +0 | [] | [] | [] | +0 | false→false | battle_pending(flame_wolf) |
| 开战 | press_fight | true | prebattle → battle | 否 / 否 / 0 | -2 / +2 | [] | [] | [] | +0 | false→true | battle_finished(输)、search_closed(encounter) |
| 看完叠层 | settle_overlays | ["battle"] | battle → event | 否 / 否 / 0 | +0 / +0 | [] | [] | [] | +0 | true→true |  |
| 离开 | choose_leave | true | event → map | 否 / 否 / 0 | +0 / +0 | [] | [] | [] | +0 | true→true |  |
| 看完叠层 | settle_overlays | [] | map → map | 否 / 否 / 0 | +0 / +0 | [] | [] | [] | +0 | true→true |  |

## flee：同一起点：「有人来了」上选「逃跑」

- 布置：自由模式种子 9、起点 4、万神院选自然之神 成功、开局信仰 nature、关猎手、体力抬满 9999、「动物交谈」直接记进已拿
- 走到点 6：是（路 [5, 6]）

| 步 | 做法 | 返回 | 屏 前 → 后 | 会话（同一个 / 开着 / 搜过） | 搜索次数 变化 / 总账 变化 | 待取（收获箱） | 新落地 | 新进包 | gift_n 变化 | 点用过 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | choose_search | true | event → search | 否 / 是 / 1 | +1 / +0 | [3, 4] | [] | [] | +0 | false→false | search_opened、search_shown |
| 搜·关屏1 | close_search | true | search → event | 是 / 是 / 1 | +0 / +0 | [] | [3, 4] | [] | +0 | false→false |  |
| 搜·搜2 | choose_search | true | event → event | 是 / 否 / 2 | +1 / +0 | [] | [] | [] | +0 | false→false |  |
| 逃跑 | choose_flee | true | event → event | 否 / 否 / 0 | -2 / +2 | [] | [] | [] | +0 | false→true | search_closed(slipped) |
| 看完叠层 | settle_overlays | [] | event → event | 否 / 否 / 0 | +0 / +0 | [] | [] | [] | +0 | true→true |  |

## double：同一起点：交谈后再按一次旧按钮、再走一次流程入口 smite(talk)

- 布置：自由模式种子 9、起点 4、万神院选自然之神 成功、开局信仰 nature、关猎手、体力抬满 9999、「动物交谈」直接记进已拿
- 走到点 6：是（路 [5, 6]）
- 战前屏「交谈」按钮：是 交谈

| 步 | 做法 | 返回 | 屏 前 → 后 | 会话（同一个 / 开着 / 搜过） | 搜索次数 变化 / 总账 变化 | 待取（收获箱） | 新落地 | 新进包 | gift_n 变化 | 点用过 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | choose_search | true | event → search | 否 / 是 / 1 | +1 / +0 | [3, 4] | [] | [] | +0 | false→false | search_opened、search_shown |
| 搜·关屏1 | close_search | true | search → event | 是 / 是 / 1 | +0 / +0 | [] | [3, 4] | [] | +0 | false→false |  |
| 搜·搜2 | choose_search | true | event → event | 是 / 否 / 2 | +1 / +0 | [] | [] | [] | +0 | false→false |  |
| 迎战 | choose_fight | true | event → prebattle | 是 / 否 / 2 | +0 / +0 | [] | [] | [] | +0 | false→false | battle_pending(flame_wolf) |
| 交谈 | press_talk | pressed | prebattle → map | 否 / 否 / 0 | -2 / +2 | [] | [5] | [] | +1 | false→true | search_closed(slipped)、battle_skipped、gifted(5 antler) |
| 旧按钮再按（按钮已释放） | press_talk | no_button | map → map | 否 / 否 / 0 | +0 / +0 | [] | [] | [] | +0 | true→true |  |
| 流程入口 smite(talk) | flow_smite | false | map → map | 否 / 否 / 0 | +0 / +0 | [] | [] | [] | +0 | true→true |  |
| 看完叠层 | settle_overlays | [] | map → map | 否 / 否 / 0 | +0 / +0 | [] | [] | [] | +0 | true→true |  |

## fast：同一起点：每次搜索屏一亮就关（揭示没走完），再交谈

- 布置：自由模式种子 9、起点 4、万神院选自然之神 成功、开局信仰 nature、关猎手、体力抬满 9999、「动物交谈」直接记进已拿
- 走到点 6：是（路 [5, 6]）
- 战前屏「交谈」按钮：是 交谈

| 步 | 做法 | 返回 | 屏 前 → 后 | 会话（同一个 / 开着 / 搜过） | 搜索次数 变化 / 总账 变化 | 待取（收获箱） | 新落地 | 新进包 | gift_n 变化 | 点用过 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | choose_search | true | event → search | 否 / 是 / 1 | +1 / +0 | [3, 4] | [] | [] | +0 | false→false | search_opened、search_shown |
| 搜·关屏1 | close_search | true | search → event | 是 / 是 / 1 | +0 / +0 | [3, 4] | [] | [] | +0 | false→false |  |
| 搜·搜2 | choose_search | true | event → event | 是 / 否 / 2 | +1 / +0 | [3, 4] | [] | [] | +0 | false→false |  |
| 迎战 | choose_fight | true | event → prebattle | 是 / 否 / 2 | +0 / +0 | [3, 4] | [] | [] | +0 | false→false | battle_pending(flame_wolf) |
| 交谈 | press_talk | pressed | prebattle → map | 否 / 否 / 0 | -2 / +2 | [] | [5] | [] | +1 | false→true | search_closed(slipped)、battle_skipped、gifted(5 antler) |
| 看完叠层 | settle_overlays | [] | map → map | 否 / 否 / 0 | +0 / +0 | [] | [] | [] | +0 | true→true |  |

## fast_leave：对照（不遇敌）：同一点搜一次、一亮就关，在「再搜 / 走」上直接走

- 布置：自由模式种子 9、起点 4、万神院选自然之神 成功、开局信仰 nature、关猎手、体力抬满 9999、「动物交谈」直接记进已拿
- 走到点 6：是（路 [5, 6]）

| 步 | 做法 | 返回 | 屏 前 → 后 | 会话（同一个 / 开着 / 搜过） | 搜索次数 变化 / 总账 变化 | 待取（收获箱） | 新落地 | 新进包 | gift_n 变化 | 点用过 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | choose_search | true | event → search | 否 / 是 / 1 | +1 / +0 | [3, 4] | [] | [] | +0 | false→false | search_opened、search_shown |
| 搜·关屏1 | close_search | true | search → event | 是 / 是 / 1 | +0 / +0 | [3, 4] | [] | [] | +0 | false→false |  |
| 离开 | choose_leave | true | event → map | 否 / 否 / 0 | -1 / +1 | [] | [] | [] | +0 | false→true | search_closed(left) |
| 看完叠层 | settle_overlays | [] | map → map | 否 / 否 / 0 | +0 / +0 | [] | [] | [] | +0 | true→true |  |

## revisit：同一起点交谈后：离开再回到这个点；走到下一个搜索点开搜，旧按钮、流程入口、旧会话再提交

- 布置：自由模式种子 9、起点 4、万神院选自然之神 成功、开局信仰 nature、关猎手、体力抬满 9999、「动物交谈」直接记进已拿
- 走到点 6：是（路 [5, 6]）
- 战前屏「交谈」按钮：是 交谈
- 离开到 5 再回点 6：屏 map，事件 无
- 下一个搜索点 7：开出新会话 是

| 步 | 做法 | 返回 | 屏 前 → 后 | 会话（同一个 / 开着 / 搜过） | 搜索次数 变化 / 总账 变化 | 待取（收获箱） | 新落地 | 新进包 | gift_n 变化 | 点用过 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | choose_search | true | event → search | 否 / 是 / 1 | +1 / +0 | [3, 4] | [] | [] | +0 | false→false | search_opened、search_shown |
| 搜·关屏1 | close_search | true | search → event | 是 / 是 / 1 | +0 / +0 | [] | [3, 4] | [] | +0 | false→false |  |
| 搜·搜2 | choose_search | true | event → event | 是 / 否 / 2 | +1 / +0 | [] | [] | [] | +0 | false→false |  |
| 迎战 | choose_fight | true | event → prebattle | 是 / 否 / 2 | +0 / +0 | [] | [] | [] | +0 | false→false | battle_pending(flame_wolf) |
| 交谈 | press_talk | pressed | prebattle → map | 否 / 否 / 0 | -2 / +2 | [] | [5] | [] | +1 | false→true | search_closed(slipped)、battle_skipped、gifted(5 antler) |
| 看完叠层 | settle_overlays | [] | map → map | 否 / 否 / 0 | +0 / +0 | [] | [] | [] | +0 | true→true |  |
| 离开到 5 | step | true | map → event | 否 / 否 / 0 | +0 / +0 | [] | [] | [] | +0 | true→true |  |
| 回到 6 | step | true | map → map | 否 / 否 / 0 | +0 / +0 | [] | [3, 4, 5] | [] | +0 | true→true |  |
| 下一个搜索点 7 开搜 | choose_search | true | event → search | 否 / 是 / 1 | +1 / +0 | [6, 7] | [] | [] | +0 | true→true | search_opened、search_shown |
| 旧按钮再按（按钮已释放） | press_talk | no_button | search → search | 是 / 是 / 1 | +0 / +0 | [6, 7] | [] | [] | +0 | true→true |  |
| 流程入口 smite(talk) | flow_smite | false | search → search | 是 / 是 / 1 | +0 / +0 | [6, 7] | [] | [] | +0 | true→true |  |
| 旧会话再搜 | old_session_search | inactive_empty | search → search | 是 / 是 / 1 | +0 / +0 | [6, 7] | [] | [] | +0 | true→true |  |

## reload：同一起点：停在战前屏时存档退出、读盘继续，再交谈

- 布置：自由模式种子 9、起点 4、万神院选自然之神 成功、开局信仰 nature、关猎手、体力抬满 9999、「动物交谈」直接记进已拿
- 存档退出 true、重造游戏屏读盘继续 true，停在 prebattle
- 走到点 6：是（路 [5, 6]）
- 战前屏「交谈」按钮：是 交谈
- 读盘继续后：屏 prebattle，交谈按钮 是，搜索会话 否

| 步 | 做法 | 返回 | 屏 前 → 后 | 会话（同一个 / 开着 / 搜过） | 搜索次数 变化 / 总账 变化 | 待取（收获箱） | 新落地 | 新进包 | gift_n 变化 | 点用过 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | choose_search | true | event → search | 否 / 是 / 1 | +1 / +0 | [3, 4] | [] | [] | +0 | false→false | search_opened、search_shown |
| 搜·关屏1 | close_search | true | search → event | 是 / 是 / 1 | +0 / +0 | [] | [3, 4] | [] | +0 | false→false |  |
| 搜·搜2 | choose_search | true | event → event | 是 / 否 / 2 | +1 / +0 | [] | [] | [] | +0 | false→false |  |
| 迎战 | choose_fight | true | event → prebattle | 是 / 否 / 2 | +0 / +0 | [] | [] | [] | +0 | false→false | battle_pending(flame_wolf) |
| 交谈 | press_talk | pressed | prebattle → map | 否 / 否 / 0 | +0 / +0 | [] | [5] | [] | +1 | false→true | battle_skipped、gifted(5 antler) |
| 看完叠层 | settle_overlays | [] | map → map | 否 / 否 / 0 | +0 / +0 | [] | [] | [] | +0 | true→true |  |

## human：对照：点 14 自然遇人（smuggler），战前屏有没有「交谈」；开战

- 布置：自由模式种子 9、起点 4、万神院选自然之神 成功、开局信仰 nature、关猎手、体力抬满 9999、「动物交谈」直接记进已拿
- 走到点 14：是（路 [5, 14]）
- 战前屏「交谈」按钮：否 

| 步 | 做法 | 返回 | 屏 前 → 后 | 会话（同一个 / 开着 / 搜过） | 搜索次数 变化 / 总账 变化 | 待取（收获箱） | 新落地 | 新进包 | gift_n 变化 | 点用过 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | choose_search | true | event → event | 否 / 否 / 1 | +1 / +0 | [] | [] | [] | +0 | false→false | search_opened |
| 迎战 | choose_fight | true | event → prebattle | 是 / 否 / 1 | +0 / +0 | [] | [] | [] | +0 | false→false | battle_pending(smuggler) |
| 开战 | press_fight | true | prebattle → battle | 否 / 否 / 0 | -1 / +1 | [] | [] | [] | +0 | false→true | battle_finished(输)、search_closed(encounter) |
| 看完叠层 | settle_overlays | ["battle"] | battle → event | 否 / 否 / 0 | +0 / +0 | [] | [] | [] | +0 | true→true |  |
| 离开 | choose_leave | true | event → map | 否 / 否 / 0 | +0 / +0 | [] | [] | [] | +0 | true→true |  |
| 看完叠层 | settle_overlays | [] | map → map | 否 / 否 / 0 | +0 / +0 | [] | [] | [] | +0 | true→true |  |

## built：构造野兽：点 14 内容写死野兽遭遇，迎战 → 交谈

- 布置：自由模式种子 9、起点 4、万神院选自然之神 成功、开局信仰 nature、关猎手、体力抬满 9999、「动物交谈」直接记进已拿
- 构造：点 14 的内容写死遭遇 frost_toad（第 2 次换随机数造出的野兽）；遇敌时机照这个点的遭遇曲线
- 走到点 14：是（路 [5, 14]）
- 战前屏「交谈」按钮：是 交谈

| 步 | 做法 | 返回 | 屏 前 → 后 | 会话（同一个 / 开着 / 搜过） | 搜索次数 变化 / 总账 变化 | 待取（收获箱） | 新落地 | 新进包 | gift_n 变化 | 点用过 | 信号 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 搜·搜1 | choose_search | true | event → event | 否 / 否 / 1 | +1 / +0 | [] | [] | [] | +0 | false→false | search_opened |
| 迎战 | choose_fight | true | event → prebattle | 是 / 否 / 1 | +0 / +0 | [] | [] | [] | +0 | false→false | battle_pending(frost_toad) |
| 交谈 | press_talk | pressed | prebattle → map | 否 / 否 / 0 | -1 / +1 | [] | [3] | [] | +1 | false→true | search_closed(slipped)、battle_skipped、gifted(3 antler) |
| 看完叠层 | settle_overlays | [] | map → map | 否 / 否 / 0 | +0 / +0 | [] | [] | [] | +0 | true→true |  |

