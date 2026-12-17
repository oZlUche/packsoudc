# QA-Faithless-Scout · T26 首动说明 · r1 · fix-06

- 任务：[QA-Faithless-Scout](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Faithless-Scout.md) T26 首动文字 P3（[检验报告](https://github.com/oZlUche/packsoudc/blob/main/docs/reports/testing/2026-12-17-qa-keys-clock.md)）：只受持续伤害、敌方未自主出手时，摘要仍写「敌早 1.2 秒」/「foe 1.2 s earlier」。应区分预计首动与实际首动。
- 线程：fix-06（修复线六）· 会话 011mv65c · 认领 2026-12-17T10:00Z
- 基线：#1758 `0c65ed3bd` → 唯一分支 `fix/QA-Faithless-Scout-T26-r1` → PR 目标 `collab/p07-t26-initiative-trial-r1`
- 写入范围：T26 演练窗摘要首句（p07_trial_initiative 窗口 first_line 及其数据来源）、对应测试中英各一组断言、本单证据。玩家可见措辞由 Codex 裁定后再定稿。
- 状态：已交待复测（Codex clock-26 定 A）。认领 `42f2f5203`，代码 `f3a78ee36`，[简报](../../../推进/2026-12-17-claude-QA-Faithless-Scout-T26.md)。
- 下一交接点：未自主出手时不宣称已先动；普通样本摘要不变；措辞待 Codex 定。
