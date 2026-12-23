# QA-Entrust-Coverage · MOD-160 关套装后编译报错 r1 修复简报（fix-05）

2026-12-18 · [原单 #qa-2050](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Entrust-Coverage.md#qa-2050) P0 · [检验线报告](https://github.com/oZlUche/packsoudc/blob/main/docs/reports/testing/2026-12-18-qa-sets-tutorial-issue.md) · [认领记录](../qa/工作中/fix-05/QA-Entrust-Coverage-MOD10-Sets-Compile-r1.md) · 分支 `fix/QA-Entrust-Coverage-MOD10-Sets-Compile-r1` → PR 目标 `collab/mod-10-settle-r1`（[#1838](https://github.com/oZlUche/packsoudc/pull/1838)，勿合并）

## 1. 原因

`RunState.compile_player` 921–922 行写成 `tracker.combat_mods() if 条件 else [] as Array[StatModifier]`。`as` 只给空表定型，三元式整体仍是无类型 `Array`；条件不成立（关 `items.sets`，或没有套装追踪器）时赋给 `Array[StatModifier]` / `Array[AbilityRule]` 报错，函数中断，试算与实编译都为空，后续 `baseline`、`winner` 连带空值，开战返回 true 但无胜负。开着套装走 if 分支（带类型的返回值），所以默认局不受影响。另外 `BattlePassives.of` 不看开关，关套装后增益条仍列套装。

## 2. 修法

- `core/run/run_state.gd`：先声明带类型的空 `mods` / `rules`，只有追踪器在且套装开时 `append_array` 套装的修饰与规则；之后的 buff、角色、负重、信仰、食物等非套装部分一行未动。
- `core/run/battle_passives.gd`：套装那段加 `run.item_on(Mod08ItemKeys.SETS)`，与编译同一许可；计件（`tracker.count_of`）不动。
- 未接 #2043 的绕行。代码 `ba4987cf2`，测试修正 `dd5d1ab39`（装具换新数组，不改缓存的标准装具）。

## 3. 测试（新 `tests/run/test_qa_mod10_sets_compile.gd`）

照检验线 setsqa 的构造：标准装具 + war_pack + 两件测试套装（两件档伤害修饰；rule 组另附刀的第一条规则），GameFlow 写 `items.sets` 后正式开局，开局与两轮续玩各编译一次，最后走到战斗点真打。

- 关键与无追踪器两组：每轮试算、实编译都有内容，增益条无套装、套装规则 0，计件仍 2；套装件只少套装加成、自身伤害仍在，其余物品逐件与开启组一致；关键与无追踪器编译结果相同；真打一场分出胜负。
- 开启组：套装条、规则 0 / 1、计件 2 照旧，真打有胜负。

## 4. 自测

见 [tests.txt](../../reports/testing/evidence/2026-12-18-qa-mod10-sets-compile/tests.txt)。

## 5. 未覆盖与交接

- 未核设置界面可达性、增益条实际绘制、图形与实机；战后进程退出 134 属 MOD-152 工具问题，不在本单。
- 接收人：检验线独立复测，主线合流前核实。

## 附：自测摘要

定向 86 项通过；反向 M1 还原编译 38 项失败并复现原报错，M2 还原增益条 6 项失败；`--full` 62364 项 / 457 套件全过，SCRIPT ERROR 0，静态警告 0，EXIT 0。第一次全量曾因新测试原地改了缓存的标准装具连带 16 项失败，已改正，详见 tests.txt。
