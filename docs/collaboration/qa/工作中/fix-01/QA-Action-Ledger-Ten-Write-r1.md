# QA-Action-Ledger（ten-write）· r1 · fix-01 认领记录

- 任务与轮次：[QA-Action-Ledger#ten-write](../../未解决区/QA-Action-Ledger.md#ten-write)（L1-18 探头和趁乱脱身写失败仍报成功，P1），r1。只做本节两条路径；#1680 整理写失败（fix-03）、L1-16 脱身提示等其他各节不在范围内
- 线程与会话：fix-01（原修复线程「修复 P05 验收返修」）· 会话 cbc4581ed2d9
- 认领时间：2026-12-16T23:40Z
- 基线：L1-18 分支 `collab/p07-l1-18-andreus-ten-r1` 头 `981f76b5a`（#1677）→ 分支 `fix/QA-Action-Ledger-Ten-Write-r1` → PR 目标 `collab/p07-l1-18-andreus-ten-r1`（勿合并）
- 写入范围：`core/run/game_flow.gd` 的 `ten_probe` 与 `chaos_escape`；`core/run/p07/p07_andreus_ten.gd` 的写失败原因与提示文本；`ui/game/p07_andreus_ten_probe.gd`、`ui/game/map_screen.gd` 探头框的失败提示与焦点；`ui/game/prebattle_screen.gd` 趁乱脱身失败提示；`ui/game/game_director.gd` 同屏重建标记 `rebuild`（探头退回后地图整页重造）；截图工具 `tools/p07/qa_ten_write_shot.gd`；对应测试；本记录、简报与证据。不改探头、趁乱脱身的规则与数值。
- 当前状态：已交修复（2026-12-17）。代码与测试 `f8c32f7a0`、`c9650f626`，[简报](../../../推进/2026-12-16-claude-QA-Action-Ledger-Ten-Write.md)，[证据](../../../推进/evidence/2026-12-16-qa-action-ledger-ten-write/)。新套件 99 项通过，改回旧代码三种各有失败，相邻 14 个套件 868 项 0 失败，告警只有基线。请 Codex 定一点：探头块是扁平键、不接键盘焦点（简报 §4）。
- 下次交接点：检验线按原单复测探头与趁乱脱身写阻、解除后手动重试、继续游戏读回，及按 [save-feedback](../../未解决区/QA-Action-Ledger.md#save-feedback) 核双语提示与焦点。
