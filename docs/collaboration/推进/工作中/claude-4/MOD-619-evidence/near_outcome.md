# MOD-619 亲近自然在秒杀、胜利、战败与战前返回后的去向（真实游戏屏）

自由模式种子 9、起点 1（出生在点 4），关猎手、体力抬满。首访非战斗点 +35 临时生命上限（牌上 hp）。

## win

有牌：首访 5、6 攒两份 → 点 6 搜到遇敌 → 迎战 → 战前屏开战（背包放战斧，打赢）

- 布置：自由模式种子 9、起点 4、万神院选 nature 成功、开局信仰 nature、关猎手、体力抬满 9999、「亲近自然」直接记进已拿
- 布置：背包放 ["battle_axe"]（放下 1 件）
- 走：5(rest) 0.0→35.0，6(search) 35.0→70.0
- 搜：{"met":true,"screen":"event","searches":2}
- 战前（prebattle）：NEAR_KEY 70.0，编译生命 230，常驻加成 亲近自然：生命 +70，战前屏生命签 230

| 一下 | 结果 | NEAR_KEY 前 → 后 | 编译生命 前 → 后 | 体力 | 阶段 | 信号 |
|---|---|---|---|---|---|---|
| fight | true | 70.0 → 0.0 | 230 → 160 | 9999 → 9999 | ON_MAP | battle_finished(赢 true, 空结果 false, 秒杀 false, 开场生命上限 300, 当时 NEAR 0.0) |

- 结束：点 6，ON_MAP，NEAR_KEY 0.0，下一次编译生命 160（常驻加成 ），随机流 {"counters":{},"seed":9}

## win_nocard

无牌对照：同一起点、同一条路、同一场

- 布置：自由模式种子 9、起点 4、万神院选 nature 成功、开局信仰 nature、关猎手、体力抬满 9999、不拿「亲近自然」
- 布置：背包放 ["battle_axe"]（放下 1 件）
- 走：5(rest) 0.0→0.0，6(search) 0.0→0.0
- 搜：{"met":true,"screen":"event","searches":2}
- 战前（prebattle）：NEAR_KEY 0.0，编译生命 160，常驻加成 ，战前屏生命签 160

| 一下 | 结果 | NEAR_KEY 前 → 后 | 编译生命 前 → 后 | 体力 | 阶段 | 信号 |
|---|---|---|---|---|---|---|
| fight | true | 0.0 → 0.0 | 160 → 160 | 9999 → 9999 | ON_MAP | battle_finished(赢 false, 空结果 false, 秒杀 false, 开场生命上限 160, 当时 NEAR 0.0) |

- 结束：点 6，ON_MAP，NEAR_KEY 0.0，下一次编译生命 160（常驻加成 ），随机流 {"counters":{},"seed":9}

## flee

有牌：5 → 4 → 5（休息点来回）→ 6 搜到遇敌 →「有人来了」上逃跑（逃掉，战前返回）→ 再走到点 28 开战

- 布置：自由模式种子 9、起点 4、万神院选 nature 成功、开局信仰 nature、关猎手、体力抬满 9999、「亲近自然」直接记进已拿
- 走：5(rest) 0.0→35.0
- 走：4(spawn) 35.0→35.0
- 走：5(rest) 35.0→70.0
- 走：6(search) 70.0→105.0
- 走：15(search) 105.0→140.0，23(event) 140.0→175.0，28(battle) 175.0→175.0
- 点 5 走过状态：[{"revisit_event":false,"visited":false},{"revisit_event":false,"visited":false}]
- 搜：{"met":true,"screen":"event","searches":2}
- 战前（prebattle）：NEAR_KEY 175.0，编译生命 335，常驻加成 亲近自然：生命 +175，战前屏生命签 335

| 一下 | 结果 | NEAR_KEY 前 → 后 | 编译生命 前 → 后 | 体力 | 阶段 | 信号 |
|---|---|---|---|---|---|---|
| flee | true | 105.0 → 105.0 | 265 → 265 | 9999 → 9999 | ON_MAP |  |
| fight | true | 175.0 → 0.0 | 335 → 160 | 9999 → 9998 | ON_MAP | battle_finished(赢 false, 空结果 false, 秒杀 false, 开场生命上限 510, 当时 NEAR 0.0) |

