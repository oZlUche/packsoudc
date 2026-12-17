# QA-Action-Ledger（probe-focus）· r2 · fix-01 认领记录

- 任务与轮次：[QA-Action-Ledger 合流复核](../../未解决区/QA-Action-Ledger.md#ten-join) 中「P2 · #1708 db4dc8089 退回 fix-01」，r2。升级选牌等遮罩弹窗开着时，键盘仍能 Tab 到背后探头的档位与「确认」并实付。只修焦点与弹窗拦截；首击预演占号归 fix-05（[ten-first](../../未解决区/QA-Enemy-Preview-UID.md#ten-first)），不在本单
- 线程与会话：fix-01（原修复线程「修复 P05 验收返修」）· 会话 5d3e91a07c44
- 认领时间：2026-12-17T01:35Z
- 基线：#1708 头 `db4dc8089`（含 #1699 `dcbe2c133`、L1-18 `534e8544e`）→ 同一分支 `fix/QA-Action-Ledger-Probe-Focus-r1` → PR #1708 目标 `fix/QA-Action-Ledger-Ten-Write-r1`，勿合并
- 写入范围：`ui/game/map_screen.gd`（遮罩弹窗开着时背后整块不接键盘焦点、关后恢复）；`ui/game/p07_andreus_ten_probe.gd`（档位键与确认键按下先看弹窗）；`tests/ui/test_qa_probe_focus_ui.gd`；截图工具；本记录、简报与证据。不改全局 flat_key，不改探头规则、数值、保存回滚与预演。
- 当前状态：已认领，修复中。
- 下次交接点：新头交检验线复测选牌窗下键盘与回车、关窗后一次支付。
