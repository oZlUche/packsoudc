# QA-Entrust-Coverage · MOD-05 到来诊断（#1797 同源）r1 修复简报（fix-05）

2026-12-17 · [原单 #mod10-a2](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Entrust-Coverage.md#mod10-a2) 第 3 条的**同源缺陷，由修复区统筹补派** · #1838 版已由 [#1854](https://github.com/oZlUche/packsoudc/pull/1854) 交件 · [认领记录](../qa/工作中/fix-05/QA-Entrust-Coverage-mod05-arrive-1797-r1.md) · 分支 `fix/QA-Entrust-Coverage-mod05-arrive-1797-r1` → PR 目标 `collab/mod-05-camp-r1`（[#1797](https://github.com/oZlUche/packsoudc/pull/1797)，勿合并）

## 1. 原因

和 #1854 同一行。#1797 分支的 `GameFlow._settle_run` 在正式局一律调 `Commissions.arrive`，不看任何营地键；`Mod05CampRules.ACTIONS` 却把 `commission.arrive` 挂在 `camp.commissions` 下、键关 = `OFF_SKIP`，于是关委托时 `after_run` 诊断报「到来跳过」，`test_mod_05_camp.run_after_run` 也照这个断言。诊断和真实路径不一致；真实路径一直在到来，玩家没丢东西。这条分支没有 MOD-10 表，所以对齐对象是宿主 `GameFlow` 本身。

## 2. 修法

- `core/meta/mod_05/mod05_camp_rules.gd`：`commission.arrive` 改 `key: ""`、`off: OFF_KEEP`，和 #1854 同一改法；`after_run` 只剩宿主原前提（正式局）。`GameFlow` 一行没改。
- `tests/run/test_mod_05_camp.gd`：改正 `run_after_run` 断言（委托、苗圃关时仍跑 到来 + 换货）；新 `run_arrive_host_only`：默认、委托关、旧档委托关、全关四种快照下，到来都放行、正式局都列为执行；非正式局只因 `host` 不到。
- `tests/run/test_mod_05_camp_a2.gd`：新 `run_arrive_all_keys_off`，走真实 `GameFlow`：营地键全关，空跑结算不到来（规则说 host）；走一步的正式局到来、记进委托簿，规则表同时说执行；重复结算不再到来。
- 代码与用例 `c92de5752`。

## 3. 自测

见 [tests.txt](../../reports/testing/evidence/2026-12-17-qa-mod05-arrive-1797/tests.txt)：两组定向 146 + 103 项通过；反向 M1（还原规则表）8 + 1 条失败、M2（宿主不到来）1 条失败；`--full` 60773 项 / 441 套件全过，SCRIPT ERROR 0。EXIT 1 只因静态警告闸 12 条，全在本单没碰的基线文件（`run_module.gd` 1 条 + `tools/field_kit` 11 条，main 已由 #1816 / #1364 修）。

## 4. 交接

- 只对齐诊断与测试；#mod10-a2 其余几条不在本单。
- 接收人：检验线复测。