- 结束：点 28，ON_MAP，NEAR_KEY 0.0，下一次编译生命 160（常驻加成 ），随机流 {"counters":{},"seed":9}

## flee_fail

有牌：5 → 4 → 5 → 4 → 5 → 6 搜到遇敌 → 逃跑（这一局没逃掉，照样进战前屏）→ 开战

- 布置：自由模式种子 9、起点 4、万神院选 nature 成功、开局信仰 nature、关猎手、体力抬满 9999、「亲近自然」直接记进已拿
- 走：5(rest) 0.0→35.0
- 走：4(spawn) 35.0→35.0
- 走：5(rest) 35.0→70.0
- 走：4(spawn) 70.0→70.0
- 走：5(rest) 70.0→105.0
- 走：6(search) 105.0→140.0
- 点 5 走过状态：[{"revisit_event":false,"visited":false},{"revisit_event":false,"visited":false},{"revisit_event":false,"visited":false}]
- 搜：{"met":true,"screen":"event","searches":2}
- 战前（prebattle）：NEAR_KEY 140.0，编译生命 300，常驻加成 亲近自然：生命 +140，战前屏生命签 300

| 一下 | 结果 | NEAR_KEY 前 → 后 | 编译生命 前 → 后 | 体力 | 阶段 | 信号 |
|---|---|---|---|---|---|---|
| flee | true | 140.0 → 140.0 | 300 → 300 | 9999 → 9999 | ON_MAP | battle_pending(flame_wolf) |
| fight | true | 140.0 → 0.0 | 300 → 160 | 9999 → 9999 | ON_MAP | battle_finished(赢 false, 空结果 false, 秒杀 false, 开场生命上限 440, 当时 NEAR 0.0) |

- 结束：点 6，ON_MAP，NEAR_KEY 0.0，下一次编译生命 160（常驻加成 ），随机流 {"counters":{},"seed":9}

## talk

有牌 + 动物交谈：点 6 遇敌 → 迎战 → 战前屏「交谈」（跳过这一场）→ 去 15 再回 6（重访）→ 走到点 28 开战

- 布置：自由模式种子 9、起点 4、万神院选 nature 成功、开局信仰 nature、关猎手、体力抬满 9999、「亲近自然」直接记进已拿
- 布置：背包放 ["battle_axe"]（放下 1 件）
- 走：5(rest) 0.0→35.0，6(search) 35.0→70.0
- 走：15(search) 70.0→105.0
- 走：6(search) 105.0→105.0
- 走：15(search) 105.0→105.0，23(event) 105.0→140.0，28(battle) 140.0→140.0
- 点 6（交谈后） 走过状态：true
- 搜：{"met":true,"screen":"event","searches":2}
- 战前（prebattle）：NEAR_KEY 70.0，编译生命 230，常驻加成 亲近自然：生命 +70，战前屏生命签 230

| 一下 | 结果 | NEAR_KEY 前 → 后 | 编译生命 前 → 后 | 体力 | 阶段 | 信号 |
|---|---|---|---|---|---|---|
| press:talk 按钮 ["talk"] | true | 70.0 → 70.0 | 230 → 230 | 9999 → 9999 | ON_MAP | battle_skipped(当时 NEAR 70.0) |
| fight | true | 140.0 → 0.0 | 300 → 160 | 9999 → 9998 | ON_MAP | battle_finished(赢 false, 空结果 false, 秒杀 false, 开场生命上限 440, 当时 NEAR 0.0) |

- 结束：点 28，ON_MAP，NEAR_KEY 0.0，下一次编译生命 160（常驻加成 ），随机流 {"counters":{},"seed":9}

## loss

有牌：首访 5、6、15、23 攒四份 → 点 28 战前屏开战（打输，天平上不求饶）

- 布置：自由模式种子 9、起点 4、万神院选 nature 成功、开局信仰 nature、关猎手、体力抬满 9999、「亲近自然」直接记进已拿
- 走：5(rest) 0.0→35.0，6(search) 35.0→70.0，15(search) 70.0→105.0，23(event) 105.0→140.0，28(battle) 140.0→140.0
- 战前（prebattle）：NEAR_KEY 140.0，编译生命 300，常驻加成 亲近自然：生命 +140，战前屏生命签 300

