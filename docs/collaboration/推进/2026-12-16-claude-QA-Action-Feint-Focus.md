# QA-Action-Feint r1 · L2-13 演练窗行动键键盘可达（fix-06）

2026-12-16 · [原单](../qa/未解决区/QA-Action-Feint.md) · [认领记录](../qa/工作中/fix-06/QA-Action-Feint-Focus-r1.md) · 基线 #1642 `164e27536` → `fix/QA-Action-Feint-Focus-r1` → `collab/p07-l2-13-action-choice-r1`

## 原因

演练窗所有签由 `StoneChip.make` 生成，默认 `FOCUS_NONE`、焦点样式为空，因此行动键（含佯退）Tab 不可达。窗口 `_refresh` 已有重建后恢复焦点的逻辑，但签拿不到焦点，从未生效。

## 改动（代码 `d48243261`）

- `ui/widgets/stone_chip.gd`：加 `focus_ring(ring)` / `has_focus_ring()`，与 #1597 `e80145177` 同一段（同 #1558/#1571/#1574/#1577），默认关，别处石签不变。
- `ui/game/p07_action_choice_window.gd` `_chip`：可按的签 `focus_ring(GOLD)`；置灰的签不拿焦点，Tab 可达集合 = 可提交动作。
- 不改动作资格、文字、快捷键（与改星窗一致：Tab + 回车/空格）。

## 自测

- 新增 `tests/ui/test_qa_action_feint_focus_ui.gd` 33 项，中英 × 小大号：初到全部签可聚焦 ⇔ 可按；失手路线开战与假退可 Tab 到；Tab 12 次不选不发、演练状态不变；假退上回车 = 选中出确认栏、未发出，重建后焦点仍在假退。
- `HOME=TMPDIR=/tmp/gff bash tools/test.sh --related qa_action_feint_focus action_choice`：4 套件 2380 项，EXIT 0，SCRIPT ERROR 0（[输出](../../reports/testing/evidence/2026-12-16-qa-action-feint-focus/tests_after.txt)）。
- 变异（[输出](../../reports/testing/evidence/2026-12-16-qa-action-feint-focus/mutations.txt)）：去掉窗口一行 16/33 失败；置灰签也给焦点 12/33 失败。
- `bash tools/warnings.sh`：共 3 条，均为基线 `tools/field_kit/bake.gd`，无新增。

## 未测 · 待统一验证

真实键盘事件与实机、正式地图入口、取帧截图、全量 --full；合流时 `stone_chip.gd` 与其他修复分支同一段，应无冲突（内容相同）。
