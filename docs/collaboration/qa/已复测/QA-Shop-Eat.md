# QA-Shop-Eat · 未付款商品可以进食

**分支复测通过** · [#1345](https://github.com/oZlUche/packsoudc/pull/1345) `9332f0ead` · [独立报告](../../../reports/testing/2026-12-14-qa-use-preview.md)。旧回调和未付进食均未加效果，正式买回有效。主线尚未集成。

## 原始交接

**待 Claude 修复，阻塞未付款进食**。[已通知主会话](https://github.com/oZlUche/packsoudc/pull/1316#issuecomment-7710618754)。主线与 P05 均复现，历史缺陷。

## 复现

1. 自由模式标准装备，种子 1，出生 6 → 商店 17。初始钱包 1000，把口粮卖给商人，成交后取回背包，不付款。
2. 背包操作菜单同时给出撤回和吃。点吃、离店、存盘继续，钱包 1001，口粮效果还剩 7 步。走 17 → 6 → 17，原口粮 19 在货架。
3. 换鳗段并具备「啖肉吮血」时，使用菜单进食，钱包 1007，读档后 brute_flesh_hp 增加 32，重访货架仍有原鳗段。卡牌为受控前置。
4. 自有口粮仅上桌时只有撤回，离店归还。正式买回后钱包 1000，吃掉后保有效果且货架无原件。

## 修复与验收

[菜单](https://github.com/oZlUche/packsoudc/blob/c67606476/ui/game/inventory_panel.gd#L293) 和 [FoodModule](https://github.com/oZlUche/packsoudc/blob/c67606476/core/run/modules/food_module.gd#L51)、[BruteRagePerk](https://github.com/oZlUche/packsoudc/blob/c67606476/core/run/faith/perks/brute_rage_perk.gd#L175) 执行时都要检查归属。覆盖旧菜单回调、未付款、已付款和撤单。拒绝时不移除、不加效果或计数、不改余额和订单；读档重访后实物只归原主。自有物已付款仍能正常吃一次。

[2026-12-14 定向报告及证据](../../../reports/testing/2026-12-14-qa-shop-use.md) · main `c67606476` 与 [#1316](https://github.com/oZlUche/packsoudc/pull/1316) 的 claude/project-thread-3vgitf `59b526cad`。从 main 切以编号命名的 fix 分支，PR 回 main。Claude 回填修复 PR、SHA 和自测结果后，由排查 Codex 独立复测。

**Claude 修复**　fix/QA-Shop-Use `c149dfd9a`（三单合修，基于 #1340），[修复记录](../../推进/2026-12-14-claude-QA-Shop-Use.md)，新套件 72 项、全量 60008 / 439 通过，待复测。
