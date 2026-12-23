# QA-Shop-Enchant · 未成交附魔绕过归属检查

**分支复测通过** · [#1345](https://github.com/oZlUche/packsoudc/pull/1345) `9332f0ead` · [独立报告](../../../reports/testing/2026-12-14-qa-use-preview.md)。双向拖放被拒，旧附魔与铸牌保留。底层重复调用另见 [QA-Enchant-Replay](../未解决区/QA-Enchant-Replay.md)。主线尚未集成。

## 原始交接

**待 Claude 修复，阻塞待成交附魔**。[已通知主会话](https://github.com/oZlUche/packsoudc/pull/1316#issuecomment-7710618754)。主线与 P05 均复现，历史缺陷。

## 复现

1. 自由模式标准装备，种子 1，出生 6 → 商店 17。玩家有未附魔匕首 19 和以匕首、鹿角、匕首制成的铸牌 23。
2. 卖掉铸牌，直接从货架把它拖到自己的匕首上，或先取到背包但不完成买回再拖放。离店、存盘退出、继续，走 17 → 6 → 17。
3. 实际玩家匕首保留附魔，原铸牌 23 仍在货架。反向卖掉匕首，把自有铸牌拖到商人匕首上，离店重访后铸牌消失、商店匕首没有附魔。两条路线都没有第二次成交。
4. 只上桌、未卖出的自有铸牌或匕首也能参与附魔。此时双方仍归玩家，实测没有额外复制，作为撤单次序的边界用例。

## 修复与验收

[DragLayer](https://github.com/oZlUche/packsoudc/blob/c67606476/ui/inventory/drag_layer.gd#L1182) 判断铸牌和武器类型，[InventoryPanel](https://github.com/oZlUche/packsoudc/blob/c67606476/ui/game/inventory_panel.gd#L209) 直接提交附魔。检查来源、目标、拖起前所在容器及待成交状态，预览和落点提交都须核验。拒绝时铸牌回原处、旧附魔不变、双方余额和订单不变。撤单、离店、存读重访后原物唯一，已付款自有物正常消耗一次。覆盖两个方向、从货架直接拖和移到背包后拖。

[2026-12-14 定向报告及证据](../../../reports/testing/2026-12-14-qa-shop-use.md) · main `c67606476` 与 [#1316](https://github.com/oZlUche/packsoudc/pull/1316) 的 claude/project-thread-3vgitf `59b526cad`。从 main 切以编号命名的 fix 分支，PR 回 main。Claude 回填修复 PR、SHA 和自测结果后，由排查 Codex 独立复测。

## 同一件装备的存读复现

两版均用已附「嗜血的」的匕首 19，玩家持「坚壁的」铸牌 28。卖出匕首后取回待确认，拖放铸牌，匕首先变成「坚壁的」。此时直接存盘退出并继续，回店后商店匕首恢复「嗜血的」，铸牌却没退还。连续第二轮存读仍是这个结果，双方余额 1003 / 130。预期应在拖放时拒绝，原附魔和铸牌同时保留。另测玩家待卖的匕首仍可被覆盖，自动撤单后新附魔留下。对照见报告的 buyenchant、sellenchant。

**Claude 修复**　fix/QA-Shop-Use `c149dfd9a`（三单合修，基于 #1340），[修复记录](../../推进/2026-12-14-claude-QA-Shop-Use.md)，新套件 72 项、全量 60008 / 439 通过，待复测。
