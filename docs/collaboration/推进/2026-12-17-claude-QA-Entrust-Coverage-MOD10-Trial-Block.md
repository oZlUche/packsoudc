# QA-Entrust-Coverage · MOD-10 试摆格挡跟随开关 · r1（fix-06）

- 来源：[QA-Entrust-Coverage#qa-1848](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md#qa-1848) P2，[检验报告](https://github.com/oZlUche/packsoudc/blob/main/docs/reports/testing/2026-12-17-qa-canteen-trial.md)。
- 分支：`a2cd95658`（#1838 `collab/mod-10-settle-r1`）→ `fix/QA-Entrust-Coverage-MOD10-Trial-Block-r1`，认领 `18b59c8d2`，代码 `ba7612629`。

## 原因

`LayoutTrial.measure` 新建一个临时 RunState 来编译，逐项借本局字段（种子、信仰、模块等），漏了 MOD-10 新加的 `mod08`（物品构筑开关快照）。临时局面的 `mod08` 是默认全开，`compile_player` 里 `Mod08ItemHost.view_board` 便不拿掉独行与词条层，试摆一律按全开算。普通预览和战斗编译用本局快照，所以两者一致、只有试摆偏高。

## 改动

`core/run/layout_trial.gd` measure 中加一行：`context.mod08 = _run.mod08.duplicate(true)`。只读拷贝，原物、包定义与本趟开关都不动；套装开关同走 `mod08`，一并跟随。

## 测试

新套件 `tests/run/test_qa_mod10_trial_block.gd` 96 项：种子 5、孤王行囊 + 带词条反击小盾，独行 × 词条效果四组合下试摆详情、试摆重算 = 普通预览 = 战斗编译（格挡 11/8/7/4），原物审计与开关不动；每组合再做取消（移动后丢弃，原位置、包独行层、开关不动）、撤销（回原值）、移动后确认（移动时试摆 = 确认后两种编译）。撤回改动 15/96 失败；检验线原探针 16/16 通过；相关 22 套件 2644 项通过；警告 0。日志见 [evidence](../../reports/testing/evidence/2026-12-17-qa-mod10-trial-block/tests.txt)。

## 未改、交检验线判断

- `core/run/empty_slot_demo.gd` 的 `CONTEXT_KEYS`（P03 空格演示）照抄同一串借用字段，也没带 `mod08`。演示副本本身开关恒为默认全开，本次不改；若演示应跟本局开关，需另定。
- 图形窗口（LayoutTrialWindow 展开详情）未在本线重跑，数值来源即 measure，请检验线按原图形探针复验。
