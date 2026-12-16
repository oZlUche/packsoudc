# QA-Action-Menu · L1-16 窄版面夹具 · r1 · fix-03

- 任务：[QA-Action-Menu](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Action-Menu.md)「#1655 780777877 测试前提不成立，待修夹具」：frame_narrow 在建场时设窗口，建场又重设为 1600×900，大字号仍属宽版。
- 线程：fix-03（修复线三）· 会话 1b966e0f · 认领 2026-12-16T21:39Z
- 基线：L1-16 `979a9f598` → 唯一分支 `fix/QA-Action-Menu-Narrow-r1` → PR 目标 `collab/p07-l1-16-encounter-actions-r1`
- 写入范围：`tests/ui/test_p07_encounter_actions_flow.gd` 的 frame_narrow（必要时截图工具取帧入口）、本单证据。不改战前屏布局判断和玩家文字。
- 状态：已交付待复验。代码 `63747c44f`，简报 推进/2026-12-16-claude-QA-Action-Menu-Narrow.md，证据 docs/reports/testing/evidence/2026-12-16-qa-action-menu-narrow/。
- 下一交接点：建场后设尺寸、等布局、断言实际有效宽度，结束恢复窗口；中英大字号收纳、中字号分列，图形环境通过。
