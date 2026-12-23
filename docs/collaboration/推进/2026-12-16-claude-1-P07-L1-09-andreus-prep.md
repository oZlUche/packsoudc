# P07-L1-09 r1 · A1：安德烈乌斯【先手准备】保住先手（claude-1 简报）

- 卡：[P07-L1-09](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/P07-L1-09.md) A1；规则按[开场裁定](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#opener-rules)第 3、4、8 条与[对敌命中裁定](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#hunt-route-target)。
- 分支：`collab/p07-l1-09-andreus-feint-run-r1`（基线 L1-06 固定代码 `3c2bc9731`），认领 `e32cf5d5d`，PR [#1580](https://github.com/oZlUche/packsoudc/pull/1580) → `collab/p07-l1-06-pantheon-play-r1`，候选，勿合并。
- 引入：`850be1ed4` 按代码 SHA 取 #1548 `010b3c92c` 的 `core/run/faith/p07_andreus_opener{,_effect,_practice}.gd` 与 `tests/run/test_p07_andreus_opener.gd`（与 L1-08 `b9e149256`、#1551 `179c4029d` 同一份）。
- **A1 可测 SHA = `d70212308`**；截图工具与证据 `2515c3375`。

## 入口

出发页点「无信者」→ 安德烈乌斯出征 → 6 / 12 / 18 / 24 / 30 级正常质变位：原通用回退 + **先手准备**、谈判、讨个价（一位一张）→ 拿到以后每一场战斗都带着：开打起到第一次实际失去生命前，前三次自主武器命中对手依次多 3、6、9。

## 接到真实战斗的地方

| 项 | 落点 |
|---|---|
| 规则 | 全用 L2-03 的 `P07AndreusOpenerEffect`（先手段），不另写判定 |
| 编进玩家 | `RunState.compile_player` 编完玩家后追加 `P07AndreusFeintRun.rule(run)`（`P07AndreusOpenerEffect.rule_for(true, 0, 0)`）；没拿、改信 = 不挂 |
| 选牌 | `P07FaithlessRun.WIRED` 加 `01P1`；牌名「先手准备 / First Strike」，说明照裁定第 8 条短句 |
| 战记 | `core/battle/faith/p07_andreus_feint_run_text.gd`（战斗层只认载荷字符串）：每次加值一句「先手准备：制式短剑第 3 次命中多 9。」；中断写原因和失去的生命（受到攻击 / 持续伤害 / 付出生命 / 其他）；三次加完写「用完」；加了值的那一下被挡下写「退回一次」。开场那条不写 |
| 存读 | 牌在 `P07FaithlessRun` 的选择账里，随局存读；每场重新编，不另存 |

## 正式路线（`tests/ui/test_p07_andreus_feint_run_flow.gd`，43 条）

种子 38、出生点 7、出发页点「无信者」，6 级位拿先手准备。

| 场 | 结果 |
|---|---|
| `frame_prep`：存档读回后在 26（狂战士）开战，原配三件武器（测试控制：生命上限 10000） | 编出来的玩家只多一条开场规则；匕首 0.6 秒 +3，两把短剑 1.0 秒 +6、+9，狂战士 1.2 秒第一击之前三次加完（用完）；每一下原始伤害只多那一笔，都是同一时刻那件对对手的伤害；战记每次一句 + 用完一句 |
| `frame_interrupt`：只留一把短剑，不抬生命 | 1.0 秒 +3；1.2 秒狂战士弯刀实扣 11 即中断（用 1、余 2 作废），战记「先手准备中断：受到攻击，失去 11 生命。」；之后短剑照打，掉血后药用上、生命回升，不重开、不再加 |
| `frame_without` | 拿谈判不拿先手：没有开场规则，26 那一场一条开场记录都没有；拿了先手后改信：暂停，不编进玩家 |

L1-04 选牌测试期望由两张改为三张（先手准备、谈判、讨个价；30 级才拿完），坏档读回里「没接进实局的牌」改用 01P3。

## 自测

| 命令（Godot 4.7.1，`--headless --path . --script res://tests/run_tests.gd -- …`） | 结果 |
|---|---|
| `/test_p07_andreus_feint_run_flow` | 43 通过，退出 0 |
| `/test_p07_andreus_feint_run_flow /test_p07_faithless /test_p07_andreus_opener /test_p07_pantheon_play /test_battle_narrator /test_layering` | 1016 / 10 套件通过（交件前），退出 0 |
| `tools/warnings.sh` | 共 3 条（`tools/field_kit/bake.gd` 旧的），本段 0 |
| 新增 .gd 的汉字都在 `assets/fonts/charset.txt` | 是（注释里没用「佯」） |
| `tools/test.sh --full`（`2515c3375`，独立工作区） | 67294 条 / 484 套件通过，SCRIPT ERROR 0，1618 s；退出 1 只来自基线：5 条独占窗口 ERROR（#1395）+ 3 条 `bake.gd` 警告 |

截图（`tools/p07/p07_andreus_feint_run_shot.gd`，中英 × 小中大，960 宽）：[evidence/2026-12-16-p07-l1-09-prep](../../reports/testing/evidence/2026-12-16-p07-l1-09-prep/)，每组 3 张：1 六级位三张专属牌、2 原配 1.05 秒战记「第 3 次命中多 9」「用完」、3 只留短剑 1.25 秒战记「中断：受到攻击，失去 11 生命」。

## 未覆盖 / 交检验线

- 全挡、同刻两击之间插入的自主命中、付生命、持续伤、反应伤、调用 / 追加 / 反击不计次：正式路线没有自然出现，规则层由二线 `test_p07_andreus_opener`（188 条）覆盖；实局构造样本待统一验证。
- 自伤组合（同一件同次出手先打自己）按卡要求以 [QA-Faithless-Choice](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Faithless-Choice.md) 已核版本为准：本卡用的是 `010b3c92c` 原版，修复线 #1562 `9ab035fd6` 尚未复测，未引入。
- 战前屏没有先手提示（A1 只要求战斗里生效与战记）；是否要提示交 Codex。
- 与 L1-07（01P3）、L1-08（01P4、01S1）合流时 `WIRED` 应为 `["01P1", "01P2", "01P3", "01P4", "01S1", "01S2"]`；L1-08 的抢先规则在开战钩子里另挂一条（不开先手），与本卡编进玩家的先手规则各管各的。

## 下一段

A2 佯退：放弃偷袭、扣住一件定时武器到敌人首次直接攻击结算后或第 3 秒。正式名「佯退」的「佯」字不在字体子集里（裁定第 7 条允许缺字期间暂写「假退」），A2 的玩家可见字先按裁定暂写，补字交字体那边。
