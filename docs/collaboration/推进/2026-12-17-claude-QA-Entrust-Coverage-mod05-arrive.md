# QA-Entrust-Coverage · MOD-05 到来动作诊断 r1 修复简报（fix-05）

2026-12-17 · [原单 #mod10-a2](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Entrust-Coverage.md#mod10-a2) 第 3 条 · [#qa-1839](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Entrust-Coverage.md#qa-1839) · [复现](https://github.com/oZlUche/packsoudc/blob/main/docs/reports/testing/2026-12-17-mod10-a2.md) · [认领记录](../qa/工作中/fix-05/QA-Entrust-Coverage-mod05-arrive-r1.md) · 分支 `fix/QA-Entrust-Coverage-mod05-arrive-r1` → PR 目标 `collab/mod-10-settle-r1`（勿合并）

## 1. 原因

`GameFlow._settle_run` 在正式局一律调 `Commissions.arrive`（不问开关），`Mod10Settle.STEPS` 也把 `commission.arrive` 列为必需。只有 `Mod05CampRules.ACTIONS` 把它挂在 `camp.commissions` 下、键关 = `OFF_SKIP`，于是委托关时 `after_run` 诊断报「到来跳过」，`test_mod_05_camp.run_after_run` 也按这个断言。规则表与真实路径不一致；真实路径一直在到来，玩家没丢权益。

## 2. 修法

- `core/meta/mod_05/mod05_camp_rules.gd`：`commission.arrive` 改 `key: ""`、`off: OFF_KEEP`，注明归 MOD-10 必需表。`after_run` 只剩宿主原前提（正式局）。`GameFlow` 到来路径一行没改，不会多执行一次。
- `tests/run/test_mod_05_camp.gd`：改正 `run_after_run` 那条断言；新 `run_after_run_matches_mod10`：全开、委托关、三键关、全关四种快照下，`after_run` 每一步都在 MOD-10 表里且结果 = `Mod10Settle.runs`；非正式局只因宿主前提不到。
- `tests/run/test_mod_10_settle.gd`：新 `run_arrive_commissions_off`，走真实 `GameFlow`：委托关的正式局与委托开同几方到来、到来局数和起始声望一致、本局委托进度照旧不汇入；原地撤离（0 步）非正式局不到；同一局重复吸收被认出，到来、声望、委托簿、结算记录不动；重开委托再打一局，已到的不再到、局数不改、声望不被起始值重置。
- 代码与用例 `c2e93318b`。

## 3. 自测

见 [tests.txt](../../reports/testing/evidence/2026-12-17-qa-mod05-arrive/tests.txt)：两组定向 349 项通过；反向 M1（还原规则表）5 条失败、M2（GameFlow 到来挂委托键）5 条失败；`--full` 62182 项 / 455 套件全过，EXIT 0。

## 4. 未覆盖与交接

- MOD-05 原候选 [#1797](https://github.com/oZlUche/packsoudc/pull/1797)（`collab/mod-05-camp-r1`）的规则表同一行也是 `OFF_SKIP`，它的 `GameFlow` 同样一律到来；那条分支没有 MOD-10 表。本单只修检验线点名的 #1838 版；#1797 是否同改，请协调或 Codex 定（同一行改法 + `run_after_run` 断言）。
- 本单只对齐诊断与测试；#mod10-a2 第 1、2、4 条（旧食堂面板、A2 残留、四列矩阵）不在本单。
- 接收人：检验线复测。
