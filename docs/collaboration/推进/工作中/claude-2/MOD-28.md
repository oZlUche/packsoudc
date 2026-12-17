# MOD-28 · 眼力选件与首件披露（claude-2 认领）

- 卡：[MOD-28](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m28)，r1
- 线：claude-2
- 会话标记：`d680197f4bae`
- 认领时间：2026-12-17T19:17Z
- 基线：`439f5045a77ae2a189d2b13e885aabb2a8d4d978`（L2-15）
- 分支：`collab/mod-28-theft-pool-r1`，草稿 PR 回 `collab/p07-l2-15-theft-pool-r1`，候选，勿合并
- 目标：`theft.eye_choice`（01P5 眼力）与 `theft.mark_preview`（暗记首件占格档位）分别可停；原池、演练窗与账本只读；不引入 MOD-25、MOD-26 代码。
- 写入范围：本记录、同级 `MOD-28-evidence/`、新增 `core/run/mod_28/`、`tests/**/test_mod_28_*`、`tools/mod_28_*` 与对应 UID。
- 交件点：A1 可见性与两键解析 → A2 锁池到结清（复用 P07TheftPoolHand.request / pick）。
- 余量：MOD-26 已写完、全量回归中；本卡是二线队列最后一张，交完后待派单。
