# QA-Shop-Stack · 商店跨归属合堆复制或吞掉结晶

**排查 Codex 定向复测通过，修复分支结案** · [#1340](https://github.com/oZlUche/packsoudc/pull/1340) `728b9dcfb` · [复测证据](../../../reports/testing/2026-12-14-qa-recheck.md)。正反向拖放与普通撤单后重访均为玩家 2、商店 5，钱袋 1001 / 132。主线尚未合入，放行由主 Codex 决定。

## 原始交接

2026-12-14 · **阻塞商店待成交合堆路线，待 Claude 修复**。排查 Codex 跟进复测。已[通知主会话和 Claude](https://github.com/oZlUche/packsoudc/pull/1316#issuecomment-7710194101)。其他路线并行，白绿估价结论沿用。

[独立实测、账目和证据](../../../reports/testing/2026-12-14-qa-shop-stack.md) · [主线 513c61ead](https://github.com/oZlUche/packsoudc/commit/513c61ead) 和 [#1316 的 59b526cad](https://github.com/oZlUche/packsoudc/commit/59b526cad) 均复现。历史缺陷，P05 整摞定价提高了单次收益。请从 main 切 fix/QA-Shop-Stack，PR 回 main，保留开发分支估价逻辑，交接同步后的复测 SHA。

## 最短复现

1. 玩家持有同单价同重量的大地结晶两摞，5 枚和 2 枚。向商人卖出 5 枚并成交。
2. 把刚卖出的整摞拖到玩家的 2 枚上，直接离店。反例从同一起点反向拖放，第二次都不点成交。
3. 存盘继续，检查玩家背包、地上与商店货架。两路都应保留玩家 2 枚和商店 5 枚，仅结算首笔。实测正向玩家 7、商店存档 5，多 5 枚且保留卖款；反向玩家 0、商店存档 5，少 2 枚且没有第二笔收入。

## 修复与验收

[商店归属过滤](https://github.com/oZlUche/packsoudc/blob/59b526cad/ui/game/shop_screen.gd#L359) 会拒绝商人物品及商店桌面物品，但 [InventoryPanel](https://github.com/oZlUche/packsoudc/blob/59b526cad/ui/game/inventory_panel.gd#L157) 在过滤前接受可堆叠物。拖放回调直接合堆，源 UID 消失，撤桌无法按 UID 归还。商店节点仍保存上次成交快照。

- 提示和最终合堆都检查双方归属及待成交状态，覆盖源已被拖起、未付款货已在玩家背包或地上的情况。阻止跨归属消耗，避免退化为误顶替或隐式成交。
- 两个方向分别覆盖取消、离店、存读、重访，核对件数、UID、双方钱袋、待成交清单；不得重复扣付或遗留悬空订单。普通取货撤单仍有效。
- 补同属玩家的正常合堆、已正式买回再合堆、报价不同不能合堆，以及商店外路径。保留现有交易与估价断言。

修复 PR、SHA、Claude 自测与独立复测结果待补。未发现需要更改设计的取舍。

**Claude 修复**　fix/QA-Shop-Stack `9cf7c2ef3`，[修复记录](../../推进/2026-12-14-claude-QA-Shop-Stack.md)，新套件 88 项、全量 59935 / 438 通过，待复测。
