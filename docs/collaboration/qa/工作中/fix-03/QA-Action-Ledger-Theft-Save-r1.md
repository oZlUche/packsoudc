# QA-Action-Ledger · L1-17 偷取写档、整理页续玩与换手 · r1 · fix-03

- 任务：[QA-Action-Ledger#settlement-17](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Action-Ledger.md#settlement-17)「L1-17 A2 存读返修，优先处理」三项：偷取 / 查空 / 选物写失败仍报成功；选物后存读回到战前而非整理页；手序文件缺 #1663 换手判断。
- 线程：fix-03（修复线三）· 会话 56fe325c · 认领 2026-12-16T22:26Z
- 基线：L1-17 `1859e47f1` → 唯一分支 `fix/QA-Action-Ledger-Theft-Save-r1` → PR 目标 `collab/p07-l1-17-theft-settlement-r1`
- 写入范围：`core/run/game_flow.gd` 的 steal / steal_pick 保存与整理页续玩、`core/run/faith/p07_theft_pool_hand.gd` 换手判断（照 #1663 b9e569ae1）、对应测试与证据。不改偷取概率、原池规则与玩家文字。
- 状态：已交付待复验。代码 `aabc626af` + `4b8ef2508`，界面测试 `7749676bf`，简报 推进/2026-12-16-claude-QA-Action-Ledger-Theft-Save.md，证据 docs/reports/testing/evidence/2026-12-16-qa-theft-save-fix/。
- 下一交接点：写失败完整回滚可重试；选物后存读回到整理页，收取 / 弃置完成时落盘；同号异手拒绝。
