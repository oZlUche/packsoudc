# MOD-629 休息点未结事件与同点重复首访奖励（真实地图屏）

自由模式种子 9、起点 1（出生在点 4，点 5 = 休息点）；万神院选自然；关猎手。走 = 地图屏 `step`；事件 = 事件屏真实选项。

## shuttle

固定折返：4 → 5（「不算用掉」）→ 4 → 5（「不算用掉」）→ 4 → 5，最后在 5 休息 + 祷告结清

人工调整：
- 自由模式种子 9、起点 4、开局信仰 nature、关猎手、体力抬满 9999、「亲近自然」直接记进已拿
- 神坛献祭：造一件 honey_pomelo 直接交给 AltarModule.offer（神坛屏献祭同一入口）

| 次 | 局 | 点 | 类型 | 首访 | 走前 visited / 暂离 | 走后 visited / 暂离 | 事件完成 | 行动 | 倒计时（剩 / 扣） | 来源 | 增量 | 累计 | 副本 | 副本累计 | 提示 | 饱腹 | 信仰点 | 探索步 | 选项 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 778d3c | 5 | rest | true | false / false | false / false | — | 1 | 35 / 1 | first | 35.0 | 35.0 | 奖 | 35.0 | 亲近自然：下一场临时生命上限 +35（共 35） | [0, 0] | [0, 0] | [0, 1] | PassTime+Proceed / PassTime+Proceed+RestoreVitality / PassTime+RefillAmmo / OpenAltar / PassTime+AltarPray / JimieSacrifice+NextEvent / OpenForge /  |
| 2 | 778d3c | 4 | spawn | false | true / false | true / false | — | 1 | 34 / 1 | — | 0.0 | 35.0 | not_calm | 35.0 | — | [0, 0] | [0, 0] | [1, 1] |  |
| 3 | 778d3c | 5 | rest | true | false / false | false / false | — | 1 | 33 / 1 | first | 35.0 | 70.0 | rewarded_before | 35.0 | 亲近自然：下一场临时生命上限 +35（共 70） | [0, 0] | [0, 0] | [1, 1] | PassTime+Proceed / PassTime+Proceed+RestoreVitality / PassTime+RefillAmmo / OpenAltar / PassTime+AltarPray / JimieSacrifice+NextEvent / OpenForge /  |
| 4 | 778d3c | 4 | spawn | false | true / false | true / false | — | 1 | 32 / 1 | — | 0.0 | 70.0 | not_calm | 35.0 | — | [0, 0] | [0, 0] | [1, 1] |  |
| 5 | 778d3c | 5 | rest | true | false / false | false / false | — | 1 | 31 / 1 | first | 35.0 | 105.0 | rewarded_before | 35.0 | 亲近自然：下一场临时生命上限 +35（共 105） | [0, 0] | [0, 0] | [1, 1] | PassTime+Proceed / PassTime+Proceed+RestoreVitality / PassTime+RefillAmmo / OpenAltar / PassTime+AltarPray / JimieSacrifice+NextEvent / OpenForge /  |

| 次 | 本卡（中） | 本卡（英） |
|---|---|---|
| 1 | 首访 +35 · 累计 35 | first visit +35 · total 35 |
| 2 | 不加 · 累计 35 | no bonus · total 35 |
| 3 | 首访 +35 · 累计 70 | first visit +35 · total 70 |
| 4 | 不加 · 累计 70 | no bonus · total 70 |
| 5 | 首访 +35 · 累计 105 | first visit +35 · total 105 |

| 在第几次到达后 | 点 | 选项 | 行动 | 倒计时剩 | 体力 | 休息 / 神坛用掉 | 走过 / 暂离 | 屏 |
|---|---|---|---|---|---|---|---|---|
| 1 | 5 | 不算用掉 | 0 | 35 | [9999, 9999] | false / false | false / false | map |
| 3 | 5 | 不算用掉 | 0 | 33 | [9999, 9999] | false / false | false / false | map |
| 5 | 5 | 倒计时 −{pass_time_actions}，回 {rest_total} 点体力 | 2 | 29 | [9999, 9999] | true / false | false / false | event |
| 5 | 5 | 献祭或特殊操作，二选一 | 0 | 29 | [9999, 9999] | true / false | false / false | altar |
| 5 | 5 | AltarModule.offer 1 | 0 | 29 | [9999, 9999] | true / true | true / false | map |

