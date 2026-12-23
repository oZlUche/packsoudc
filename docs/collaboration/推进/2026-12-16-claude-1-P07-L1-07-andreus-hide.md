# P07-L1-07 r1 · A1：安德烈乌斯【藏身】留空值不值（claude-1 简报）

- 卡：[P07-L1-07](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/P07-L1-07.md)。角色表 01、[开场裁定](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#opener-rules)。
- 分支：`collab/p07-l1-07-andreus-scout-run-r1`（基线 L1-06 固定代码 `3c2bc9731`），认领 `0cfe4f0ba`，PR [#1566](https://github.com/oZlUche/packsoudc/pull/1566) → `collab/p07-l1-06-pantheon-play-r1`，候选，勿合并。
- **A1 可测 SHA = `cc9a8c266`**（核心 `2b54fb293`，战前屏、正式路线测试与截图工具 `cc9a8c266`）。候选开关 `settings.earth_trial` 默认关；无信者选择账只在明确选了无信后才有（#1545 把它挂到开关后面，本段不改）。
- A2（01S3 探头）未开始：等 [QA-Faithless-Scout](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Faithless-Scout.md) 已核 SHA。

## 入口

出发页信仰条点「无信者」→ 出征安德烈乌斯 → 6 / 12 / 18 / 24 / 30 级正常质变位：原通用回退 + 谈判、**藏身**、讨个价（一位一张，选了占位，通用位不补发）→ 拿藏身 → 每场开战时按那一刻的背包判。战前屏自己那列底下有一行写这一刻生不生效，整包时跟着变。

## 规则落点

| 项 | 落点 |
|---|---|
| 谁有 | `P07FaithlessRun.WIRED` 加 `01P3`；选择账沿用 L1-04（同一份 `RunState.faithless_run`）。改信 = 暂停（`W_PAUSED`），旧档没有选择账 = 没有 |
| 判定（开战那一刻） | `P07AndreusScoutRun.spots / cross_spots / board_why`（照 1V `2a4d9c97e` 的 `block_owner` 重写，只读棋盘）：四格都在同一只包、都能放（缺格不算）、都空。多块只算一次；两只包拼的另列为 `W_CROSS`，不算；填掉一格、那只包没有别的整块 = `W_NONE` |
| 挂规则 | `RunState.compile_player` 里 `P07AndreusScoutRun.rule_for(self)`；规则 = `FaithMechanicTrigger[BATTLE_START, DAMAGE]` + `P07AndreusScoutRunEffect` |
| 结算（宿主增量） | `CombatantRuntime.hit_ward`、`DamagePacket.warded`；`DamageResolver._land` 在格挡、护甲之后、落血之前：对方直接命中（`is_attack`、来源是另一边）、仍要扣血 → 抵消 `min(hit_ward, 要扣的)`，然后清零。全挡、护甲吸满不走到这里，不消耗；持续伤害、效果伤害、自己这边打的都不用；伤害事件写 `warded` |
| 战记 | `P07AndreusScoutRunText`（`core/battle/faith`）：开战「【藏身】：包里留着 2×2 空位，对方第一次让你掉血的直接命中最多抵消 18」，用掉时「【藏身】抵消 11 点生命，这一下实际掉血 0」 |
| 账 | `P07AndreusScoutRun.ledger(result)` → ready / used / warded / lost / at / uid / hp_lost / first_hp |

## 同敌生命账（`tests/ui/test_p07_andreus_scout_run_flow.gd::frame_ledger`）

三趟出发、选牌完全一样（种子 38，出生点 7，6 级位拿藏身），打同一处战斗点（第 26 点，狂战士），只差背包。测试控制：起手装备打不过这一处，三趟都只把生命上限调到 10000 让整场打完；出手、伤害、记录都不碰。

| | A 起手原样 | B 留空 | C 装满 |
|---|---|---|---|
| 右包 | 小刀竖放、绷带在 (5,0)，没有整块 2×2 | 丢绷带、小刀横放 → (4,1) 起一块 2×2 | 同 B，再把一件不进战斗的 1×1（`ale`，按条件挑编号第一件）放进 (4,1) |
| 开战判定 | 没有（`no_block`） | 生效 | 没有（`no_block`） |
| 第一下（1.2 s，原伤 11，格挡 0，护甲 0） | 掉 11 | 抵消 11，掉 0 | 掉 11 |
| 整场掉的生命 | 345.5 | 345.5 | 356.5 |
| 胜负 / 时长 | 胜 / 12.72 s | 胜 / 13.90 s | 胜 / 13.90 s |

B、C 同一个敌人、同一刻挨第一下，原伤、格挡、护甲一样；整场只差抵消的 11。A 对 B：留空要丢一卷绷带、把小刀横过来，这一场省下的生命和绷带回的差不多，但小刀挪开后打得慢了 1.2 秒。这是本段要交的「值不值」：取舍在包里的格子，不在数值上限。

## 战前屏（`frame_prebattle`、`frame_without`）

- 选了藏身：起手写「【藏身】：没有哪只包留着 2×2 空位」（提醒色）→ 丢绷带、横放小刀 →「【藏身】：开战时这样摆就生效」（淡字）→ 空位放一件 → 又是「没有」→ 拿走 → 生效 → 开战：开场挂上，第一下 11 全抵。
- 对照：无信出发、6 级拿谈判不拿藏身，留着 2×2 也没用（`not_held`），战前屏没有那一行，开战不挂。

## 单元（`tests/run/test_p07_andreus_scout_run.gd` 37）

- 结算：余伤 18 扣 0、19 扣 1；一下 5 抵 5 就用掉（剩下的不留）；护甲全吸住不用、护甲剩 10 再抵 10；格挡 5 先算、格挡全挡（4 ≤ 5）不用、下一下 30 − 5 − 18 = 7；持续伤害、效果伤害、自己这边打的照扣不用；同一刻三段只抵第一段；没有藏身照扣。
- 开战规则：开战给 18、写一句；对方一下 20 → 抵 18 掉 2，第二下照扣 20；两条战记和句子。
- 2×2：两只 3×3 包空着各四处（多块一次）、跨包两处另列；两包正中各放 1×1 → 单包没有、只剩跨包（`cross_only`）；挪一件后各剩两处；拿走又是四处。
- 原因：没拿 / 不挂规则、WIRED 有它、牌名与说明有字。

## 改动的既有测试

L1-04 的选牌测试原来写死「只摆谈判、讨个价两张」。现在多了藏身，期望改为三张（`test_p07_faithless_run.gd` `run_slots` 改成 30 级才拿完、`run_order_and_jump`；`test_p07_faithless_run_flow.gd` 两处），其余不动。四个 faithless 套件 619 条通过。

## 自测

| 命令（Godot 4.7.1，`--headless --path . --script res://tests/run_tests.gd -- …`） | 结果 |
|---|---|
| `/test_p07_andreus_scout_run`（单元 37 + 流程 56） | 93 通过，退出 0 |
| `/test_p07_faithless`（4 套件） | 619 通过，退出 0 |
| `/test_damage /test_effect_system /test_narrator /test_layering /test_mechanic_log /test_fonts_168 /test_p07_1s /test_p07_pantheon_play /test_p07_earth` | 改期望前 5313 条只有上面 8 条 L1-04 期望不符；改后对应套件通过 |
| `/test_fonts_168 /test_prebattle /test_layering /test_theme` | 254 通过，退出 0 |
| `tools/warnings.sh` | 共 3 条（`tools/field_kit/bake.gd` 旧的），本段 0 |
| `tools/test.sh --full`（`cc9a8c266`，独立工作区） | 67156 条 / 484 套件通过，SCRIPT ERROR 0，1557 s；退出 1 只来自基线：5 条独占窗口 ERROR（#1395）+ 3 条 `bake.gd` 警告 |

截图（`tools/p07/p07_andreus_scout_run_shot.gd`，中英 × 小中大，960 宽）：[evidence/2026-12-16-p07-l1-07-hide](../../reports/testing/evidence/2026-12-16-p07-l1-07-hide/)，每组 4 张：1 六级位三张专属牌、2 战前屏起手「没有」、3 整包后「生效」、4 战斗停在 1.5 秒的战记「抵消 11 点生命」。

## 未覆盖 / 交检验线

- 藏身牌面图标还是空圆（同 L1-04 两牌在本基线上的样子；#1545 给了谈判、讨个价图标，藏身要另配）。
- 战前屏只写一行字，没在棋盘上标出哪块 2×2；要不要标、提醒色与淡字的对比，请 Codex 定。
- 多人 / 真机、存读档中途整包后的显示：待统一验证。读档本身沿用 L1-04 选择账，开战时现判，不存额外状态。
- 合流：L1-06 在 A2 之后分批合流时取 `2b54fb293`、`cc9a8c266`（`prebattle_screen.gd`、`run_state.gd`、`damage_resolver.gd`、`battle_narrator.gd` 为小段增量）。
