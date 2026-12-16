# QA-Transfer-Preview · r1 · fix-01 认领记录

- 任务与轮次：[QA-Transfer-Preview](../../未解决区/QA-Transfer-Preview.md)（英文大号转移预览键下沿裁字，P3），r1
- 线程与会话：fix-01（原修复线程「修复 P05 验收返修」）· 会话 cbc4581ed2d9
- 认领时间：2026-12-16T19:05Z
- 基线：P05-7 候选分支 `fix/p05-7-final-r1` 头 `97235f879`（代码 `a6bc6caf0`）→ 分支 `fix/QA-Transfer-Preview` → PR 目标 `fix/p05-7-final-r1`（勿合并）
- 写入范围：`ui/game/transfer_box.gd` 预览阶段的键行留白与滚动；`tests/ui/test_p05_transfer_ui.gd` 可视区用例；本记录、简报与证据。不动报价、成交、费用文字。
- 当前状态：Codex 采用 A；已并入 P05-7 候选，新被测代码 `50e48a7f6`（`c0d4e5ade` 摘自 #1650 `9f9d5dcab`，`5df5a7d79` 补「玩家滚过不抢回」）。[修复简报](../../../推进/2026-12-16-claude-QA-Transfer-Preview.md) §7。
- 下次交接点：检验线按 [preview-choice](../../未解决区/QA-Transfer-Preview.md#preview-choice) 在新候选上核六档、向上看完整变化、焦点返回、取消与最终确认。
- 12-16 续：检验线在 `50e48a7f6` 上裁字通过，留「取消返回焦点」P3。修在分支 `fix/QA-Transfer-Preview-Focus`（代码 `e0eb4460c`，PR 目标 `fix/p05-7-final-r1`，勿合并，**未并入候选**）。[焦点修复简报](../../../推进/2026-12-16-claude-QA-Transfer-Preview-Focus.md)。
