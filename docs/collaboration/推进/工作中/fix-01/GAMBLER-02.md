# GAMBLER-02 · 赌赶路、押体力 · r1 · fix-01

- 卡：[内容第四批](../../发布/2026-12-23-内容第四批.md#gambler-02)
- 线程：修复线一 · 认领 2026-12-23
- 基线：#3044 的 `e05c672a1`（已含最新 main）→ 唯一分支 `collab/gambler-02-r1` → PR 目标 main，由整合线程合并
- 写入范围：`core/run/roles/gambler_*`、`core/run/gambler_*`、`ui/game/gambler_*`、`tests/**/test_gambler_*`；地图、存档、文本表各加一段
- 不做：押道具、加注和大赌局、八张无信者牌、袖里藏步
- 实际还动了：`economy_rules.gd`（每点体力的底数 10）、`event_screen.gd`（撤离提醒）、`map_view.gd`（目的地标记）
- 状态：已交付，等整合。[自测报告](../../../../reports/testing/2026-12-23-gambler-02.md)
