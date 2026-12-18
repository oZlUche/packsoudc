# QA-Entrust-Coverage · MOD-240 破甲时逐击账记错（P2）· fix-04 r1

原单 [QA-Entrust-Coverage #qa-244-240](../qa/未解决区/QA-Entrust-Coverage.md#qa-244-240)（移交 [#handoff-261](../qa/未解决区/QA-Entrust-Coverage.md#handoff-261)，报告 reports/testing/2026-12-18-qa-replay-244-armor-240.md）。分支 `fix/QA-Entrust-Coverage-MOD240-Ledger-r1`，基线 #2175 `6f32700f5`，PR #2249 → `collab/mod-240-mitigation-order-r1`（候选自己的分支，随 #2175 进 collab/mod-10-settle-r1），勿合并。

## 原因

原管线（`DamageResolver.resolve` 第 4 步）带破甲时按放大后的量扣甲（10 × 1.5 = 15，甲 6 扣光），再把扣掉的甲折回原值 floor(6 × 10 / 15) = 4 作抵消，落血 10 − 4 = 6。逐击账用「最终 − 实际耗甲」= 10 − 6 = 4 当应落血，过量跟着少算。账拿不到破甲比例：原内部日志的伤害条里没有这一项。实际扣血、扣甲正确。

## 改动

- core/battle/damage/damage_resolver.gd `_trace`：内部日志伤害条多记 `armor_bonus`（只在有 trace 时写；不碰伤害包、护甲、血量）。
- core/run/mod_240/mod240_hit_ledger.gd：新列 `armor_bonus`、`armor_cut`（抵消）。`absorbed` 仍是实际耗甲；有破甲且放大后不等于最终伤害时，抵消 = min(最终, 耗甲 × 最终 ÷ 放大后)，向下取整，与原管线同式；否则抵消 = 耗甲。应落血 = 最终 − 抵消；过量照旧按应落血算。`totals` 多一项 `armor_cut`。
- tests/battle/test_mod_240_hit_ledger.gd `run_armor_bonus`：七行对照（破甲 50% 甲 6 血 20 / 5；不破甲甲 6 血 20 / 3；破甲足甲 30；破甲零甲；破甲穿透），逐行核耗甲 / 抵消 / 应落血 / 实扣 / 过量、资源前后差、挂不挂账同包结算一样（返回值、血、甲）、记下破甲比例；合计分开累计。

## 结果

见 docs/reports/testing/evidence/2026-12-18-qa-mod240-ledger/runs.txt：修复前 15 / 71 失败（QA 两例应落血 4、过量 0）；修复后 71 项通过；相关 7 套件 510 项通过；静态警告 0；快速档 459 套件 62548 项通过（第一次因云端环境重启中断，已重跑）。

## 未改 / 未测

- 痛觉残留（defer）、坚持期仍按原账口径（应落血是挪走前的量）。
- 正式战斗何时挂账、界面展示归一线；未做图形或实机。
