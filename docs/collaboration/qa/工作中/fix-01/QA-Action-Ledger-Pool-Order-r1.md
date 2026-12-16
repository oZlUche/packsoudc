# QA-Action-Ledger（pool-order）· r1 · fix-01 认领记录

- 任务与轮次：[QA-Action-Ledger#pool-order](../../未解决区/QA-Action-Ledger.md#pool-order)（L2-15 原池：胜利结算顺序被按编号重排；混批同号进暂停后丢身份），r1。只做本节的 L2-15 部分；同节 L1-16 付费溜走写失败、同单其余各节不在范围内
- 线程与会话：fix-01（原修复线程「修复 P05 验收返修」）· 会话 cbc4581ed2d9
- 认领时间：2026-12-16T21:40Z
- 基线：L2-15 分支 `collab/p07-l2-15-theft-pool-r1` 头 `7cc5550f6`（#1653）→ 分支 `fix/QA-Action-Ledger-Pool-Order` → PR 目标 `collab/p07-l2-15-theft-pool-r1`（勿合并）
- 写入范围：`core/run/faith/p07_theft_pool.gd` 的 `lock`（原批次顺序、按完整身份建抽取表）与文件头说明；`tests/run/test_p07_theft_pool.gd` 新增原序与混批同号用例；本记录、简报与证据。不动抽取规则（同编号以外的抽取结果不变）、选物、成功率、演练与窗口。
- 当前状态：修复代码 `e35933e4c`，PR 进 `collab/p07-l2-15-theft-pool-r1`（勿合并），[修复简报](../../../推进/2026-12-16-claude-QA-Action-Ledger-Pool-Order.md)。
- 下次交接点：检验线按原单复测 14、12、11 取 11 与 A#11、B#11 暂停（原样与读回）。
