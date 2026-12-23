# QA-Star-Reroll 重放第 6 步整句 · r2 · fix-03

- 任务：[QA-Star-Reroll](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Star-Reroll.md)「检验线复测，重放整句检查退回」。派单见 main 未解决区 README#repair-lanes（fix-03 后续接 #1588）。
- 交班：fix-01 在 [#1588 评论 7770770471](https://github.com/oZlUche/packsoudc/pull/1588#issuecomment-7770770471) 移交，最后提交代码 `3f7141591`、文档 `db50da936`。
- 线程：fix-03（修复线三）· 会话 ba847faf · 认领 2026-12-16T12:53Z
- 分支：沿用 `fix/QA-Star-Reroll-Replay` → PR #1588 → `collab/p07-l2-07-star-reroll-r1`（基线 L2-07 `3f210f26f`）。
- 写入范围：只改重放工具 `tools/p07/p07_star_reroll.gd` 与本单证据；不动演练窗、演练规则和 #1597。
- 状态：**已交待复测**（2026-12-16），可测 `e0d837284`，PR [#1588](https://github.com/oZlUche/packsoudc/pull/1588)，简报 [r2 节](../../../推进/2026-12-16-claude-QA-Star-Reroll-Replay.md#r2--检验线退回整句检查漏判前后多字fix-03-接手)。
- 下一交接点：第 6 步按对应提示行整句相等，前缀多字、后缀多字负例失败，原六组与已有负例保留，回填 #1588。

## 交付 · 2026-12-16

第 6 步改为左栏含「现在不能改星：」的行只能有一行且整句相等。六组 24 步 0 不符；旧检查 + 句尾多字复现为 0 不符；后缀多字、前缀多字、同句两行、错句、空句、缺句、多列可改点七个变异全部非零退出。告警本单 0 条。下一交接点：检验 Codex 复测。
