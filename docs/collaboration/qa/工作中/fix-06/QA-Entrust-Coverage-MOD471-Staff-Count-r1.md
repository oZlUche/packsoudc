# QA-Entrust-Coverage · MOD-471 普通法杖回存计数 · r1 · fix-06

- 任务：[QA-Entrust-Coverage#main487](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md#main487) 第 2 项 P2（检验来自 #2484，[报告](https://github.com/oZlUche/packsoudc/blob/main/docs/reports/testing/2026-12-19-qa-478-return.md)）：构造的假带入标记可让计数提前从 49 跨到 50 并献祭。
- 承载分支：#1838 `collab/mod-10-settle-r1`，最新头 `be986b0e5`。不带开发核查模块。
- 线程：fix-06（修复线六）· 会话 011mv65c · 认领 2026-12-19T08:40Z
- 基线：`be986b0e5` → 唯一分支 `fix/QA-Entrust-Coverage-MOD471-Staff-Count-r1` → PR 目标 `collab/mod-10-settle-r1`
- 写入范围：`ItemInstance.close_run` 与对应测试、证据。不改正常出发补记、历史次数、阈值、批量迁档与其他临时状态的清理。
- 状态：已交付，代码 `96c41dcf7`，[简报](../../../推进/2026-12-19-claude-QA-Entrust-Coverage-MOD471-Staff-Count.md)，待检验线复测；勿合并。
- 下一交接点：缺失 / 假 / 真（含非布尔值）× 法杖 / 非杖 / 独一件；正常出发补真；重复收尾；仓库与棋盘回读；49→50 变黑与献祭只在真标记时发生。
