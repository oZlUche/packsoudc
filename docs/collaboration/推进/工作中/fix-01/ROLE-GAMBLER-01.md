# ROLE-GAMBLER-01 · 赌徒：押大小、押输赢 · r1 · fix-01

- 卡：[内容首批](https://github.com/oZlUche/packsoudc/blob/claude/project-thread-camgbj/docs/collaboration/推进/发布/2026-12-23-内容首批.md#role-gambler-01)（#3026）
- 线程：修复线一（临时接内容卡，原建议一线）· 认领 2026-12-23 16:30 UTC
- 基线：main `363259774` → 唯一分支 `collab/role-gambler-01-r1` → PR 目标 main，由整合线程合并
- 写入范围：`core/run/roles/gambler_*`、`ui/game/gambler_*`、`tests/**/test_gambler_*`、`data/authoring/characters/gambler.json` 与导入产物；`game_flow.gd`、`run_state.gd`、`map_screen.gd`、文本表各加一段
- 本卡只做：猜大小、赌输赢，押金币。勇气赌博、押体力、押道具、专属牌、命运赌袋不做。
- 实际还动了：`economy_rules.gd`（赔率 1.1）、`event_screen.gd`（搜索选项、再搜前下注）、`status_slate_widget.gd`（桌上这一手）、字集与字体子集（赌赔赚）
- 状态：已交付，等整合。[自测报告](../../../../reports/testing/2026-12-23-role-gambler-01.md)
