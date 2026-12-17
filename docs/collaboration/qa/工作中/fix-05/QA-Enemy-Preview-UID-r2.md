# QA-Enemy-Preview-UID · r2（战前准备屏临时盘）· fix-05 认领记录

- 任务与轮次：[QA-Enemy-Preview-UID](../../未解决区/QA-Enemy-Preview-UID.md)「2026-12-17 独立复测」P2：暂停战斗后连读 `pending_battle_board` 正式下一号 6 → 21，r2
- 线程与会话：fix-05（「修复验收返修(五)」）· 会话 session_011mv65cFJFBmfKzLksshiPu
- 认领时间：2026-12-17T01:55Z
- 基线：main（见提交父）→ 分支 `fix/QA-Enemy-Preview-UID-r2` → PR 目标 `main`（勿合并）
- 先核实例归属：`NodeEvents.pending_battle_board/pending_battle_spec` 每次从 `pending_battle.content` 现建，不保存、不交给战斗；真打 `start_pending_battle → _fight` 另行 `spec_of`，尸体 `DropResolver.corpse_of` 另建。战前屏敌盘「只看，没登记进拖拽层」。属「为显示临时重建」，按裁定用独立预览编号。
- 写入范围：`core/run/node_events.gd`（`pending_battle_board`、`pending_battle_spec`、`_can_fight` 走预览）、`ui/game/prebattle_screen.gd` 无暂停时的显示回退；用例；本记录、简报与证据。真实开战、秒杀记录、尸体、掉落不变。
- 下次交接点：交 PR 给检验线。
- 当前状态（2026-12-17T02:45Z）：代码 `f5cf0bda6` 已交，[简报](../../../推进/2026-12-17-claude-QA-Enemy-Preview-UID-r2.md)，证据 `docs/reports/testing/evidence/2026-12-17-qa-enemy-preview-uid-r2/`。待检验线复测。
