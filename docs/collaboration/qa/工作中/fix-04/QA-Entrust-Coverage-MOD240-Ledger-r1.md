# QA-Entrust-Coverage · MOD-240 破甲时逐击账应落血与过量记错（P2）· r1 · fix-04

- 原单：[QA-Entrust-Coverage #handoff-261 / #qa-244-240](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md#qa-244-240)；复现 reports/testing/2026-12-18-qa-replay-244-armor-240.md
- 线程：fix-04（修复线四）· 会话随机标识 f04-24a0 · 认领 2026-12-18T18:05Z · 修复区统筹分派
- 基线：#2175 `6f32700f5`（collab/mod-240-mitigation-order-r1）→ 唯一分支 `fix/QA-Entrust-Coverage-MOD240-Ledger-r1` → 草稿 PR 目标 `collab/mod-240-mitigation-order-r1`（勿合并）
- 写入范围：core/run/mod_240/mod240_hit_ledger.gd 耗甲与抵消分两列、应落血与过量按原管线折算；原管线内部日志只多带破甲比例一项（只读，不改伤害、护甲、血量结算）；tests/battle/test_mod_240_hit_ledger.gd 与本单证据。
- 状态：已交付待复测。代码 `0f05206ce`（测试小改随后一提交），简报 [推进/2026-12-18-claude-QA-Entrust-Coverage-MOD240-Ledger-r1.md](../../../推进/2026-12-18-claude-QA-Entrust-Coverage-MOD240-Ledger-r1.md)，证据 docs/reports/testing/evidence/2026-12-18-qa-mod240-ledger/runs.txt。
- 下一交接点：物理 10、破甲 50%、甲 6：耗甲 6、抵消 4、应落血 6；生命 20 → 实扣 6 过量 0，生命 5 → 实扣 5 过量 1；不破甲、足甲、零甲、穿透对照不变；挂账整场同不挂。
