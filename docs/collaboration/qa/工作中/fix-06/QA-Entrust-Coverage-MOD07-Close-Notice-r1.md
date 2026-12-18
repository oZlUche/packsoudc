# QA-Entrust-Coverage · MOD-07 跨过门槛漏关门提醒 · r1 · fix-06

- 任务：[QA-Entrust-Coverage#map-ruling-2007](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md#map-ruling-2007) 第 2 项 P2：同一撤离点一次有效行动前后首次由开转关提醒一次；32→30 提醒、32→28 漏提醒。
- 承载分支：`collab/mod-07-run-r1`（#1825）。前项 P1 #2016 已于 2026-12-18T06:27Z 合回，实际起点 `15489e4e17ec6a8eca4ceb48d1b72c7e7f57ee63`。
- 线程：fix-06（修复线六）· 会话 011mv65c · 认领 2026-12-18T07:16Z
- 基线：`15489e4e1` → 唯一分支 `fix/QA-Entrust-Coverage-MOD07-Close-Notice-r1` → PR 目标 `collab/mod-07-run-r1`
- 写入范围：`core/run/modules/countdown_module.gd` 提醒判断、新测试与本单证据。不改时限、扣步、关门判断、超时次数与存档格式。
- 状态：已交付，代码 `e6b26ede4`，[简报](../../../推进/2026-12-18-claude-QA-Entrust-Coverage-MOD07-Close-Notice.md)，待检验线复测；勿合并。
- 下一交接点：32→30 与 32→28（移动、原地）各提醒一次；读档已关、重复、关闭或暂停倒计时不补播；恢复后下一步与一步跨到零核对。
