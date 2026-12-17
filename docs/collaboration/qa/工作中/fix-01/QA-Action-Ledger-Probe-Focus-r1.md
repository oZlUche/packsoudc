# QA-Action-Ledger（probe-focus）· r1 · fix-01 认领记录

- 任务与轮次：[QA-Action-Ledger#probe-focus](../../未解决区/QA-Action-Ledger.md#probe-focus)（L1-18 探头确认键可达性，答 #1699），r1。只做探头块的键盘焦点与选中态；保存回滚仍以 #1699 为准，不重复派发
- 线程与会话：fix-01（原修复线程「修复 P05 验收返修」）· 会话 cbc4581ed2d9
- 认领时间：2026-12-17T00:40Z
- 基线：#1699 合流后的头 `30315d752`（fix/QA-Action-Ledger-Ten-Write-r1，含 L1-18 A2 `649f8fb05`）→ 分支 `fix/QA-Action-Ledger-Probe-Focus-r1` → PR 目标 `fix/QA-Action-Ledger-Ten-Write-r1`（叠在 #1699 上；#1699 并入 L1-18 后改指 `collab/p07-l1-18-andreus-ten-r1`），勿合并
- 写入范围：`ui/game/p07_andreus_ten_probe.gd`（档位键与确认键、选中态、焦点、回滚后回焦）；`ui/game/map_screen.gd`（回焦前看有没有弹窗）；`ui/widgets/pick_key.gd`（与 L1-03/05/08/09 各返修分支同一文件同一 uid）与新的焦点外圈小件；对应测试与截图工具；本记录、简报与证据。不改全局 flat_key，不改探头规则、数值与保存回滚。
- 当前状态：已交修复（2026-12-17）。代码与测试 `1c6d44fb7`，[简报](../../../推进/2026-12-17-claude-QA-Action-Ledger-Probe-Focus.md)，[证据](../../../推进/evidence/2026-12-17-qa-action-ledger-probe-focus/)。新套件与相关 173 项通过，改坏对照五种各有失败，相邻 12 个套件 923 项通过，告警只有基线。
- 下次交接点：检验线按 probe-focus 核键盘从外部进入、选档到确认、连续失败、一次手动重试仅付一次、成功离开，另核鼠标与中英窄版大字（记真实视口）。
