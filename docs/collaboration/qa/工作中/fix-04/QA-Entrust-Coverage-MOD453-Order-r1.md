# QA-Entrust-Coverage · MOD-453 同刻触发次序键复用（P2，接 MOD-335）· r1 · fix-04

- 原单：[QA-Entrust-Coverage「MOD-453、459 请检验线按原分工去重后分别派修」第 1 项](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md#main453-459)；复现 reports/testing/evidence/2026-12-19-qa-410-394-order/fight.txt（#2462）
- 线程：fix-04（修复线四）· 会话随机标识 f04-453k · 认领 2026-12-19T07:05Z · 修复区统筹分派
- 基线：#1838 `collab/mod-10-settle-r1` 头 `be986b0e5` → 唯一分支 `fix/QA-Entrust-Coverage-MOD453-Order-r1` → 草稿 PR 目标 `collab/mod-10-settle-r1`（勿合并）。不叠加开发核查模块。
- 写入范围：core/battle/combatant_runtime.gd `_register` 次序键改用每方只增不减的登记序号（不再用当前规则表长度），侧别步长保证同刻 side 0 恒在 side 1 前；rule_runtime.gd 注释；对应测试与本单证据。不改技能、伤害、跨侧顺序、惰性丢弃与冷却时刻。
- 状态：已交付待复测。代码 498e520c1（core/battle/combatant_runtime.gd、rule_runtime.gd + tests/battle/test_qa_mod453_order.gd 54 项，修复前 18 失败）；相关 11 套件 656 项、快速档 470 套件 63255 项通过，静态警告 0。简报 推进/2026-12-19-claude-QA-Entrust-Coverage-MOD453-Order-r1.md，证据 reports/testing/evidence/2026-12-19-qa-mod453-order/runs.txt。
- 下一交接点：移除 X 再挂 Z 时 Y 先于 Z，YZ / ZY 两种入堆顺序都剩 8 血；同 ID 重挂、双方同刻、连续增删、侧别边界、同种子重放。
