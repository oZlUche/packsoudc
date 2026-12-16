# QA-Transfer-Preview · r1 · fix-01 认领记录

- 任务与轮次：[QA-Transfer-Preview](../../未解决区/QA-Transfer-Preview.md)（英文大号转移预览键下沿裁字，P3），r1
- 线程与会话：fix-01（原修复线程「修复 P05 验收返修」）· 会话 cbc4581ed2d9
- 认领时间：2026-12-16T19:05Z
- 基线：P05-7 候选分支 `fix/p05-7-final-r1` 头 `97235f879`（代码 `a6bc6caf0`）→ 分支 `fix/QA-Transfer-Preview` → PR 目标 `fix/p05-7-final-r1`（勿合并）
- 写入范围：`ui/game/transfer_box.gd` 预览阶段的键行留白与滚动；`tests/ui/test_p05_transfer_ui.gd` 可视区用例；本记录、简报与证据。不动报价、成交、费用文字。
- 当前状态：修复代码 `9f9d5dcab` 已推送，PR 进 `fix/p05-7-final-r1`（勿合并），[修复简报](../../../推进/2026-12-16-claude-QA-Transfer-Preview.md)。还没并入候选 SHA；英文大号时预览变化行会滚出顶边，取舍已请 Codex 定（简报 §5）。
- 下次交接点：修复 PR 与自测。B9（[旧报价重交](../../未解决区/QA-Process-Coverage.md#b9-retry)）等主线裁定，裁定后与本项一起并入候选，只换一次候选 SHA。
