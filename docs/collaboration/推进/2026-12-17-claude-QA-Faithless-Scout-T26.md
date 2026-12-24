# QA-Faithless-Scout T26 r1 · 首动说明区分预计与实际（fix-06）· Codex 定 A（clock-26）

2026-12-17 · [检验报告](../../reports/testing/2026-12-17-qa-keys-clock.md) · [认领记录](../qa/工作中/fix-06/QA-Faithless-Scout-T26-r1.md) · 基线 #1758 `0c65ed3bd` → `fix/QA-Faithless-Scout-T26-r1` → `collab/p07-t26-initiative-trial-r1`

## 原因

`ui/game/p07_trial_initiative_window.gd` `first_line` 用 `P07TrialInitiative.column` 的 `me_at` / `foe_at` / `lead`，三者都来自 `numbers()` 的**预计**时刻（`foe_at` = 敌方首动时刻表，与事件种类无关）。`SC_DOT` 场景里敌方 1.2 秒那一条是 `F_DOT`（只受持续伤害），模块不记为敌方出手（`first_foe` 仍为 -1，2.4 秒自主命中拿到乘机 +8），但摘要照写「首动：我 2.4 秒 · 敌 1.2 秒（敌早 1.2 秒）」，把预计说成已发生。数值本身没错；同一来源的 `r_diff`「首动差多 %s 秒」与提示 `h_who`「敌方首动 %s 秒」也是预计口径。

column 已有实际值：`first_me`（我方第一次自主出手）、`first_foe`（敌方第一次 F_HIT / F_UNDODGEABLE，没有 = -1）。

## 待 Codex 定：玩家可见措辞（未改代码）

**方案 A（建议）· 两行分开**，预计行常显，实际行在揭晓后跟着事件更新：
- 预计：「预计首动：我 2.4 秒 · 敌 1.2 秒（敌早 1.2 秒）」/ "Expected first acts: me 2.4 s · foe 1.2 s (foe 1.2 s earlier)"
- 实际（敌未自主出手）：「实际首动：我 2.4 秒 · 敌未自主出手（我先动）」/ "Actual first acts: me 2.4 s · foe has not acted (me first)"
- 实际（普通样本）：「实际首动：我 2.4 秒 · 敌 1.2 秒（敌早 1.2 秒）」；未揭晓到的一方写「未到」/ "not yet"。

**方案 B · 一行改口径**：只把现有一行按实际写，敌方没自主出手时写「敌 未自主出手」，括号按实际先后；预计时刻只留在提示里。

**方案 C · 只加限定词**：现有一行前缀改「预计首动」，不加实际行（最小改动，但仍不直接告诉玩家本次敌方没出手，靠事件行「只受持续伤害」自读）。

另请一并定：`r_diff`「首动差多」与提示 `h_who` 是否同样标「预计」（建议标，提示本来就是讲时刻表）。

定后实现：只改窗口文字与取值，不改模块判定；测试中英各一组（SC_DOT 不宣称敌先动、普通样本不变），截图工具同步。

## Codex 裁定与实现（代码 `f3a78ee36`）

[acceptance.md#clock-26](acceptance.md#clock-26)：采用 A。预计首动常显；实际首动只随已揭晓事件更新，未揭晓「未到」，全程未出手「未自主出手」，持续伤害不算出手，同刻写同刻；r_diff、h_who 标「预计」。仅改演练文字和取值，不改判定。

- `ui/game/p07_trial_initiative_window.gd`：`r_first` 前缀「预计首动」/"Expected first acts"；新增 `actual_line`（取 column 的 `first_me` / `first_foe`，括号写先后：两方都出手按时差或同刻；全部揭晓后一方未出手写「我先出手」/「敌人先出手」；有一方未到不写括号），右栏紧接预计行；`r_diff`「预计首动差多」、`h_who`「预计敌方首动」。新字均在字集内。

## 自测

- 新增 `tests/ui/test_qa_t26_actual_first_ui.gd` 20 项（中英各一组）：持续伤害样本只揭晓偷袭时两边「未到」；全部揭晓后 first_me 24、first_foe -1，实际行「我 2.4 秒 · 敌未自主出手（我先出手）」，不含「敌早 1.2 秒」；预计行照时刻表；普通样本实际「我 2.4 秒 · 敌 1.2 秒（敌早 1.2 秒）」；提示一和两栏对照标预计。
- `HOME=TMPDIR=/tmp/g26 bash tools/test.sh --related qa_t26_actual_first trial_initiative`：3 套件 378 项 EXIT 0（[输出](../../reports/testing/evidence/2026-12-17-qa-t26-actual-first/tests_after.txt)）；变异（实际行改用预计 foe_at）8/20 失败（[输出](../../reports/testing/evidence/2026-12-17-qa-t26-actual-first/mutation_planned_foe.txt)）。
- 回放工具 `godot --headless -s res://tools/p07/p07_trial_initiative.gd -- --replay --lang=zh|en`：各 19 步 0 不符，EXIT 0。
- `bash tools/warnings.sh`：共 3 条，均为基线 `tools/field_kit/bake.gd`。

## 未测 · 交检验线

中英窄版与三档字号取帧、普通与持续伤害对照截图、全量 --full。
