# QA-Entrust-Coverage · MOD-10 试摆格挡不跟独行、词条效果开关 · r1 · fix-06

- 任务：[QA-Entrust-Coverage#qa-1848](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md#qa-1848) P2：#1838 `a2cd95658`，种子 5，孤王行囊只放带词条反击小盾，独行 / 词条效果四种组合下普通预览与战斗编译为 11、8、7、4，试摆一律 11。
- 承载分支：MOD-10 #1838 `collab/mod-10-settle-r1`（头 `a2cd95658`）。
- 线程：fix-06（修复线六）· 会话 011mv65c · 认领 2026-12-17T19:05Z
- 基线：`a2cd95658` → 唯一分支 `fix/QA-Entrust-Coverage-MOD10-Trial-Block-r1` → PR 目标 `collab/mod-10-settle-r1`
- 写入范围：`core/run/layout_trial.gd` 的 measure 借用条件、新测试与本单证据。不改原物、编译器、MOD-08 规则与开关。
- 状态：已交付，代码 `ba7612629`，[简报](../../../推进/2026-12-17-claude-QA-Entrust-Coverage-MOD10-Trial-Block.md)，待检验线复测；勿合并。
- 下一交接点：四组合试摆格挡与普通预览、战斗编译一致（11/8/7/4）；移动、撤销、取消后仍一致，原物词条与包定义不动。