- 宿主累计 105.0；副本（同一局同一地点只奖一次）累计 35.0
- 开关关：{"why":"off"}；写坏：{"why":"invalid"}；重算两次相同、随机流与累计不动 true
- 另记：{"after_finish":{"revisit":false,"type":"rest","visited":true},"finished":true,"rest_options":["PassTime+Proceed","PassTime+Proceed+RestoreVitality","PassTime+RefillAmmo","OpenAltar","PassTime+AltarPray","JimieSacrifice+NextEvent","OpenForge",""]}

## settle_first

先结清：4 → 5 休息 + 祷告（两份用掉才标走过）→ 4 → 5

人工调整：
- 自由模式种子 9、起点 4、开局信仰 nature、关猎手、体力抬满 9999、「亲近自然」直接记进已拿
- 神坛献祭：造一件 honey_pomelo 直接交给 AltarModule.offer（神坛屏献祭同一入口）

| 次 | 局 | 点 | 类型 | 首访 | 走前 visited / 暂离 | 走后 visited / 暂离 | 事件完成 | 行动 | 倒计时（剩 / 扣） | 来源 | 增量 | 累计 | 副本 | 副本累计 | 提示 | 饱腹 | 信仰点 | 探索步 | 选项 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 6dd4d9 | 5 | rest | true | false / false | false / false | — | 1 | 35 / 1 | first | 35.0 | 35.0 | 奖 | 35.0 | 亲近自然：下一场临时生命上限 +35（共 35） | [0, 0] | [0, 0] | [0, 1] | PassTime+Proceed / PassTime+Proceed+RestoreVitality / PassTime+RefillAmmo / OpenAltar / PassTime+AltarPray / JimieSacrifice+NextEvent / OpenForge /  |
| 2 | 6dd4d9 | 4 | spawn | false | true / false | true / false | — | 1 | 32 / 1 | — | 0.0 | 35.0 | not_calm | 35.0 | — | [0, 0] | [5, 5] | [1, 1] |  |
| 3 | 6dd4d9 | 5 | rest | false | true / false | true / false | — | 1 | 31 / 1 | — | 0.0 | 35.0 | not_first | 35.0 | — | [0, 0] | [5, 5] | [1, 1] |  |

| 次 | 本卡（中） | 本卡（英） |
|---|---|---|
| 1 | 首访 +35 · 累计 35 | first visit +35 · total 35 |
| 2 | 不加 · 累计 35 | no bonus · total 35 |
| 3 | 不加 · 累计 35 | no bonus · total 35 |

| 在第几次到达后 | 点 | 选项 | 行动 | 倒计时剩 | 体力 | 休息 / 神坛用掉 | 走过 / 暂离 | 屏 |
|---|---|---|---|---|---|---|---|---|
| 1 | 5 | 倒计时 −{pass_time_actions}，回 {rest_total} 点体力 | 2 | 33 | [9999, 9999] | true / false | false / false | event |
| 1 | 5 | 献祭或特殊操作，二选一 | 0 | 33 | [9999, 9999] | true / false | false / false | altar |
| 1 | 5 | AltarModule.offer 1 | 0 | 33 | [9999, 9999] | true / true | true / false | map |

- 宿主累计 35.0；副本（同一局同一地点只奖一次）累计 35.0
- 开关关：{"why":"off"}；写坏：{"why":"invalid"}；重算两次相同、随机流与累计不动 true
- 另记：{"finished":true,"rest_options":["PassTime+Proceed","PassTime+Proceed+RestoreVitality","PassTime+RefillAmmo","OpenAltar","PassTime+AltarPray","JimieSacrifice+NextEvent","OpenForge",""]}

## other_node

异点：4 → 5（「不算用掉」）→ 4 → 6（搜索点）

人工调整：
- 自由模式种子 9、起点 4、开局信仰 nature、关猎手、体力抬满 9999、「亲近自然」直接记进已拿

