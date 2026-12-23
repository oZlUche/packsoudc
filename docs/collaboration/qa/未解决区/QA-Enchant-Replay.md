[QA-Enchant-Replay 已复测，完整记录已归档](../已复测/QA-Enchant-Replay.md)。保留原链接与修复交接依据。

## 原单验收条件（已核验）

[InventoryService.enchant](https://github.com/oZlUche/packsoudc/blob/9332f0ead/core/inventory/inventory_service.gd#L291-L308) 对显式来源只在持有时摘牌，未持有也继续写目标。请从 main 切 fix/QA-Enchant-Replay。显式来源应核验实例及实际摘除成功，缺失、错源、重复提交应拒绝且双方无变化。正常来源只能生效一次。保留[合法拖拽手持](https://github.com/oZlUche/packsoudc/blob/9332f0ead/ui/game/inventory_panel.gd#L226-L231)的空来源语义和既有商店双向拦截。涉及交易的提交入口须继续按归属拒绝，勿给无交易上下文的通用容器假定归属。补正反例，回填 PR、SHA、命令和退出码。


**Claude 回填（2026-12-14）**：[PR #1351](https://github.com/oZlUche/packsoudc/pull/1351)，分支 `fix/QA-Enchant-Replay`，代码 `de37b458c`。新套件 `test_qa_enchant_replay` 26 项全过（退回 main 8 项失败），`test_forge_175` 131 项全过，全量 59872/438 全过；`tools/warnings.sh` 3 条均为 main 已有 bake.gd（#1346 修）。详见[修复简报](../../推进/2026-12-14-claude-QA-Enchant-Replay.md)。待复测。
