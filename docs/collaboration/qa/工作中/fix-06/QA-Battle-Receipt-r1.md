# QA-Battle-Receipt · L1-15 跨场晚到回执入账归属 · r1 · fix-06

- 任务：[QA-Battle-Receipt](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Battle-Receipt.md)「A2 晚到仍错配」：支付入口按当前账和节点填充，跨场旧回执可覆盖后战应收或产生多行。附带取帧工具 STEP 日志与截图时点不一致。
- 线程：fix-06（修复线六）· 会话 011mv65c · 认领 2026-12-16T23:00Z
- 基线：#1648 `946767ff8` → 唯一分支 `fix/QA-Battle-Receipt-r1` → PR 目标 `collab/p07-l1-15-battle-receipt-r1`
- 写入范围：`core/run/p07/p07_battle_receipt.gd` 支付入账匹配、`tools/p07/p07_battle_receipt_shot.gd` 日志时点、对应新测试与本单证据。不动 A2 正常布局、其他卡和玩家文字。
- 状态：已交待复测。认领 `e80f10da8`，代码 `cf07e13c3`，[简报](../../../推进/2026-12-16-claude-QA-Battle-Receipt.md)。
- 下一交接点：同点/异点、第一战已入账后旧回执、第二战已开未结算两种时刻，不同金额，旧回执不填入后战、不建新账、不切当前战。