| 一下 | 结果 | NEAR_KEY 前 → 后 | 编译生命 前 → 后 | 体力 | 阶段 | 信号 |
|---|---|---|---|---|---|---|
| fight | true | 140.0 → 0.0 | 300 → 160 | 9999 → 9998 | ON_MAP | battle_finished(赢 false, 空结果 false, 秒杀 false, 开场生命上限 440, 当时 NEAR 0.0) |

- 结束：点 28，ON_MAP，NEAR_KEY 0.0，下一次编译生命 160（常驻加成 ），随机流 {"counters":{},"seed":9}

## loss_nocard

无牌对照：同一条路、同一场

- 布置：自由模式种子 9、起点 4、万神院选 nature 成功、开局信仰 nature、关猎手、体力抬满 9999、不拿「亲近自然」
- 走：5(rest) 0.0→0.0，6(search) 0.0→0.0，15(search) 0.0→0.0，23(event) 0.0→0.0，28(battle) 0.0→0.0
- 战前（prebattle）：NEAR_KEY 0.0，编译生命 160，常驻加成 ，战前屏生命签 160

| 一下 | 结果 | NEAR_KEY 前 → 后 | 编译生命 前 → 后 | 体力 | 阶段 | 信号 |
|---|---|---|---|---|---|---|
| fight | true | 0.0 → 0.0 | 160 → 160 | 9999 → 9998 | ON_MAP | battle_finished(赢 false, 空结果 false, 秒杀 false, 开场生命上限 160, 当时 NEAR 0.0) |

- 结束：点 28，ON_MAP，NEAR_KEY 0.0，下一次编译生命 160（常驻加成 ），随机流 {"counters":{},"seed":9}

## terminal

有牌：同 loss，体力摆到 1（打输扣光，整局结束、无下一场）

- 布置：自由模式种子 9、起点 4、万神院选 nature 成功、开局信仰 nature、关猎手、体力抬满 9999、「亲近自然」直接记进已拿
- 布置：体力摆到 1
- 走：5(rest) 0.0→35.0，6(search) 35.0→70.0，15(search) 70.0→105.0，23(event) 105.0→140.0，28(battle) 140.0→140.0
- 战前（prebattle）：NEAR_KEY 140.0，编译生命 300，常驻加成 亲近自然：生命 +140，战前屏生命签 300

| 一下 | 结果 | NEAR_KEY 前 → 后 | 编译生命 前 → 后 | 体力 | 阶段 | 信号 |
|---|---|---|---|---|---|---|
| fight | true | 140.0 → 0.0 | 300 → 160 | 1 → 0 | DEFEATED | battle_finished(赢 false, 空结果 false, 秒杀 false, 开场生命上限 440, 当时 NEAR 0.0) |

- 结束：点 28，DEFEATED，NEAR_KEY 0.0，下一次编译生命 160（常驻加成 ），随机流 {"counters":{},"seed":9}

## smite_direct

有牌：点 28 战前屏看信仰按钮（没有秒杀），流程入口 smite(uses) 也不行；对照直接调 smite_pending_battle（空结果）→ 再走到点 26 开战

- 布置：自由模式种子 9、起点 4、万神院选 nature 成功、开局信仰 nature、关猎手、体力抬满 9999、「亲近自然」直接记进已拿
- 走：5(rest) 0.0→35.0，6(search) 35.0→70.0，15(search) 70.0→105.0，23(event) 105.0→140.0，28(battle) 140.0→140.0
- 走：29(rest) 140.0→175.0，25(search) 175.0→210.0，26(battle) 210.0→210.0
- 战前（prebattle）：NEAR_KEY 140.0，编译生命 300，常驻加成 亲近自然：生命 +140，战前屏生命签 300
- 战前（prebattle）：NEAR_KEY 210.0，编译生命 370，常驻加成 亲近自然：生命 +210，战前屏生命签 370

