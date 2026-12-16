# QA-Enemy-Preview-UID · r1 · fix-05 认领记录

- 任务与轮次：[QA-Enemy-Preview-UID](../../未解决区/QA-Enemy-Preview-UID.md)（查看敌情占用正式物品编号），r1
- 线程与会话：fix-05（「修复验收返修(五)」）· 会话 session_011mv65cFJFBmfKzLksshiPu
- 认领时间：2026-12-16T23:05Z
- 基线：main `86f7f1ef0` → 分支 `fix/QA-Enemy-Preview-UID` → PR 目标 `main`（勿合并）
- 先核：main 上地图浮窗（`NodeTooltip.text_for` → `TextTemplate._enemy_into` → `EnemyKit.spec_of`）与旧摘要（`EnemyKit.summary`）都经 `EnemyKit.board_of` 调 `ItemInstance.create`，静读可触发；修前用例记实测增量。
- 写入范围：共享入口 `core/inventory/item_instance.gd`（只读预览实例，独立临时编号，不碰全局计数）、`core/enemies/enemy_kit.gd`（`board_of`/`spec_of` 预览开关，`summary`/`unplaced_items` 走预览）、`core/text/text_template.gd`（`_enemy_into` 走预览）；新用例 `tests/run/test_qa_enemy_preview_uid.gd`（+ uid）；本记录、简报与证据。真实战斗、尸体、掉落照旧取正式编号。不带 #1640 候选与 A2 接线。
- 下次交接点：交 PR（代码 SHA、修前失败/修后对照、命令与退出码）给检验线；#1640 A2 两处回拨按共享入口另行接线。
- 当前状态（2026-12-16T23:40Z）：代码 `420ae7f4a` 已交，[简报](../../../推进/2026-12-16-claude-QA-Enemy-Preview-UID.md)，证据 `docs/reports/testing/evidence/2026-12-16-qa-enemy-preview-uid/`。待检验线复测。
