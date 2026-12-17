# QA-Skill-Log · 技巧战记键名与格式错误 · r1 · fix-04

- 任务：[QA-Skill-Log](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Skill-Log.md)「设计决定 · 采用 B 和 C」：共用叙述器六个技巧事件的显示与兜底。
- 线程：fix-04（修复线四）· 认领 2026-12-16T23:05Z
- 基线：main `86f7f1ef0` → 唯一分支 `fix/QA-Skill-Log-r1` → PR 目标 `main`（勿合并）
- 写入范围：`core/battle/battle_narrator.gd` 的 `faith_mechanic` 分支、`ui_text` 中英新增四行、开发检查、对应测试与本单证据。不动 SkillMomentum 事件、计数、经验、连击、伤害与回放顺序。
- 不含：「L1-12 A2 新增证据」的让手同名格位显示属候选 `collab/p07-l1-12-skill-yield-run-r1`，本轮不改，另行认领。
- 状态：已交付待复测。简报 推进/2026-12-16-claude-QA-Skill-Log.md，证据 docs/reports/testing/evidence/2026-12-16-qa-skill-log/。
- 下一交接点：六键中英成句或静默；缺键、空文本、参数不匹配跳过本行且不断后文；旧 log.skill_combo 保留。
