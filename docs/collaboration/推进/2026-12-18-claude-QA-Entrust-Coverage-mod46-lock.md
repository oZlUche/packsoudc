# QA-Entrust-Coverage · MOD-46 战斗锁定后仍可新增持牌 r1 修复简报（fix-05）

2026-12-18 · [原单 #light-lock](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Entrust-Coverage.md#light-lock) · [分线续排 #qa-1914](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Entrust-Coverage.md#qa-1914) · [检验线复现](https://github.com/oZlUche/packsoudc/blob/main/docs/reports/testing/2026-12-17-qa-lock-lean.md) · [认领记录](../qa/工作中/fix-05/QA-Entrust-Coverage-mod46-lock-r1.md) · 分支 `fix/QA-Entrust-Coverage-mod46-lock-r1` → PR 目标 `collab/mod-46-lightstep-growth-r1`（[#1898](https://github.com/oZlUche/packsoudc/pull/1898)，勿合并）

## 1. 原因

`Mod46LightGrowth` 的背包、换轻、换趟、确认在锁定后都拒，升级三入口 `open_up / pick / skip` 却不看锁定，直接交 MOD-31。于是开战后仍能新开升级、选到第四份、跳过待选，账本被改；本场按快照仍是 40%，旧 `run_snapshot` 把份数增加当成功断言。

## 2. 修法（只改 `core/run/mod_46/mod46_light_growth.gd` 的升级入口）

- 新 `_locked_up`：没锁照原。锁着时原服务仍算一遍，只放行原服务标为重放（`res.replay`）且账本逐字未变的结果，即同号重开、同请求重发已成交的选牌，只读回原结果；其余新开、选择、跳过一律回 `mod46:locked`，账本、待领、快照、开场状态与记录都不动。升级路径不用随机数。
- 战后 `end_fight` 清锁，原待选照常可选（不吞、不自动升级），下一场重读份数。
- 代码与用例 `ea88ddd50`。

## 3. 测试（`tests/run/test_mod_46_light_growth.gd`）

- `run_snapshot`：改掉旧预期，开战后新升级拒、份数仍 3、本场 40；战后领第四份，下场 45；改键与场次重读照原。
- 新 `run_lock`：战前无 / 有已开待选两组，锁定期新开、新选、选待选（轻步或别的牌）、跳过待选、跳过新号全拒且状态逐字不变；`var_to_str` 两轮存读后同样；同号重开、同请求重发选牌只读重放、份数不变；逐击 40；解锁后合法选一次得四份，重发仍四份，下场 45、第 2 场。
- MOD-31 不在本分支（临时配测 #1859），本分支跑时这些用例照原规则跳过；定向和探针在加了 #1859 `53e42e932` 的 `core/run/mod_31` 与 `p07_action_ledger*` 的副本上跑。

## 4. 自测

见 [tests.txt](../../reports/testing/evidence/2026-12-18-qa-mod46-lock/tests.txt) 与 [p46-results.txt](../../reports/testing/evidence/2026-12-18-qa-mod46-lock/p46-results.txt)。

## 5. 未覆盖与交接

- 只修演练适配层的升级入口；未证实正式界面有同一路径，未测正式宿主、图形、实机。
- 游走三份后预览剩余 -1（#1902）按原单单列，未并入。
- 接收人：检验线独立复测。