| 次 | 局 | 点 | 类型 | 首访 | 走前 visited / 暂离 | 走后 visited / 暂离 | 事件完成 | 行动 | 倒计时（剩 / 扣） | 来源 | 增量 | 累计 | 副本 | 副本累计 | 提示 | 饱腹 | 信仰点 | 探索步 | 选项 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 1821ba | 5 | rest | true | false / false | false / false | — | 1 | 35 / 1 | first | 35.0 | 35.0 | 奖 | 35.0 | 亲近自然：下一场临时生命上限 +35（共 35） | [0, 0] | [0, 0] | [0, 1] | PassTime+Proceed / PassTime+Proceed+RestoreVitality / PassTime+RefillAmmo / OpenAltar / PassTime+AltarPray / JimieSacrifice+NextEvent / OpenForge /  |
| 2 | 1821ba | 4 | spawn | false | true / false | true / false | — | 1 | 34 / 1 | — | 0.0 | 35.0 | not_calm | 35.0 | — | [0, 0] | [0, 0] | [1, 1] |  |
| 3 | 1821ba | 5 | rest | true | false / false | false / false | — | 1 | 33 / 1 | first | 35.0 | 70.0 | rewarded_before | 35.0 | 亲近自然：下一场临时生命上限 +35（共 70） | [0, 0] | [0, 0] | [1, 1] | PassTime+Proceed / PassTime+Proceed+RestoreVitality / PassTime+RefillAmmo / OpenAltar / PassTime+AltarPray / JimieSacrifice+NextEvent / OpenForge /  |
| 4 | 1821ba | 6 | search | true | false / false | false / false | — | 1 | 32 / 1 | first | 35.0 | 105.0 | 奖 | 70.0 | 亲近自然：下一场临时生命上限 +35（共 105） | [0, 0] | [0, 0] | [1, 2] | PassTime+OpenSearch /  |

| 次 | 本卡（中） | 本卡（英） |
|---|---|---|
| 1 | 首访 +35 · 累计 35 | first visit +35 · total 35 |
| 2 | 不加 · 累计 35 | no bonus · total 35 |
| 3 | 首访 +35 · 累计 70 | first visit +35 · total 70 |
| 4 | 首访 +35 · 累计 105 | first visit +35 · total 105 |

| 在第几次到达后 | 点 | 选项 | 行动 | 倒计时剩 | 体力 | 休息 / 神坛用掉 | 走过 / 暂离 | 屏 |
|---|---|---|---|---|---|---|---|---|
| 1 | 5 | 不算用掉 | 0 | 35 | [9999, 9999] | false / false | false / false | map |

- 宿主累计 105.0；副本（同一局同一地点只奖一次）累计 70.0
- 开关关：{"why":"off"}；写坏：{"why":"invalid"}；重算两次相同、随机流与累计不动 true
- 另记：{"search_options":["PassTime+OpenSearch",""]}

## after_battle

战后再入：4 → 5（「不算用掉」）→ 走去最近的战斗点开战 → 回到 5

人工调整：
- 自由模式种子 9、起点 4、开局信仰 nature、关猎手、体力抬满 9999、「亲近自然」直接记进已拿
- 背包放 [&"battle_axe", &"chain_mail"]（放下 2 件）

| 次 | 局 | 点 | 类型 | 首访 | 走前 visited / 暂离 | 走后 visited / 暂离 | 事件完成 | 行动 | 倒计时（剩 / 扣） | 来源 | 增量 | 累计 | 副本 | 副本累计 | 提示 | 饱腹 | 信仰点 | 探索步 | 选项 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 777be5 | 5 | rest | true | false / false | false / false | — | 1 | 35 / 1 | first | 35.0 | 35.0 | 奖 | 35.0 | 亲近自然：下一场临时生命上限 +35（共 35） | [0, 0] | [0, 0] | [0, 1] | PassTime+Proceed / PassTime+Proceed+RestoreVitality / PassTime+RefillAmmo / OpenAltar / PassTime+AltarPray / JimieSacrifice+NextEvent / OpenForge /  |
| 2 | 777be5 | 6 | search | true | false / false | false / false | — | 1 | 34 / 1 | first | 35.0 | 70.0 | 奖 | 70.0 | 亲近自然：下一场临时生命上限 +35（共 70） | [0, 0] | [0, 0] | [1, 2] | PassTime+OpenSearch /  |
| 3 | 777be5 | 15 | search | true | false / false | false / false | — | 1 | 33 / 1 | first | 35.0 | 105.0 | 奖 | 105.0 | 亲近自然：下一场临时生命上限 +35（共 105） | [0, 0] | [0, 8] | [2, 3] | PassTime+OpenSearch /  |
| 4 | 777be5 | 23 | event | true | false / false | false / false | — | 1 | 32 / 1 | first | 35.0 | 140.0 | 奖 | 140.0 | 亲近自然：下一场临时生命上限 +35（共 140） | [0, 0] | [8, 16] | [3, 4] | RestoreVitality /  |
| 5 | 777be5 | 28 | battle | true | false / false | false / false | — | 1 | 31 / 1 | — | 0.0 | 140.0 | not_calm | 140.0 | — | [0, 0] | [16, 24] | [4, 5] |  |
| 6 | 777be5 | 23 | event | false | true / false | true / false | — | 1 | 30 / 1 | — | 0.0 | 0.0 | not_first | 0.0 | — | [0, 0] | [26, 26] | [5, 5] |  |
| 7 | 777be5 | 15 | search | false | true / false | true / false | — | 1 | 29 / 1 | — | 0.0 | 0.0 | not_first | 0.0 | — | [0, 0] | [26, 26] | [5, 5] |  |
| 8 | 777be5 | 6 | search | false | true / false | true / false | — | 1 | 28 / 1 | — | 0.0 | 0.0 | not_first | 0.0 | 自然之神的目光落在「锁子甲」上：它成了「自然之神赐福的锁子甲」 | [0, 0] | [26, 26] | [5, 5] |  |
| 9 | 777be5 | 5 | rest | true | false / false | false / false | — | 1 | 27 / 1 | first | 35.0 | 35.0 | rewarded_before | 0.0 | 亲近自然：下一场临时生命上限 +35（共 35） | [0, 0] | [26, 26] | [5, 5] | PassTime+Proceed / PassTime+Proceed+RestoreVitality / PassTime+RefillAmmo / OpenAltar / PassTime+AltarPray / JimieSacrifice+NextEvent / OpenForge /  |

