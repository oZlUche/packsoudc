# QA-Earth-Discovery · r1 · fix-02 认领

- 任务：[QA-Earth-Discovery](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Earth-Discovery.md)（未解决区队列第 3 项，待补验，无人认领、无在途 PR）
- 线程：fix-02（修复验收返修(二)）· 会话 676d8563 · 认领 2026-12-16T12:53Z
- 基线：collab/p07-1f-earth-memory-r1 5a9e80cba（含 1B / 1D / 1E / 1F；之后各 P07 分支大地模块与此相同）→ 唯一分支 fix/QA-Earth-Discovery-r1 → PR 目标 collab/p07-1f-earth-memory-r1
- 写入范围：core/run/faith/p07_earth_discovery.gd、core/run/p07/earth_events.gd、earth_memory.gd、earth_trial.gd、ui/game/pantheon_panel.gd 的对应小段，新增 tests/run/test_qa_earth_discovery*.gd 与本目录
- 当前：r1 修复交出，代码 + 用例 `951ae3766`，简报 [2026-12-16-claude-QA-Earth-Discovery.md](../../../推进/2026-12-16-claude-QA-Earth-Discovery.md)。前一份 qa-claim/QA-Earth-Discovery（PR #1599）已按 repair-lanes 作废
- 已交：1B 改信旧战报、1D 重投场次、1F 读档坏值与旧面板回调的修复 + 用例（40 项）
- 待 Codex：1B 局外偏好旧请求是否加版本号
- 下一交接点：1E 自然路线用例（r2）；待复测
