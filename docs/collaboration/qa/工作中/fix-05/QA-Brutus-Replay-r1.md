# QA-Brutus-Replay · r1 · fix-05 认领记录

- 任务与轮次：[QA-Brutus-Replay](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Brutus-Replay.md)（英文大号重放第 27、28 帧相同，看不到预约前后差别），r1
- 线程与会话：fix-05（「修复验收返修(五)」）· 会话 session_011mv65cFJFBmfKzLksshiPu
- 认领时间：2026-12-17T00:45Z
- 先核：`collab/p07-l2-10-brutus-load-r1` 在 `4b2708491` 之后只有记录提交 `e785d3107`，没有补帧，缺口仍在。
- 基线：#1617 `e785d3107`（代码 `4b2708491`）→ 分支 `fix/QA-Brutus-Replay-r1` → PR 目标 `collab/p07-l2-10-brutus-load-r1`（勿合并）
- 写入范围：取帧工具 `tools/p07/p07_brutus_load.gd`（第 27～29 步取帧前让「一路几战」与预约开关可见）；必要时工具用例；本记录、简报与证据。不改游戏布局、数值和原步骤断言。
- 下次交接点：交 PR（中英三档帧、SHA、命令与退出码）给检验线。
- 当前状态（2026-12-17T01:20Z）：工具 `a4cd4073c` 已交，[简报](../../../推进/2026-12-17-claude-QA-Brutus-Replay.md)，证据 `docs/reports/testing/evidence/2026-12-17-qa-brutus-replay/`。待检验线复测。
