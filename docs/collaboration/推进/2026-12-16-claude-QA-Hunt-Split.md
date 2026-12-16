# QA-Hunt-Split · 护甲已空时拆解战记不写「护甲 −0」（修复线）

- 来源：[QA-Hunt-Split](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Hunt-Split.md) 「已核实的显示问题」（main `0d423febc` 收录），裁定 [acceptance#hunt-split](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#hunt-split)。
- 分支：`fix/QA-Hunt-Split`，从一线 `collab/p07-l1-03-hunt-run-r1` 当前头 `4075f86cc`（记录点名 `19a278d8d`，第二段已在其上）切出，PR 回该分支。不改一线开发分支本身。
- 代码 + 测试：第一轮 `28b94f6f4`；第二轮（按 Codex [#1537](https://github.com/oZlUche/packsoudc/pull/1537) 裁定）`86bbe9fc7`，见文末「第二轮」。第一轮里「残甲 0.4 写已空」「旧线索护甲 0 按已空写」两处已被第二轮取代。
- 证据：[evidence/2026-12-16-qa-hunt-split/](evidence/2026-12-16-qa-hunt-split/)。
- 同一记录里「同路径待核」各条归检验线：
  - #1532 `plan` 主标空、副标非空，二线已在 #1532 自己改（`5e1957b67`）。
  - 恢复、攻速按请求量记。
  - 资源清理日志。

## 原因

`HuntDismantle._land` 量的是「落下这一截前后护甲之差」。对手护甲已经打空时，这个差是 0。`clue_text`、`split_text` 用同一个模板「护甲 −%d」，于是写成「护甲 −0」，看起来像拆掉了一点。分标那一句里主目标停在第一档的那一截，也是同样写法。

## 改动

- `core/battle/faith/hunt_dismantle.gd`：
  - `_land` 在护甲那一支记下落下那一刻的护甲按显示取整是否为 0（`armor_was_empty`）。
  - `_reach` 存 `empty1/2`，第一档线索载荷加 `empty`。
  - `_amount(m, v, empty)`：护甲已空时写「护甲已空，本档未削减」，否则照写「护甲 −N」。
  - 没有 `empty` 的旧线索（修复前存进本局的）按护甲 0 = 已空写。
- `core/run/p07/p07_hunt_run_split.gd`：分标那一句载荷加 `main_empty`（主目标第一档）和 `empty`（这一档落下的目标）。
- 零值照记（`value` 仍是 0），其余可拆目标、第一档线索、单位分开写，都不变。

文案：中文照记录原话。英文「Armor already empty, none taken this stage」是草稿，请 Codex 定。

## 测试

原文案断言同步：`tests/run/test_p07_hunt_run.gd` 两处，改为「拆解第一档：护甲已空，本档未削减。对手还有恢复、攻击节奏可拆」和分标那一句。

新测 `tests/run/test_qa_hunt_split.gd`：

- **`run_armor_cases`**：护甲上限 100，第一档拆 10%，直接调用 `_land`。

  | 当前护甲 | 拆掉 | 拆后剩 | 战记 |
  |---|---|---|---|
  | 满甲 100 | 10 | 90 | 「护甲 −10」 |
  | 少量甲 3 | 3 | 0 | 「护甲 −3」 |
  | 空甲 0 | 0 | — | 「护甲已空，本档未削减」 |
  | 残甲 0.4（显示为 0） | 0 | — | 「护甲已空，本档未削减」 |

  另测：英文；旧线索有无数值；攻击节奏照旧；分标主目标、副目标哪边已空；分标旧载荷。
- **`run_armor_battles`**：
  - 护甲上限 100 的实战：线索值 0、标已空，战记里出现新句子。
  - 第一档之前有若干下被护甲整个吃掉，这些吸收的伤害没有算进拆解。
  - 护甲上限 100000：10 秒内不到第一档。
  - 分标那场：主目标 `main_value` 0、`main_empty` true。

## 结果

| 情况 | 结果 |
|---|---|
| 修复后：`tests/run_tests.gd -- hunt`（8 套件，含一线 run 与 UI 流程） | 2617 条通过（[suites_after.txt](evidence/2026-12-16-qa-hunt-split/suites_after.txt)） |
| 反证：只去掉改写那一句（标记照记） | 9 条失败（[mutation_text_off.txt](evidence/2026-12-16-qa-hunt-split/mutation_text_off.txt)） |
| 反证：标记永远不设 | 10 条失败（[mutation_flag_off.txt](evidence/2026-12-16-qa-hunt-split/mutation_flag_off.txt)） |

`tools/check_scripts.gd` 无解析错误。`tools/warnings.sh` 除基线 `bake.gd` 外 0 条。字表无缺字。

## 请 Codex 定 / 发现

- **英文**：草稿「Armor already empty, none taken this stage」。
- **纯护甲池对手的护甲第一档在实战里总是 0**（[probe_armor_points.txt](evidence/2026-12-16-qa-hunt-split/probe_armor_points.txt)）。拆解只在命中真伤到血时攒点（`DAMAGE.amount > 0`）。护甲没打空之前，命中全被护甲吃掉，一点不攒。所以第一档落下时护甲必然已空，「护甲」这个标记第一档拆不到东西。只有护甲会回填的对手例外。
  - 一线的简报已经报过「护甲第一档常为 −0」。
  - 这次只改了显示，没改攒点或拆解规则。要不要改，请 Codex 定。
- 「非空但取整为 0」只在护甲上限不足 5 时可能出现：护甲没空，但这一截不到 0.5。这时仍写「护甲 −0」。现有数据里没核到这种对手，未另拟文案。

## 未做（待统一验证）

- 没跑全量。
- 一线的中英三档截图没重出，旧图里仍是「护甲 −0」。图形工具 `tools/p07/p07_hunt_run_shot.gd` 没改，重跑即为新字。

## 第二轮（Codex #1537 裁定，main `8bdc89f76`）

裁定要点：攒点规则不改；空甲英文定为 "Armor depleted. No armor removed this stage."；显示取整为 0 不算已空；没有可靠空甲标记的旧记录写「本档未削减护甲」；真拆到的小数按精度写；首档、分标两处都核；神坛说明去掉「一半第一档」，写明按层折算和实际效果，不改战斗参数。

改动（代码 + 测试 `86bbe9fc7`）：

- `core/battle/faith/hunt_dismantle.gd`：
  - 空甲改按定点值判定：落下那一刻护甲 `<= 0` 才算已空（不再按显示取整）。
  - 另记这一截按定点精度拆掉多少（`armor_exact`），线索载荷加 `exact`。
  - `_amount`：已空写「护甲已空，本档未削减」；拆到不足 1 点写「护甲 −0.4」；没拆到又没有空甲标记（旧线索）写「本档未削减护甲」。英文整句自带句号，套进模板前去掉，避免标点重叠。
  - 新增 `layers_for(axis, 成数)` / `step_of(axis)`，`_more_stacks` 改用 `layers_for`（算法不变）。
- `core/run/p07/p07_hunt_run_split.gd`：分标载荷加 `main_exact`、`exact`。
- `core/run/faith/perks/hunt_dismantle_perk.gd` + `core/text/ui_text.gd`：神坛三句说明。
  - 总说明：「到 %d 点拆到第一档」（去掉「一半第一档」）。
  - 第一档：「拆解到 3 点：标记的那项削弱 10%（攻击节奏按每层 3% 折成 3 层，实际 −9%；暴露：受到的伤害 +5%）」。
  - 第二档：「拆解到 6 点：第二档，总计削弱 20%（攻击节奏折成 7 层，实际共 −21%；暴露 10%）」。
  - 层数与幅度由 `layers_for` 算出，和实战落层同一个函数；战斗参数（10/20/5/10、3/6 点）不动。
  - 这三句的中文措辞和英文都是草稿，请 Codex 定。

| 当前护甲（上限 100，拆 10%） | 拆掉 | 战记 |
|---|---|---|
| 满甲 100 | 10 | 「护甲 −10」 |
| 少量甲 3 | 3 | 「护甲 −3」 |
| 空甲 0 | 0 | 「护甲已空，本档未削减」 / "Armor depleted. No armor removed this stage." |
| 残甲 0.4（显示为 0，未空） | 0.4 | 「护甲 −0.4」 |
| 旧线索，护甲 0、无空甲标记 | — | 「本档未削减护甲」 / "No armor removed this stage." |

结果：

| 情况 | 结果 |
|---|---|
| `tests/run_tests.gd -- hunt`（8 套件） | 2629 条通过（[suites_after_r2.txt](evidence/2026-12-16-qa-hunt-split/suites_after_r2.txt)） |
| 反证：空甲按显示取整判 | 2 条失败（残甲 0.4，[mutation_r2_rounded_empty.txt](evidence/2026-12-16-qa-hunt-split/mutation_r2_rounded_empty.txt)） |
| 反证：旧线索护甲 0 当已空 | 2 条失败（中英旧线索，[mutation_r2_old_as_empty.txt](evidence/2026-12-16-qa-hunt-split/mutation_r2_old_as_empty.txt)） |
| 反证：神坛写名义 10% / 20%，不写折层结果 | 4 条失败（中英两档，[mutation_r2_altar_nominal.txt](evidence/2026-12-16-qa-hunt-split/mutation_r2_altar_nominal.txt)） |

`tools/check_scripts.gd` 无解析错误，`tools/warnings.sh` 除基线 `bake.gd` 外 0 条，字表无缺字。

第二轮仍未做（待统一验证）：没跑全量；一线中英三档截图没重出。

第二档复核：总计 20% → 7 层 = 实际 −21%，比第一档多 4 层（`run_altar_text` 断言实战第一档线索 9、第二档轴层合计 −7）。

同一记录里另几条没接，记录原文都是「请核实 / 核对」，归检验线：

- 提交时副标不在选项会回填首项（`p07_hunt_run.gd` L212-231）：先由检验线核实能否静默改选。确认是缺陷再回修复线；这段代码也是一线 L1-03 正在改的地方，届时与一线对齐。
- 处刑者战记图上的交易提示残留：先由检验线区分是工具残留还是玩家可见。
- 恢复、减速触顶时的前后值与发现事实：检验线核对。

