# QA-Entrust-Coverage · MOD-364 战斗归档归属收紧 · r2 · fix-06

- 退回：[QA-Entrust-Coverage#decision-364](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md#decision-364) 下检验线对 `51a147949` 的复测：同秒保留、避让单文本、默认 200 通过；隔离目录放入主干 `20200101-010101_notes` 的三种同名扩展文件（内容 QA-364-only），写一场留一后三份被清理。要求收紧归档归属判定，补此例与可读旧归档对照，默认上限测试用有效归档。
- 分支：原 `fix/QA-Entrust-Coverage-MOD364-Archive-r1`（PR #2355，目标 `collab/mod-10-settle-r1`），头 `51a147949`，在原 PR 续修。
- 线程：fix-06（修复线六）· 会话 011mv65c · 认领 2026-12-19T08:05Z
- 写入范围：`BattleArchive` 归属判定、本单测试（含 test_balance_242 的上限用例改用有效归档）与证据。列表排序、注入部分写失败的回调不扩修。
- 状态：已交付，代码 `5b6c94074`，简报 r2 节，待检验线复测；勿合并。
