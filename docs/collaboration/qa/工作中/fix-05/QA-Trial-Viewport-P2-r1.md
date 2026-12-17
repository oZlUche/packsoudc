# QA-Trial-Viewport · P2 r1 · fix-05 认领记录

- 任务与轮次：[QA-Trial-Viewport](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Trial-Viewport.md) P2（中文 900×950 根视口，单盾 846×530 试摆窗右栏与底部裁切，显示与命中不一致），r1；协调分派
- 线程与会话：fix-05（「修复验收返修(五)」）· 会话 session_011mv65cFJFBmfKzLksshiPu
- 认领时间：2026-12-17T05:00Z
- 基线：`collab/p07-l2-17-andreus-combos-r1` `937d14acf` → 分支 `fix/QA-Trial-Viewport-P2-r1` → PR 目标同基线分支（勿合并）
- 写入范围：`ui/game/layout_trial_window.gd`（及必要时 `EarthTrialWindow`）的缩放与尺寸；同写法的三趟对照窗、大地转换演练窗一并改用共用 `ui/widgets/window_fit.gd`；`InventoryView.cell_at_global` 按完整变换换算；用例与证据；本记录、简报。不改 T08 卡与共享 StoneChip（P3 另单）。
- 下次交接点：交 PR 给检验线。
- 状态：已交件 —— 代码与用例 `8eff664c1`，简报 `docs/collaboration/推进/2026-12-17-claude-QA-Trial-Viewport-P2.md`。