| 次 | 本卡（中） | 本卡（英） |
|---|---|---|
| 1 | 首访 +35 · 累计 35 | first visit +35 · total 35 |
| 2 | 首访 +35 · 累计 70 | first visit +35 · total 70 |
| 3 | 首访 +35 · 累计 105 | first visit +35 · total 105 |
| 4 | 首访 +35 · 累计 140 | first visit +35 · total 140 |
| 5 | 不加 · 累计 140 | no bonus · total 140 |
| 6 | 不加 · 累计 0 | no bonus · total 0 |
| 7 | 不加 · 累计 0 | no bonus · total 0 |
| 8 | 不加 · 累计 0 | no bonus · total 0 |
| 9 | 首访 +35 · 累计 35 | first visit +35 · total 35 |

| 在第几次到达后 | 点 | 选项 | 行动 | 倒计时剩 | 体力 | 休息 / 神坛用掉 | 走过 / 暂离 | 屏 |
|---|---|---|---|---|---|---|---|---|
| 1 | 5 | 不算用掉 | 0 | 35 | [9999, 9999] | false / false | false / false | map |

- 宿主累计 35.0；副本（同一局同一地点只奖一次）累计 0.0
- 开关关：{"why":"off"}；写坏：{"why":"invalid"}；重算两次相同、随机流与累计不动 true
- 另记：{"battle":28,"fight":{"near_after":0.0,"near_before":140.0,"ok":true,"phase":"ON_MAP"},"rest_options":["PassTime+Proceed","PassTime+Proceed+RestoreVitality","PassTime+RefillAmmo","OpenAltar","PassTime+AltarPray","JimieSacrifice+NextEvent","OpenForge",""]}

## new_run

新局同编号：4 → 5（「不算用掉」）；另开一局同种子同起点，4 → 5

人工调整：
- 自由模式种子 9、起点 4、开局信仰 nature、关猎手、体力抬满 9999、「亲近自然」直接记进已拿
- 另一局：自由模式种子 9、起点 4、开局信仰 nature、关猎手、体力抬满 9999、「亲近自然」直接记进已拿

| 次 | 局 | 点 | 类型 | 首访 | 走前 visited / 暂离 | 走后 visited / 暂离 | 事件完成 | 行动 | 倒计时（剩 / 扣） | 来源 | 增量 | 累计 | 副本 | 副本累计 | 提示 | 饱腹 | 信仰点 | 探索步 | 选项 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 6160dc | 5 | rest | true | false / false | false / false | — | 1 | 35 / 1 | first | 35.0 | 35.0 | 奖 | 35.0 | 亲近自然：下一场临时生命上限 +35（共 35） | [0, 0] | [0, 0] | [0, 1] | PassTime+Proceed / PassTime+Proceed+RestoreVitality / PassTime+RefillAmmo / OpenAltar / PassTime+AltarPray / JimieSacrifice+NextEvent / OpenForge /  |
| 1 | f51be0 | 5 | rest | true | false / false | false / false | — | 1 | 35 / 1 | first | 35.0 | 35.0 | 奖 | 35.0 | 亲近自然：下一场临时生命上限 +35（共 35） | [0, 0] | [0, 0] | [0, 1] | PassTime+Proceed / PassTime+Proceed+RestoreVitality / PassTime+RefillAmmo / OpenAltar / PassTime+AltarPray / JimieSacrifice+NextEvent / OpenForge /  |

