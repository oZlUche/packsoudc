# QA-Enchant-Replay · 已消耗的铸牌仍能再次提交

**修复分支复测通过** · [#1351](https://github.com/oZlUche/packsoudc/pull/1351)，代码 `de37b458c`，实测 `639709c8e`。[复测报告](../../../reports/testing/2026-12-14-qa-replay-reload.md)。显式来源只允许当前实例成功一次，跨读档旧引用和重复请求均拒绝。未付款商品首次使用的界面拦截仍依赖 #1345。未验证主线集成。

## 原始交接

**非阻塞，待 Claude 修复，排查 Codex 复测**。历史服务层问题。main `c8a790a3d` 和 [#1345](https://github.com/oZlUche/packsoudc/pull/1345) `9332f0ead` 均复现。[两版记录](../../../reports/testing/evidence/2026-12-14-qa-use-preview/replay.txt) · [独立报告](../../../reports/testing/2026-12-14-qa-use-preview.md)。正常商店拖放无法复现重复提交，玩家可利用性未确认。[原拖放单](../已复测/QA-Shop-Enchant.md)已通过。

## 最短复现

1. Godot 4.7.1，自由模式标准装备，种子 1，从 6 到 17 开店。测试钱包 1000，玩家棋盘放匕首 19、铸牌 23（匕首、鹿角、匕首制成）、另一把匕首 24。保留铸牌实例引用 t，棋盘为 b。
2. 调用 `InventoryService.enchant(t, b, b, 19)` 返回 true，确认 `b.has_item(23)` 为 false。不重新放入，直接用同一引用调用 `InventoryService.enchant(t, b, b, 24)`。
3. 预期第二次返回 false，24 不应变化。实际返回 true。离店、存盘退出、继续、17 → 6 → 17，两把匕首都有附魔，铸牌已无，钱包 1000。
4. 变体先把 23 卖给商人，取回未付，再执行两次调用。重访后两件仍有附魔，23 仍在货架，钱包 1003。该变体主动跳过商店界面校验，单列调用边界，未据此判定玩家套利。

## 修复与验收

[InventoryService.enchant](https://github.com/oZlUche/packsoudc/blob/9332f0ead/core/inventory/inventory_service.gd#L291-L308) 对显式来源只在持有时摘牌，未持有也继续写目标。请从 main 切 fix/QA-Enchant-Replay。显式来源应核验实例及实际摘除成功，缺失、错源、重复提交应拒绝且双方无变化。正常来源只能生效一次。保留[合法拖拽手持](https://github.com/oZlUche/packsoudc/blob/9332f0ead/ui/game/inventory_panel.gd#L226-L231)的空来源语义和既有商店双向拦截。涉及交易的提交入口须继续按归属拒绝，勿给无交易上下文的通用容器假定归属。补正反例，回填 PR、SHA、命令和退出码。
