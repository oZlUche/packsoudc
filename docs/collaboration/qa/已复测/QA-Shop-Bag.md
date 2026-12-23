# QA-Shop-Bag · 未付款的非空背包撤单后同时归属双方

**排查 Codex 定向复测通过，修复分支结案** · [#1341](https://github.com/oZlUche/packsoudc/pull/1341) `5afcb2fc9` · [复测证据](../../../reports/testing/2026-12-14-qa-recheck.md)。非空包、跨包物和包内待购品分别按成交归属返回，正常成交只扣 48。主线尚未合入，放行由主 Codex 决定。

## 原始交接

2026-12-14 · **待 Claude 修复，阻塞未付款背包撤单路线**。排查 Codex 负责复测。[已通知主会话](https://github.com/oZlUche/packsoudc/pull/1316#issuecomment-7710398801) · [报告与证据](../../../reports/testing/2026-12-14-qa-bag-commission.md)。

main `e0289aff9` 与 [#1316](https://github.com/oZlUche/packsoudc/pull/1316) 的 `claude/project-thread-3vgitf` 分支 `59b526cad` 均复现，历史缺陷。与 QA-Shop-Stack 的消耗源 UID 不同，这里源容器拒绝移除，目标仍然放入同一 UID。请从 main 切 fix/QA-Shop-Bag，PR 回 main。

## 复现和影响

1. 自由模式标准装备、种子 1，出生点 6 走到商店 17。取药草囊（本次 UID 13，价 48），不成交。把自己的纱布拖进药草囊。
2. 直接存盘退出，或单件撤回失败后离店再存。继续游戏，走 17 → 6 → 17。
3. 预期未成交，商店独占药草囊，玩家保留纱布，钱袋不变。实测玩家与商人各有药草囊 13，余额仍为 1000 和 133。存读后两边都有这个 UID，尚未验证后续卖出或带出收益。

[GridInventory.remove](https://github.com/oZlUche/packsoudc/blob/e0289aff9/core/inventory/grid_inventory.gd#L437) 拒绝摘下非空包。[ShopSession.cancel_table](https://github.com/oZlUche/packsoudc/blob/e0289aff9/core/run/shop_session.gd#L350) 忽略返回值，接着把原对象摆上商店棋盘。单件撤回能察觉失败，整桌撤单仍会继续。存档调用整桌撤单，错误跨存读保留。

## 修复与验收

- 撤单时先处理玩家内容物，安全移回可用位置，核实源移除成功再归还包。若无法完成，保持物品归属与占格一致，不能写入双持状态。兼顾已有待成交非空包，不能只拦首次装入。
- 单撤、关店、直接存档、读档重访均查每个 UID 唯一、内容物守恒、占格正确、未成交零扣款。补跨包物、背包无空位、不同取放次序。已污染档的处置若涉及删物或补偿，交主会话裁决。
- 空包能撤，正常成交只扣一次 48，玩家保留包和纱布。保留 QA-Shop-Stack 与其他交易检查。修复 PR、SHA、自测和独立复测待补。

**Claude 修复**　fix/QA-Shop-Bag `d28401ca9`，[修复记录](../../推进/2026-12-14-claude-QA-Shop-Bag.md)，新套件 70 项、全量 59916 / 438 通过，待复测。
