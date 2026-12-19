# MOD-605 野兽战前交谈：资格、跳过战斗与实收赠物

真实游戏屏（game.tscn）：自由模式种子 7、起点 1，万神院选自然之神。按钮 = 战前屏 perk_option=talk 的那个 Button；交谈 = 按钮 pressed；开战 = 战前屏 start_battle。

## 1. 自然遭遇 · 交谈、重复提交、下一场

- 布置：自由模式种子 7、起点 1、万神院选自然之神 成功、开局信仰 nature、关猎手、体力抬满 9999、「动物交谈」直接记进已拿
- target：{ "id": 7, "type": "battle", "enemy": "flame_wolf", "species": "beast" }
- walk：{ "ok": true, "at": 7, "screen": "prebattle", "pending": true, "heard": [{ "sig": "battle_pending", "node": 7, "type": "battle", "enemy": "flame_wolf" }] }
- window：{ "screen": "prebattle", "button": true, "visible": true, "disabled": false, "label": "交谈", "tip": "对手每失去 1 点生命，对手获得 1 层【枯萎】；你每恢复 1 点生命，获得 1 层【新生】（持续伤害、持续恢复也算）", "fight": true }
- back：{ "screen": "map", "button": false, "visible": false, "disabled": false, "label": "", "tip": "", "fight": false }
- next：{ "back": "map", "via": 1, "near": [{ "id": 9, "type": "elite", "enemy": "berserker", "species": "human" }], "target": { "id": 9, "type": "elite", "enemy": "berserker", "species": "human" }, "screen": "prebattle", "pending": true, "button": false }

- **自然遭遇 · 交谈**（press_talk）：prebattle 点 7 · battle · 敌人 flame_wolf；资格 给（宿主给 是）；窗口按钮 有 是 / 看得见 是 / 灰 否；提交前判断 skip
  - 预测：池 108 件（各档 [44, 28, 24, 7, 5]），第 0 次给，抽到 mountain_yam
  - 结果：返回 pressed → map；信号 battle_skipped, gifted；点用过 否→是；待战清掉 是；赠物次数 +1；talk_last mountain_yam；地上新增 [3]；随机流 不动；物品编号 3→4
  - 赠物：编号 3 mountain_yam，地上第 0 个、摆放点 (0.02, 0.905)（通知说地上 是）
  - 核对（skip）：一致

- **重复 · 旧按钮再按**（press_talk）：map 点 7 ·  · 敌人 ；资格 没有等着开打的一场（宿主给 否）；窗口按钮 有 否 / 看得见 否 / 灰 否；提交前判断 refuse（没有等着开打的一场）
  - 结果：返回 pressed → map；信号 无；点用过 是→是；待战清掉 否；赠物次数 +0；talk_last —；地上新增 []；随机流 不动；物品编号 4→4
  - 核对（refuse）：一致

- **重复 · 流程入口再交**（flow_smite）：map 点 7 ·  · 敌人 ；资格 没有等着开打的一场（宿主给 否）；窗口按钮 有 否 / 看得见 否 / 灰 否；提交前判断 refuse（没有等着开打的一场）
  - 结果：返回 false → map；信号 无；点用过 是→是；待战清掉 否；赠物次数 +0；talk_last —；地上新增 []；随机流 不动；物品编号 4→4
  - 核对（refuse）：一致

## 2. 对照 · 同一场开战

- 布置：自由模式种子 7、起点 1、万神院选自然之神 成功、开局信仰 nature、关猎手、体力抬满 9999、「动物交谈」直接记进已拿
- walk：{ "ok": true, "at": 7, "screen": "prebattle", "pending": true, "heard": [{ "sig": "battle_pending", "node": 7, "type": "battle", "enemy": "flame_wolf" }] }
- window：{ "screen": "prebattle", "button": true, "visible": true, "disabled": false, "label": "交谈", "tip": "对手每失去 1 点生命，对手获得 1 层【枯萎】；你每恢复 1 点生命，获得 1 层【新生】（持续伤害、持续恢复也算）", "fight": true }
- after：{ "screen": "battle", "button": false, "visible": false, "disabled": false, "label": "", "tip": "", "fight": false }
- next：{ "back": "map", "via": 1, "near": [{ "id": 9, "type": "elite", "enemy": "berserker", "species": "human" }], "target": { "id": 9, "type": "elite", "enemy": "berserker", "species": "human" }, "screen": "prebattle", "pending": true, "button": false }

- **同一场 · 开战**（press_fight）：prebattle 点 7 · battle · 敌人 flame_wolf；资格 给（宿主给 是）；窗口按钮 有 是 / 看得见 是 / 灰 否；提交前判断 skip
  - 预测：池 108 件（各档 [44, 28, 24, 7, 5]），第 0 次给，抽到 mountain_yam
  - 结果：返回 true → battle；信号 battle_finished；点用过 否→是；待战清掉 是；赠物次数 +0；talk_last —；地上新增 []；随机流 不动；物品编号 3→9
  - 核对（fight）：一致

