# QA-Hunt-Split · 演练分标事件与实战分开（修复线）

- 来源：[QA-Hunt-Split](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Hunt-Split.md)「2026-12-16 · 分标与专拆的事件边界」，裁定 [acceptance#hunt-events](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#hunt-events)（main `7fee1063b`）。
- 分支：`fix/QA-Hunt-Split-practice`，从二线 `collab/p07-l2-01-hunt-split-r1` 当前头 `66dbc47e5`（代码 `5e1957b67`）切出，PR 回该分支。
- 实战那一侧（一线 `p07_hunt_run_split.gd` 等）另走 `fix/QA-Hunt-Split` 一支，见同名简报。
- 代码 + 测试：`cac530d2f`。
- 证据：[evidence/2026-12-16-qa-hunt-split-practice/](evidence/2026-12-16-qa-hunt-split-practice/)。

## 原因

演练 `P07HuntSplitEffect` 每一档都发一条 `key = "hunt_split"` 的明细，和一线实战 `P07HuntRunSplit` 第二档那条同名但字段不同。演练改拆时还发 `hunt_stage2`。

- 两边共用读取时，演练第一档的明细会被当成实战分标，进而算作到了第二档（掉落偏向、发现、计数）。
- 改拆报 `hunt_stage2`，等于说副目标到了第二档。副目标其实只到第一档。

## 改动

- `core/run/faith/p07_hunt_split_effect.gd`：
  - 明细键改为演练自己的 `hunt_split_practice`（开战那条随之为 `hunt_split_practice_plan`）。对照表、`_sig` 按前缀排除，读法不变。
  - 改拆不再发 `hunt_stage2`。照原加深仍由共用规则记一次到档。
- `ui/game/p07_hunt_split_window.gd` 演练用语：
  - 没少：「（本档未削减）」/ " (No reduction this stage.)"（裁定原文）。
  - 护甲本来就是 0：沿用已定空甲句「（护甲已空，本档未削减）」/ " (Armor depleted. No armor removed this stage.)"。
  - 发现：「本次演练满足发现条件：第 %d 点真的削弱了%s」；没削弱：「第二档改拆%s，本档未削减：不满足发现条件」。**这两句的其余部分和英文是草稿，请 Codex 定。**
- 测试与工具同步空甲那一句：`tests/ui/test_p07_hunt_split.gd`、`tools/p07/p07_hunt_split.gd` 的 a1_bare 一步改认空甲句。

## 测试

新测 `tests/run/test_qa_hunt_split_practice.gd`，6 组真打的演练（护甲、恢复、攻击节奏各种先后，含没到第二档的一场），逐场检查：

- 战记里没有实战分标键 `hunt_split`。
- 每档一条演练明细。
- 改拆时没有 `hunt_stage2`；照原加深记一次；没到第二档不记。
- 把本方机制次数（和 `battle_summary` 同口径）交给狩猎三阶的掉落偏向：改拆、没到第二档都不偏。
- 对照表每档的目标、前后值、原因都在。

| 情况 | 结果 |
|---|---|
| 修复前（演练效果还原） | 17 / 37 失败（[before_fix.txt](evidence/2026-12-16-qa-hunt-split-practice/before_fix.txt)） |
| 修复后：`tests/run_tests.gd -- hunt_split`（二线核心、界面 + 新测） | 892 条通过（[suites_after.txt](evidence/2026-12-16-qa-hunt-split-practice/suites_after.txt)） |
| 演练重放 `--replay` 中英 | 15 步 0 不符，物品编号、全局随机、user:// 不变（[replay_zh.txt](evidence/2026-12-16-qa-hunt-split-practice/replay_zh.txt)、[replay_en.txt](evidence/2026-12-16-qa-hunt-split-practice/replay_en.txt)） |

`tools/check_scripts.gd` 无解析错误，`tools/warnings.sh` 除基线 `bake.gd` 外 0 条，字表无缺字。

## 未做（待统一验证）

- 没跑全量；中英三档截图没重出。
- 「减速与易伤可写实际增加层数，已有层数另列前后值」是「可写」，本次没改。
- 同场重复收件、回放、非本方、开战前无效、中途失效这些实战一侧的边界，在 `fix/QA-Hunt-Split` 那一支核。