| 一下 | 结果 | NEAR_KEY 前 → 后 | 编译生命 前 → 后 | 体力 | 阶段 | 信号 |
|---|---|---|---|---|---|---|
| press:uses 按钮 [] | false | 140.0 → 140.0 | 300 → 300 | 9999 → 9999 | ON_MAP |  |
| direct_smite | true | 140.0 → 140.0 | 300 → 300 | 9999 → 9999 | ON_MAP | battle_finished(赢 true, 空结果 true, 秒杀 true, 开场生命上限 -1, 当时 NEAR 140.0) |
| fight | true | 210.0 → 0.0 | 370 → 160 | 9999 → 9998 | ON_MAP | battle_finished(赢 false, 空结果 false, 秒杀 false, 开场生命上限 580, 当时 NEAR 0.0) |

- 结束：点 26，ON_MAP，NEAR_KEY 0.0，下一次编译生命 160（常驻加成 ），随机流 {"counters":{},"seed":9}

## brute

蛮神 +「神罚」：同一条路（首访不攒）→ 点 28 战前屏按真实「神罚」秒杀；构造：god_state 先写一份 NEAR_KEY

- 布置：自由模式种子 9、起点 4、万神院选 brute 成功、开局信仰 brute、关猎手、体力抬满 9999、「神罚」直接记进已拿
- 构造：god_state 写 NEAR_KEY = 50
- 走：5(rest) 0.0→0.0，6(search) 0.0→0.0，15(search) 0.0→0.0，23(event) 0.0→0.0，28(battle) 0.0→0.0
- 战前（prebattle）：NEAR_KEY 50.0，编译生命 160，常驻加成 ，战前屏生命签 160

| 一下 | 结果 | NEAR_KEY 前 → 后 | 编译生命 前 → 后 | 体力 | 阶段 | 信号 |
|---|---|---|---|---|---|---|
| press:uses 按钮 ["uses"] | true | 50.0 → 50.0 | 160 → 160 | 9999 → 9999 | ON_MAP | battle_finished(赢 true, 空结果 true, 秒杀 true, 开场生命上限 -1, 当时 NEAR 50.0) |

- 结束：点 28，ON_MAP，NEAR_KEY 50.0，下一次编译生命 160（常驻加成 ），随机流 {"counters":{},"seed":9}

## trace_off

开关关（只记结果，不读编译与战前屏）：同 loss，比结果与随机状态

- 布置：自由模式种子 9、起点 4、万神院选 nature 成功、开局信仰 nature、关猎手、体力抬满 9999、「亲近自然」直接记进已拿
- 走：5(rest) 0.0→35.0，6(search) 35.0→70.0，15(search) 70.0→105.0，23(event) 105.0→140.0，28(battle) 140.0→140.0
- 战前（prebattle）：NEAR_KEY 140.0，编译生命 —，常驻加成 —，战前屏生命签 —

| 一下 | 结果 | NEAR_KEY 前 → 后 | 编译生命 前 → 后 | 体力 | 阶段 | 信号 |
|---|---|---|---|---|---|---|
| fight | true | 140.0 → 0.0 | — → — | 9999 → 9998 | ON_MAP | battle_finished(赢 false, 空结果 false, 秒杀 false, 开场生命上限 440, 当时 NEAR 0.0) |

- 结束：点 28，ON_MAP，NEAR_KEY 0.0，下一次编译生命 —（常驻加成 —），随机流 {"counters":{},"seed":9}

## 两轮隔离重放

| 场景 | 比了几行 | 一致 | 首个差异 |
|---|---|---|---|
| win | 3 | 是 |  |
| win_nocard | 3 | 是 |  |
| flee | 8 | 是 |  |
| flee_fail | 9 | 是 |  |
| talk | 7 | 是 |  |
| loss | 3 | 是 |  |
| loss_nocard | 3 | 是 |  |
| terminal | 3 | 是 |  |
| smite_direct | 6 | 是 |  |
| brute | 3 | 是 |  |
| trace_off | 3 | 是 |  |

开关关对照：loss 结束 {"at":28,"near":0.0,"phase":"ON_MAP","rng":"{\"counters\":{},\"seed\":9}","vit":9998}；trace_off 结束 {"at":28,"near":0.0,"phase":"ON_MAP","rng":"{\"counters\":{},\"seed\":9}","vit":9998}；结果一致 true