| 次 | 本卡（中） | 本卡（英） |
|---|---|---|
| 1 | 首访 +35 · 累计 35 | first visit +35 · total 35 |
| 1 | 首访 +35 · 累计 35 | first visit +35 · total 35 |

| 在第几次到达后 | 点 | 选项 | 行动 | 倒计时剩 | 体力 | 休息 / 神坛用掉 | 走过 / 暂离 | 屏 |
|---|---|---|---|---|---|---|---|---|
| 1 | 5 | 不算用掉 | 0 | 35 | [9999, 9999] | false / false | false / false | map |

- 宿主累计 35.0；副本（同一局同一地点只奖一次）累计 35.0
- 开关关：{"why":"off"}；写坏：{"why":"invalid"}；重算两次相同、随机流与累计不动 true
- 另记：{"run_ids":["run-1a290ebe5e6-066160dc","run-1a290ebe75e-68f51be0"],"same_node":true}

## no_card

无牌：不拿「亲近自然」，同固定折返

人工调整：
- 自由模式种子 9、起点 4、开局信仰 nature、关猎手、体力抬满 9999、不拿「亲近自然」
- 神坛献祭：造一件 honey_pomelo 直接交给 AltarModule.offer（神坛屏献祭同一入口）

| 次 | 局 | 点 | 类型 | 首访 | 走前 visited / 暂离 | 走后 visited / 暂离 | 事件完成 | 行动 | 倒计时（剩 / 扣） | 来源 | 增量 | 累计 | 副本 | 副本累计 | 提示 | 饱腹 | 信仰点 | 探索步 | 选项 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 899243 | 5 | rest | true | false / false | false / false | — | 1 | 35 / 1 | — | 0.0 | 0.0 | no_card | 0.0 | — | [0, 0] | [0, 0] | [0, 1] | PassTime+Proceed / PassTime+Proceed+RestoreVitality / PassTime+RefillAmmo / OpenAltar / PassTime+AltarPray / JimieSacrifice+NextEvent / OpenForge /  |
| 2 | 899243 | 4 | spawn | false | true / false | true / false | — | 1 | 34 / 1 | — | 0.0 | 0.0 | no_card | 0.0 | — | [0, 0] | [0, 0] | [1, 1] |  |
| 3 | 899243 | 5 | rest | true | false / false | false / false | — | 1 | 33 / 1 | — | 0.0 | 0.0 | no_card | 0.0 | — | [0, 0] | [0, 0] | [1, 1] | PassTime+Proceed / PassTime+Proceed+RestoreVitality / PassTime+RefillAmmo / OpenAltar / PassTime+AltarPray / JimieSacrifice+NextEvent / OpenForge /  |
| 4 | 899243 | 4 | spawn | false | true / false | true / false | — | 1 | 32 / 1 | — | 0.0 | 0.0 | no_card | 0.0 | — | [0, 0] | [0, 0] | [1, 1] |  |
| 5 | 899243 | 5 | rest | true | false / false | false / false | — | 1 | 31 / 1 | — | 0.0 | 0.0 | no_card | 0.0 | — | [0, 0] | [0, 0] | [1, 1] | PassTime+Proceed / PassTime+Proceed+RestoreVitality / PassTime+RefillAmmo / OpenAltar / PassTime+AltarPray / JimieSacrifice+NextEvent / OpenForge /  |

| 次 | 本卡（中） | 本卡（英） |
|---|---|---|
| 1 | 不加 · 累计 0 | no bonus · total 0 |
| 2 | 不加 · 累计 0 | no bonus · total 0 |
| 3 | 不加 · 累计 0 | no bonus · total 0 |
| 4 | 不加 · 累计 0 | no bonus · total 0 |
| 5 | 不加 · 累计 0 | no bonus · total 0 |

