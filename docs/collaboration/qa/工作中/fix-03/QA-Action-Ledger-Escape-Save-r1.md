# QA-Action-Ledger · L1-16 脱身保存与同号请求 · r1 · fix-03

- 任务：[QA-Action-Ledger#escape-13dd](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Action-Ledger.md#escape-13dd) 及「原池复现、换手复测与付费脱身」一节的 L1-16 项：免费与付费脱身写失败仍报成功；同号换动作、页版本、遭遇号错误成功。pool-order 与 #1653/#1663 换手属 fix-01，不碰。
- 线程：fix-03（修复线三）· 会话 1da835e7 · 认领 2026-12-16T21:27Z
- 基线：L1-16 `6914315e6` → 唯一分支 `fix/QA-Action-Ledger-Escape-Save-r1` → PR 目标 `collab/p07-l1-16-encounter-actions-r1`
- 写入范围：`core/run/game_flow.gd` 脱身保存分支、`core/run/p07/p07_encounter_actions.gd` 旧请求分支（必要时次数账的核对入口）、对应测试与本单证据。不改脱身概率、价格和玩家文字。
- 状态：已交付待复验。代码 `aaf806e5a`，简报 推进/2026-12-16-claude-QA-Action-Ledger-Escape-Save.md，证据 docs/reports/testing/evidence/2026-12-16-qa-escape-save-fix/。
- 下一交接点：写成功后才发回执、记战报、切页；写失败回滚待战、停留点、次数、版本与请求记录；同号重发只在完整请求相同时回放。
