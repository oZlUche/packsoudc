# QA-Entrust-Coverage · MOD-471 普通法杖回存计数 · r1（fix-06）

- 来源：[QA-Entrust-Coverage#main487](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md#main487) 第 2 项 P2（检验来自 #2484，[报告](https://github.com/oZlUche/packsoudc/blob/main/docs/reports/testing/2026-12-19-qa-478-return.md)）。
- 分支：`be986b0e5`（#1838 `collab/mod-10-settle-r1` 最新头）→ `fix/QA-Entrust-Coverage-MOD471-Staff-Count-r1`，认领 `4934195d7`，代码 `96c41dcf7`。不带开发核查模块。

## 原因

`ItemInstance.close_run` 用 `state.has(RUN_IN_KEY)` 判断「这一局带进去过」，不看值也不看是不是会记次数的法杖。构造的 `run_in: false`（或任何值）同样让 `runs` +1，49 次的普通杖由此提前到 50，变黑并能献祭；非杖带了这个键也会写出次数键。正常出发由 `RunState._seed_owned → mark_run_in` 只给普通杖写布尔真。

## 改动

`core/inventory/item_instance.gd` `close_run`：先取出标记并无条件摘掉；仅当 `tracks_runs(def)` 且标记 `is bool` 且为真时 `runs + 1`。基石、临时赐福层的清理照旧；`mark_run_in`、历史次数、`RUNS_BLACK` 阈值、迁档都不改。

## 测试

新套件 `tests/inventory/test_qa_mod471_staff_runs.gd` 111 项（见 [evidence](../../reports/testing/evidence/2026-12-19-qa-mod471-staff-runs/tests.txt)）。撤回改动 43/111 失败；去掉 tracks_runs 4/111、去掉布尔判断 4/111 失败。检验线 entry 探针：假标记与非杖不再计次，正常出发与真标记照常 49 → 50 变黑献祭。相关 10 套件 821 项通过，警告 0。

## 未测与交接

- 仅无头；未跑撤离全流程图形、旧档批量迁移。
- 历史次数为负或小数（检验线 -3 / 49.8 两组）按裁定不改，原样累加。
- MOD-471 候选 #2466 若另改 close_run 或补记逻辑，合流时以本单判定为准核对。
