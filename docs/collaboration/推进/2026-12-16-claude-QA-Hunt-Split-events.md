# QA-Hunt-Split · 实战分标第二档的记录、战记与掉落（修复线）

- 来源：[QA-Hunt-Split](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Hunt-Split.md)「2026-12-16 · 分标与专拆的事件边界」，裁定 [acceptance#hunt-events](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#hunt-events)（main `7fee1063b`）。
- 分支：`fix/QA-Hunt-Split-events`，接在 `fix/QA-Hunt-Split`（#1536，空甲显示）当前头 `c5452171a` 之后，PR 回 `fix/QA-Hunt-Split`，和空甲那一轮分开核。
- 演练一侧另走 `fix/QA-Hunt-Split-practice`（#1542，二线分支），见同名简报。
- 代码 + 测试：`f6d1c5fc3`；确认那句 `db7fd6b7e`（一线请修复线代做）。
- 证据：[evidence/2026-12-16-qa-hunt-split-events/](evidence/2026-12-16-qa-hunt-split-events/)。

## 对照裁定表（实战现状）

| 本场情况 | 记录与计数 | 偏向与发现 | 结论 |
|---|---|---|---|
| 未到第二档 | 第一档记录照旧 | 不偏、不记发现 | 原样符合 |
| 专拆，或开战前分标没成 | `hunt_stage2` 一次 | 胜利偏一份 | 原样符合 |
| 第二档改拆副目标 | 只发 `hunt_split`（`kind=replace`） | 偏一份；副目标实扣为正才记发现 | 发现原先只认整数值，**改为认 `exact`** |
| 第二档前副目标失效 | `hunt_stage2` + `hunt_split`（`kind=original`） | 偏向判「大于 0」，只偏一份；不记发现 | 原样符合 |

其余边界原样符合，代码未动：

- 本方：`battle_summary` 与 `receive` 都只收 side 0。
- 同一结果再交：`receive` 按战斗键去重。
- 回放、预览：没有战斗键，不收。

## 改动

- `core/battle/faith/hunt_dismantle.gd` `split_text`，按本场实际写：
  - 改拆：「第二档改拆攻击节奏，攻击速度 −9%。主目标护甲已空，第一档未削减。」/ "Stage 2 switched to attack tempo. Attack speed −9%. Armor was already depleted at stage 1."
  - 主目标拆到了：「主目标第一档：护甲 −7。」。旧载荷没拆到又没有空甲标记：「主目标第一档未削减。」
  - 回退：「副目标恢复已失效，第二档继续拆护甲，护甲 −10。」/ "The second target (recovery) is gone. Stage 2 stays on Armor. Armor −10."
- `core/run/p07/p07_hunt_run.gd` `receive`：改拆后副目标实扣为正才记发现，不足 1 点的残甲按 `exact` 也算。
- 确认后那句照裁定定稿：「本场已选【攻击节奏】为副目标，开战时锁定。」/ "Second target for this battle: Attack tempo. Locked when battle starts."
  - 新增 `P07HuntRun.set_line`，目标名随选择替换，英文首字母大写；`ui/game/p07_hunt_run_pick.gd` 的 HuntSet 改用它。
  - 一线已交件不再动 L1-03，请修复线代做。

**请 Codex 定**：

- 中文实际值沿用第一档线索的「攻击速度 −9%」，没照例句写「攻速」。
- 主目标空甲句与英文改拆照裁定原文；其余几句（主目标拆到 / 未削减、回退中英）是草稿。

## 测试

已有断言同步 7 处：`test_p07_hunt_run` 1 处，`test_qa_hunt_split` 5 处，`test_p07_hunt_run_flow` 确认那句 1 处。

新测 `tests/run/test_qa_hunt_split_events.gd`：

- 战记中英：改拆、回退、回退空甲（英文句号不重叠）。
- 发现：零变化、残甲 0.4、实扣 2、回退、非本方，各交两次。
- 三阶掉落：专拆、改拆两场真打，回退两条记录、只到第一档、什么都没到；每种只偏一份或不偏。
- 确认那句：中英各两个目标。

| 情况 | 结果 |
|---|---|
| `tests/run_tests.gd -- hunt`（9 套件） | 2647 条通过（[suites_after.txt](evidence/2026-12-16-qa-hunt-split-events/suites_after.txt)） |
| 反证：发现只认整数值 | 1 条失败，残甲 0.4（[mutation_discovery_int_only.txt](evidence/2026-12-16-qa-hunt-split-events/mutation_discovery_int_only.txt)） |
| 反证：战记还原为上一版 | 6 条失败（[mutation_old_split_text.txt](evidence/2026-12-16-qa-hunt-split-events/mutation_old_split_text.txt)） |

| 一线截图工具 `tools/p07/p07_hunt_run_shot.gd` 中英大字重跑 | 退出 0；第 6 张确认那句、第 7 张分标战记都是新字（[中 6](evidence/2026-12-16-qa-hunt-split-events/zh_large_6_set.jpg)、[中 7](evidence/2026-12-16-qa-hunt-split-events/zh_large_7_split_log.jpg)、[英 6](evidence/2026-12-16-qa-hunt-split-events/en_large_6_set.jpg)、[英 7](evidence/2026-12-16-qa-hunt-split-events/en_large_7_split_log.jpg)，缩到 960 宽） |

`tools/check_scripts.gd` 无解析错误，`tools/warnings.sh` 除基线 `bake.gd` 外 0 条，字表无缺字。

## 未做（待统一验证）

- 没跑全量；截图只重跑了中英大字，小、中两档没出。
- 掉落只核了偏向加多少，没核整场掉落件数；件数逻辑没动。