## 3. 非野兽（自然遭遇）

- 布置：自由模式种子 7、起点 1、万神院选自然之神 成功、开局信仰 nature、关猎手、体力抬满 9999、「动物交谈」直接记进已拿
- target：{ "id": 9, "type": "elite", "enemy": "berserker", "species": "human" }
- walk：{ "ok": true, "at": 9, "screen": "prebattle", "pending": true, "heard": [{ "sig": "battle_pending", "node": 9, "type": "elite", "enemy": "berserker" }] }
- window：{ "screen": "prebattle", "button": false, "visible": false, "disabled": false, "label": "", "tip": "", "fight": true }

- **非野兽 · 流程入口硬交**（flow_smite）：prebattle 点 9 · elite · 敌人 berserker；资格 对手不是野兽（宿主给 否）；窗口按钮 有 否 / 看得见 否 / 灰 否；提交前判断 refuse（对手不是野兽）
  - 结果：返回 false → prebattle；信号 无；点用过 否→否；待战清掉 否；赠物次数 +0；talk_last —；地上新增 []；随机流 不动；物品编号 3→3
  - 核对（refuse）：一致

## 4. 无对应牌

- 布置：自由模式种子 7、起点 1、万神院选自然之神 成功、开局信仰 nature、关猎手、体力抬满 9999、不拿「动物交谈」
- walk：{ "ok": true, "at": 7, "screen": "prebattle", "pending": true, "heard": [{ "sig": "battle_pending", "node": 7, "type": "battle", "enemy": "flame_wolf" }] }
- window：{ "screen": "prebattle", "button": false, "visible": false, "disabled": false, "label": "", "tip": "", "fight": true }

- **无对应牌 · 流程入口硬交**（flow_smite）：prebattle 点 7 · battle · 敌人 flame_wolf；资格 没拿「动物交谈」（宿主给 否）；窗口按钮 有 否 / 看得见 否 / 灰 否；提交前判断 refuse（没拿「动物交谈」）
  - 结果：返回 false → prebattle；信号 无；点用过 否→否；待战清掉 否；赠物次数 +0；talk_last —；地上新增 []；随机流 不动；物品编号 3→3
  - 核对（refuse）：一致

## 5. 构造 · 首领与提交前失效

- 布置：自由模式种子 7、起点 1、万神院选自然之神 成功、开局信仰 nature、关猎手、体力抬满 9999、「动物交谈」直接记进已拿
- walk：{ "ok": true, "at": 7, "screen": "prebattle", "pending": true, "heard": [{ "sig": "battle_pending", "node": 7, "type": "battle", "enemy": "flame_wolf" }] }
- window：{ "screen": "prebattle", "button": true, "visible": true, "disabled": false, "label": "交谈", "tip": "对手每失去 1 点生命，对手获得 1 层【枯萎】；你每恢复 1 点生命，获得 1 层【新生】（持续伤害、持续恢复也算）", "fight": true }
- mid_window：{ "screen": "prebattle", "button": true, "visible": true, "disabled": false, "label": "交谈", "tip": "对手每失去 1 点生命，对手获得 1 层【枯萎】；你每恢复 1 点生命，获得 1 层【新生】（持续伤害、持续恢复也算）", "fight": true }

- **构造 · 首领（按钮还在）**（press_talk）：prebattle 点 7 · core · 敌人 flame_wolf；资格 首领战（核心点）（宿主给 否）；窗口按钮 有 是 / 看得见 是 / 灰 否；提交前判断 refuse（首领战（核心点））
  - 结果：返回 pressed → prebattle；信号 无；点用过 否→否；待战清掉 否；赠物次数 +0；talk_last —；地上新增 []；随机流 不动；物品编号 3→3
  - 核对（refuse）：一致

- **构造 · 提交前对手换成非野兽**（press_talk）：prebattle 点 7 · battle · 敌人 raider；资格 对手不是野兽（宿主给 否）；窗口按钮 有 是 / 看得见 是 / 灰 否；提交前判断 refuse（对手不是野兽）
  - 结果：返回 pressed → prebattle；信号 无；点用过 否→否；待战清掉 否；赠物次数 +0；talk_last —；地上新增 []；随机流 不动；物品编号 3→3
  - 核对（refuse）：一致

- **构造 · 提交前待战清掉**（press_talk）：prebattle 点 7 ·  · 敌人 ；资格 没有等着开打的一场（宿主给 否）；窗口按钮 有 是 / 看得见 是 / 灰 否；提交前判断 refuse（没有等着开打的一场）
  - 结果：返回 pressed → prebattle；信号 无；点用过 否→否；待战清掉 否；赠物次数 +0；talk_last —；地上新增 []；随机流 不动；物品编号 3→3
  - 核对（refuse）：一致

