# QA-Brute-Delay · L1-10 选牌回调与英文取帧 · r1 · fix-03

- 任务：[QA-Brute-Delay](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Brute-Delay.md)「L1-10 重开选牌与英文取帧」两项（选牌回调 Lambda capture 报错、英文取帧误命中）。L1-11 同一回调另行处理。
- 线程：fix-03（修复线三）· 会话 1f4120b1 · 认领 2026-12-16T15:09Z
- 基线：L1-10 `d5d6055c4` → 唯一分支 `fix/QA-Brute-Delay-L1-10-r1` → PR 目标 `collab/p07-l1-10-brute-delay-run-r1`
- 写入范围：`ui/game/map_screen.gd` 选牌附加块的收起连接、`tools/p07/p07_brute_delay_run_shot.gd` 取帧、对应测试与本单证据。不动压怒规则与结算。
- 状态：已交付待复验。代码 `96dccb4d9` + `19e18cdc2`，简报 推进/2026-12-16-claude-QA-Brute-Delay-L1-10.md，证据 docs/reports/testing/evidence/2026-12-16-qa-brute-delay-l1-10/。
- 下一交接点：回调不再报错、失效窗口不响应、每次只结算一张；英文按事件、时刻、整句取帧，未命中或误命中明确失败。
