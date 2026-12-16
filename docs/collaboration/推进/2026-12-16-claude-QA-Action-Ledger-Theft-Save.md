# QA-Action-Ledger#settlement-17 · L1-17 偷取写档、整理页续玩与换手（fix-03 r1）

- 来源：[QA-Action-Ledger#settlement-17](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Action-Ledger.md#settlement-17)「L1-17 A2 存读返修，优先处理」。
- 基线 L1-17 `1859e47f1`；分支 `fix/QA-Action-Ledger-Theft-Save-r1` → `collab/p07-l1-17-theft-settlement-r1`。认领 `dccc12a7e`；换手 `4b8ef2508`（照搬 #1663 `b9e569ae1`）；代码 `aabc626af`；界面测试 `7749676bf`。

## 原因

1. `GameFlow.steal` / `steal_pick` 先改局内状态（次数账扣次、原池锁定与记手、查空记住、选物进整理与战利品），再调 `save()` 不看返回值。
2. `_flush` 里「待战」排在「待取战利品」前面：选物后存读，偷来那件还在整理，先回了战前页。收取 / 弃置完了也不存档，最近的档仍是没整理。
3. L1-17 的 `p07_theft_pool_hand.gd` 没有 #1663 的换手判断。

## 改法

- `GameFlow._theft_snap/_theft_restore`：留底并放回次数账、偷取原池、技能次数、待战、待取战利品、战利品计数、来源记录。偷取 / 查空 / 选物写档失败时放回，偷取返回 `{ok: false, why: "save_failed"}`，选物返回 null，页面不动。
- `_flush`：偷来那件还在整理时先回整理页。`_after_loot`：偷来那件收取 / 弃置完了存档。
- 战前屏：偷取写失败时键重开、说明不改；选物写失败时那一块允许再选（`P07TheftSettlementPick.allow_retry`）。
- 换手：原样搬 `b9e569ae1`（代码与 `test_p07_theft_pool_hand` 用例）。
- 不改偷取概率、原池规则和玩家文字。L1-16 的脱身写档修在 #1673，两边合流时 `game_flow.gd` 各改一段、不重叠。

## 验证

- `tests/run/test_qa_theft_save.gd` 41：偷取、查空、选物三路写失败整份放回、不扣次、撤去后原样再按同一手同一件；选物后继续回整理页，收取 / 弃置后再继续回战前页、不再待取。
- `tests/ui/test_qa_theft_save_ui.gd` 14：战前屏偷取与选物写失败可再按，撤去后照常。
- 其余套件与 9 个变异见证据。警告只剩基线。

## 待 Codex 定

写档失败时给不给玩家提示、措辞（同 #1673），本单没加文字。

证据：`docs/reports/testing/evidence/2026-12-16-qa-theft-save-fix/`。