| 在第几次到达后 | 点 | 选项 | 行动 | 倒计时剩 | 体力 | 休息 / 神坛用掉 | 走过 / 暂离 | 屏 |
|---|---|---|---|---|---|---|---|---|
| 1 | 5 | 不算用掉 | 0 | 35 | [9999, 9999] | false / false | false / false | map |
| 3 | 5 | 不算用掉 | 0 | 33 | [9999, 9999] | false / false | false / false | map |
| 5 | 5 | 倒计时 −{pass_time_actions}，回 {rest_total} 点体力 | 2 | 29 | [9999, 9999] | true / false | false / false | event |
| 5 | 5 | 献祭或特殊操作，二选一 | 0 | 29 | [9999, 9999] | true / false | false / false | altar |
| 5 | 5 | AltarModule.offer 1 | 0 | 29 | [9999, 9999] | true / true | true / false | map |

- 宿主累计 0.0；副本（同一局同一地点只奖一次）累计 0.0
- 开关关：{"why":"off"}；写坏：{"why":"invalid"}；重算两次相同、随机流与累计不动 true
- 另记：{"after_finish":{"revisit":false,"type":"rest","visited":true},"finished":true,"rest_options":["PassTime+Proceed","PassTime+Proceed+RestoreVitality","PassTime+RefillAmmo","OpenAltar","PassTime+AltarPray","JimieSacrifice+NextEvent","OpenForge",""]}

## upgrade

升级：4 → 5（「不算用掉」），记进升级版，→ 4 → 5

人工调整：
- 自由模式种子 9、起点 4、开局信仰 nature、关猎手、体力抬满 9999、「亲近自然」直接记进已拿
- 「亲近自然」升级版直接记进已拿（基础牌留着，宿主升级版要求先有基础牌）

| 次 | 局 | 点 | 类型 | 首访 | 走前 visited / 暂离 | 走后 visited / 暂离 | 事件完成 | 行动 | 倒计时（剩 / 扣） | 来源 | 增量 | 累计 | 副本 | 副本累计 | 提示 | 饱腹 | 信仰点 | 探索步 | 选项 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | a86924 | 5 | rest | true | false / false | false / false | — | 1 | 35 / 1 | first | 35.0 | 35.0 | 奖 | 35.0 | 亲近自然：下一场临时生命上限 +35（共 35） | [0, 0] | [0, 0] | [0, 1] | PassTime+Proceed / PassTime+Proceed+RestoreVitality / PassTime+RefillAmmo / OpenAltar / PassTime+AltarPray / JimieSacrifice+NextEvent / OpenForge /  |
| 2 | a86924 | 4 | spawn | false | true / false | true / false | — | 1 | 34 / 1 | — | 0.0 | 35.0 | not_calm | 35.0 | — | [0, 0] | [0, 0] | [1, 1] |  |
| 3 | a86924 | 5 | rest | true | false / false | false / false | — | 1 | 33 / 1 | first | 70.0 | 105.0 | rewarded_before | 35.0 | 亲近自然：下一场临时生命上限 +70（共 105） | [0, 0] | [0, 0] | [1, 1] | PassTime+Proceed / PassTime+Proceed+RestoreVitality / PassTime+RefillAmmo / OpenAltar / PassTime+AltarPray / JimieSacrifice+NextEvent / OpenForge /  |

| 次 | 本卡（中） | 本卡（英） |
|---|---|---|
| 1 | 首访 +35 · 累计 35 | first visit +35 · total 35 |
| 2 | 不加 · 累计 35 | no bonus · total 35 |
| 3 | 首访 +70 · 累计 105 | first visit +70 · total 105 |

| 在第几次到达后 | 点 | 选项 | 行动 | 倒计时剩 | 体力 | 休息 / 神坛用掉 | 走过 / 暂离 | 屏 |
|---|---|---|---|---|---|---|---|---|
| 1 | 5 | 不算用掉 | 0 | 35 | [9999, 9999] | false / false | false / false | map |

- 宿主累计 105.0；副本（同一局同一地点只奖一次）累计 35.0
- 开关关：{"why":"off"}；写坏：{"why":"invalid"}；重算两次相同、随机流与累计不动 true
- 另记：{}

## 两轮隔离重放

- shuttle：{"first_diff":-1,"near":[105.0,105.0],"rows":5,"same":true}
- after_battle：{"first_diff":-1,"near":[35.0,35.0],"rows":9,"same":true}