- **构造 · 提交前点不在了**（press_talk）：prebattle 点 99999 · battle · 敌人 flame_wolf；资格 给（宿主给 是）；窗口按钮 有 是 / 看得见 是 / 灰 否；提交前判断 roll_only（等着的那一场找不到点）
  - 预测：池 108 件（各档 [44, 28, 24, 7, 5]），第 0 次给，抽到 mountain_yam
  - 结果：返回 pressed → prebattle；信号 无；点用过 否→否；待战清掉 否；赠物次数 +1；talk_last —；地上新增 []；随机流 不动；物品编号 3→3
  - 核对（roll_only）：一致

- **构造之后 · 正常交谈**（press_talk）：prebattle 点 7 · battle · 敌人 flame_wolf；资格 给（宿主给 是）；窗口按钮 有 是 / 看得见 是 / 灰 否；提交前判断 skip
  - 预测：池 108 件（各档 [44, 28, 24, 7, 5]），第 1 次给，抽到 ironwood_sapling
  - 结果：返回 pressed → map；信号 battle_skipped, gifted；点用过 否→是；待战清掉 是；赠物次数 +1；talk_last ironwood_sapling；地上新增 [3]；随机流 不动；物品编号 3→4
  - 赠物：编号 3 ironwood_sapling，地上第 0 个、摆放点 (0.02, 0.905)（通知说地上 是）
  - 核对（skip）：一致

## 6. 构造 · 空池

- 布置：自由模式种子 7、起点 1、万神院选自然之神 成功、开局信仰 nature、关猎手、体力抬满 9999、「动物交谈」直接记进已拿
- walk：{ "ok": true, "at": 7, "screen": "prebattle", "pending": true, "heard": [{ "sig": "battle_pending", "node": 7, "type": "battle", "enemy": "flame_wolf" }] }
- window：{ "screen": "prebattle", "button": true, "visible": true, "disabled": false, "label": "交谈", "tip": "对手每失去 1 点生命，对手获得 1 层【枯萎】；你每恢复 1 点生命，获得 1 层【新生】（持续伤害、持续恢复也算）", "fight": true }

- **构造 · 空池交谈**（press_talk）：prebattle 点 7 · battle · 敌人 flame_wolf；资格 给（宿主给 是）；窗口按钮 有 是 / 看得见 是 / 灰 否；提交前判断 skip
  - 预测：池 0 件（各档 [0, 0, 0, 0, 0]），第 0 次给，抽到 无
  - 结果：返回 pressed → map；信号 battle_skipped；点用过 否→是；待战清掉 是；赠物次数 +1；talk_last —；地上新增 []；随机流 不动；物品编号 3→3
  - 核对（skip）：一致

## 7. 关闭重开（读档）

- 布置：自由模式种子 7、起点 1、万神院选自然之神 成功、开局信仰 nature、关猎手、体力抬满 9999、「动物交谈」直接记进已拿
- walk：{ "ok": true, "at": 7, "screen": "prebattle", "pending": true, "heard": [{ "sig": "battle_pending", "node": 7, "type": "battle", "enemy": "flame_wolf" }] }
- window：{ "screen": "prebattle", "button": true, "visible": true, "disabled": false, "label": "交谈", "tip": "对手每失去 1 点生命，对手获得 1 层【枯萎】；你每恢复 1 点生命，获得 1 层【新生】（持续伤害、持续恢复也算）", "fight": true }
- hide：false
- reopen：{ "saved": true, "went": true, "run": true, "screen": "prebattle", "gift_n": [0, 0], "pending": [7, 7], "ground": [[], []], "card": true }
- window2：{ "screen": "prebattle", "button": true, "visible": true, "disabled": false, "label": "交谈", "tip": "对手每失去 1 点生命，对手获得 1 层【枯萎】；你每恢复 1 点生命，获得 1 层【新生】（持续伤害、持续恢复也算）", "fight": true }

- **读档重开 · 交谈**（press_talk）：prebattle 点 7 · battle · 敌人 flame_wolf；资格 给（宿主给 是）；窗口按钮 有 是 / 看得见 是 / 灰 否；提交前判断 skip
  - 预测：池 108 件（各档 [44, 28, 24, 7, 5]），第 0 次给，抽到 mountain_yam
  - 结果：返回 pressed → map；信号 battle_skipped, gifted；点用过 否→是；待战清掉 是；赠物次数 +1；talk_last mountain_yam；地上新增 [5]；随机流 不动；物品编号 5→6
  - 赠物：编号 5 mountain_yam，地上第 0 个、摆放点 (0.02, 0.905)（通知说地上 是）
  - 核对（skip）：一致
