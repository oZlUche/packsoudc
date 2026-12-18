# QA-Entrust-Coverage · MOD-07 选点后搜索开关失效（P1）· r1 · fix-04

- 原单：[QA-Entrust-Coverage #map-ruling-2007 第 1 项 / #qa-2002](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md#map-ruling-2007)；复现 reports/testing/2026-12-18-qa-map-spawn-clock.md
- 线程：fix-04（修复线四）· 会话随机标识 f04-sp7e · 认领 2026-12-18T05:05Z · 修复区统筹分派
- 基线：#1825 `c1a17b51e`（collab/mod-07-run-r1 当前头）→ 唯一分支 `fix/QA-Entrust-Coverage-MOD07-Spawn-Search-r1` → 草稿 PR 目标 `collab/mod-07-run-r1`（勿合并）
- 写入范围：选点（入口降级、两头图同侧撤离点改型）后按本局 mod06 快照重做关项过路；读档收尾同样补做；对应测试与本单证据。不动 P2 关门提醒（另项）、不动 #1790 / #1999 / #2000。
- 状态：已交付待复测。代码 `58ac2f63f`，简报 [推进/2026-12-18-claude-QA-Entrust-Coverage-MOD07-Spawn-Search-r1.md](../../../推进/2026-12-18-claude-QA-Entrust-Coverage-MOD07-Spawn-Search-r1.md)，证据 docs/reports/testing/evidence/2026-12-18-qa-mod07-spawn-search/runs.txt。
- 下一交接点：map.search 关时，种子 7 选 3 后 6、10 与双向图同侧撤离点为过路点、无搜索命令；真实抵达与直调不建会话、不耗随机流、不发物；新局与正式续玩各做开关对照，两轮存读。
