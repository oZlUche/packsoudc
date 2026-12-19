# QA-Entrust-Coverage · MOD-364 战斗归档选名与保留 · r1 · fix-06

- 任务：[QA-Entrust-Coverage#decision-364](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md#decision-364) P2 纯修复：同秒连写保留旧场次（后缀跨十、无后缀主干腾空后复用）；混放文本被计入清理或被覆盖。
- 承载分支：#1838 `collab/mod-10-settle-r1`，起点 `0c8123e0a3aef9e40d1582c2c22afd79330cb4ed`（裁定指定）。
- 线程：fix-06（修复线六）· 会话 011mv65c · 认领 2026-12-19T01:05Z
- 基线：`0c8123e0a` → 唯一分支 `fix/QA-Entrust-Coverage-MOD364-Archive-r1` → PR 目标 `collab/mod-10-settle-r1`
- 写入范围：BattleTraceWriter 用到的归档选名与保留（`BattleArchive.new_stem` / `prune`）、对应测试与本单证据。保留异步调用约定；不改对局、存档、诊断固定目录、默认上限 200 与三件套格式。
- 状态：已交付，代码 `6436ef0c8`，[简报](../../../推进/2026-12-19-claude-QA-Entrust-Coverage-MOD364-Archive.md)，待检验线复测；勿合并。
- 下一交接点：三场留二、同秒十场留十再留一、逐场留一均留最新（后两组留第十场）；单独同名文本、混放笔记字节不变；写入失败不挤掉上一份；默认 200 上限前后。
