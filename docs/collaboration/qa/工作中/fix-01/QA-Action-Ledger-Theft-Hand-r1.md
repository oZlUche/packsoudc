# QA-Action-Ledger（theft-hand）· r1 · fix-01 认领记录

- 任务与轮次：[QA-Action-Ledger#theft-hand](../../未解决区/QA-Action-Ledger.md#theft-hand)（L2-15 按手偷取同号换手误回放），r1。只做本节；同单其余各节（#1647 / #1642 / L1-16）不在范围内
- 线程与会话：fix-01（原修复线程「修复 P05 验收返修」）· 会话 cbc4581ed2d9。开发线二（claude-2）转交，二线不改这段
- 认领时间：2026-12-16T20:50Z
- 基线：L2-15 分支 `collab/p07-l2-15-theft-pool-r1` 头 `7cc5550f6`（#1653）→ 分支 `fix/QA-Action-Ledger-Theft-Hand` → PR 目标 `collab/p07-l2-15-theft-pool-r1`（勿合并）
- 写入范围：`core/run/faith/p07_theft_pool_hand.gd` 的 `request` 回放判定；`tests/run/test_p07_theft_pool_hand.gd` 第 81 行附近的预期与新增换手用例；本记录、简报与证据。不删重复选物负例，不动演练、窗口、成功率、取样和选物。
- 当前状态：修复代码 `b9e569ae1`，PR 进 `collab/p07-l2-15-theft-pool-r1`（勿合并），[修复简报](../../../推进/2026-12-16-claude-QA-Action-Ledger-Theft-Hand.md)。
- 下次交接点：检验线按原单四种情况复测（原样与读回）。
