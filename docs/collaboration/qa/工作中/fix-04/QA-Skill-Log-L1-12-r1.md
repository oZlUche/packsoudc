# QA-Skill-Log · L1-12 让手同名格位 · r1 · fix-04

- 任务：[QA-Skill-Log](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Skill-Log.md#yield-live)「L1-12 A2 新增证据」：让手战记同名两件分不清。共用叙述器部分另见 PR #1692（main）。
- 线程：fix-04（修复线四）· 认领 2026-12-17T00:00Z
- 基线：L1-12 `9ab5ec702` → 唯一分支 `fix/QA-Skill-Log-L1-12-r1` → PR 目标 `collab/p07-l1-12-skill-yield-run-r1`（勿合并）
- 写入范围：让手战记文字（`core/battle/faith/p07_skill_yield_run_text.gd`）、让手事件载荷补开战时格位、叙述器让手分支、对应测试与本单证据。不动支付、连击、发现与结算。
- 状态：已交付待复测。简报 推进/2026-12-16-claude-QA-Skill-Log-L1-12.md，证据 docs/reports/testing/evidence/2026-12-16-qa-skill-log-l1-12/。
- 下一交接点：同名时按开战时实例与格位区分，旧记录无格位按让出方／接手方区分，不显示内部编号；异名保持简写；接手行可滚动取证。
