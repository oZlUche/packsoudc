# QA-Honor-Placement · L1-21 军功牌包外合法落点预览 · r1 · fix-06

- 任务：[QA-Honor-Placement](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Honor-Placement.md)「P2 预览错误，交修复线」：军功牌从包内移到 (3,2) 或 (6,4) 合法空底板，开关两档预览都红、开启时缺落点提示；实际放下与存读正常。
- 线程：fix-06（修复线六）· 会话 011mv65c · 认领 2026-12-17T06:00Z
- 基线：#1724 `0bf939924` → 唯一分支 `fix/QA-Honor-Placement-r1` → PR 目标 `collab/p07-l1-21-marcus-honor-run-r1`
- 写入范围：`ui/inventory/drag_layer.gd` 悬停预览合法性判断（与实例放置统一）、`tests/ui/test_p07_marcus_honor_run_flow.gd` 对 (6,4) 的错误预期、新测试与本单证据。保留普通物、固定物、越界与顶替规则，不单独给预览放宽权限。
- 状态：已交待复测。认领 `9d10fb7af`，代码 `97a4c1849`，[简报](../../../推进/2026-12-17-claude-QA-Honor-Placement.md)。
- 下一交接点：(3,2)、(6,4) 两档均绿、开启时有落点提示；越界无预览且拒放；普通物与其他固定物不变。
