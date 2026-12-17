# QA-Entrust-Coverage · MOD-07 旧食堂面板关后写档（P2）r1 · fix-04

- 原单：QA-Entrust-Coverage [#qa-1839](../qa/未解决区/QA-Entrust-Coverage.md#qa-1839)、[#mod10-a2](../qa/未解决区/QA-Entrust-Coverage.md#mod10-a2)
- 分支：`fix/QA-Entrust-Coverage-MOD07-Canteen-r1`（基线 #1825 `486daccb7`，认领 `f969570b4`）→ PR #1846 → `collab/mod-07-run-r1`，**勿合并**

## 原因

`camp.canteen_cook` 关后 `GameFlow.canteen_open()` 为 false，配方存取 / 改名 / 删除和开饭都查它；但 `CanteenPanel` 的锅 ↔ 食材仓拖放只看格子放不放得下，落下后 `_save_if_dirty` 写盘；【烤肉】`roast()` 直调 `Roast.roast_pantry`，也不查。

## 改动（`ui/game/canteen_panel.gd`，+20 行）

- `setup` 里照苗圃面板的写法给共用拖拽层串一道 drop_filter：来源或落点是食堂的锅 / 食材仓（含换档后的新盘）且 `cook_on()` 为假 → 拒绝，拖拽层原物弹回，格子不变，不写盘；其余落点交回原过滤器。判断在放手那一刻做，关前拿起、关后放下同样拒绝。
- `roast()` 开头查 `cook_on()`，关着返回空、不烤、不写盘。烤肉归营地备餐（#mod10-a2 裁定）；局内烤制不走这里。
- 面板两块盘不挂动作（actions_for）也不接双击，没有卖出 / 转存入口；测试里核了这一点。
- 未动：`MetaState.canteen_open()`（只看委托，不看营地开关）、开局取消与生食旧测缺口、MOD-10 #1838 的 commission.arrive 规则表。

## 自测

新套件 `tests/ui/test_qa_mod07_canteen_gate.gd` 32 项：关后拿起放下、关前拿起关后放下 → 拒绝，锅 / 仓 / 钱 / 主仓 / 磁盘不变，读回锅 1 仓 1；同一旧面板重开后拖放成功且只写一次；关后烤肉直调拒绝，重开烤一次、再按无可烤；只关出发用餐时拖放、烤肉、写档照常。修前 14/32 失败。检验线 test_qapot 修前 4/28 失败、修后全过。见 [runs.txt](../../reports/testing/evidence/2026-12-17-qa-mod07-canteen-gate/runs.txt)。

## 未覆盖 · 待检验线

继承版 #1838 `a2cd95658` 未改（应随 MOD-07 合流带入）；真人 / 实机图形路线未走。
