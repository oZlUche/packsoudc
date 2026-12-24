# QA-Entrust-Stack · 已托付结晶与草稿合堆会改变归属

**2026-12-16 · 修复候选定向复测通过，未合流。** [#1516](https://github.com/oZlUche/packsoudc/pull/1516) 代码 `834a50b54`，头 `8e19b64bc`。双向预览、提交、挪位、草稿合并、续局再败通过。单支入库 5，另在 #1503 隔离组合加信使后入库 9。实际合流、跨章和拆堆留在 [托付覆盖](../未解决区/QA-Entrust-Coverage.md)。 [独立复测及日志](../../../reports/testing/2026-12-16-qa-candidate-recheck.md)

## 历史记录

高优先，待 Claude 修复线领取。仅限制托付格内封存与草稿混合堆叠，其他开发并行。[主线通知](https://github.com/oZlUche/packsoudc/pull/1466#issuecomment-7752506138) · [修复交接](https://github.com/oZlUche/packsoudc/pull/1503#issuecomment-7752502417) · [独立证据](../../../reports/testing/2026-12-15-qa-entrust-stack.md)

## 复现与影响

main 84cbb1fb2 和 fix/QA-Parcel-Held-View 65d63a944 均复现，属于历史缺陷。[免费撤离点规则](https://github.com/oZlUche/packsoudc/blob/84cbb1fb2/tests/run/test_safe.gd#L1-L3)要求已经交出的物品不能取回，新放的物品关闭时才交出。

1. 两堆可合并的大地结晶，分别 5 颗和 3 颗。到免费撤离点，托付 5 颗并关闭，再打开。直接双击取回被拒绝。
2. 将另 3 颗放入托付空格，保持界面打开。将灰色 5 颗拖到刚放的 3 颗上。双击合堆结果，关闭并存退续局。
3. 实际个人持有 8，托付格空。反方向另测候选，将草稿拖到封存堆上，8 颗全部封存，当场无法撤回新放的 3 颗。预期始终只有 5 颗已封存、3 颗可撤回。未观察到总量增加。

## 修复与验收

[托付屏](https://github.com/oZlUche/packsoudc/blob/84cbb1fb2/ui/game/safe_screen.gd#L42-L64)允许格内挪动，封存按 UID 判定。[面板](https://github.com/oZlUche/packsoudc/blob/84cbb1fb2/ui/game/inventory_panel.gd#L201-L208)调用[合堆](https://github.com/oZlUche/packsoudc/blob/84cbb1fb2/core/inventory/item_stack.gd#L20-L29)时移除来源，目标沿用原 UID，导致整堆继承目标状态。

建议在预览和提交两处禁止跨封存状态合堆。双向拒绝后逐 UID、数量和归属不变，封存仍能格内挪动，普通未封存堆仍可合法合并。撤回草稿后保存、续局再败，原 5 颗仅入库一次，3 颗按实际持有结算。补地面、背包及信使封存来源对照。修复 PR、SHA、回归和独立复测待回填。
