# QA-Entrust-Coverage · MOD-342 材料供给统计锁定还原 r1 修复简报（fix-05）

2026-12-19 · [派单 #dispatch-supply342](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Entrust-Coverage.md#dispatch-supply342) · [主线裁定 #merge-map-replay](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Entrust-Coverage.md#merge-map-replay) · [原证据 #qa-retreat-supply](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Entrust-Coverage.md#qa-retreat-supply) · [认领记录](../qa/工作中/fix-05/QA-Entrust-Coverage-MOD342-Supply-r1.md) · 分支 `fix/QA-Entrust-Coverage-MOD342-Supply-r1` → PR 目标 `collab/mod-10-settle-r1`（[#1838](https://github.com/oZlUche/packsoudc/pull/1838)，勿合并）· 基线 `0c8123e0a`

## 1. 原因

`MaterialSupplySurvey.survey` 开头 `items.set_locked(hide)` 把锁定集合整个换成 hide，结尾固定 `items.set_locked([])`，没记调用前的集合。函数只有一个出口，正常返回、零样本（种子为空）和每个种子都开不出（`RunState.start` 返回 null）都走这一行，原锁定一律清空；复用同一个库再开局，原锁定件又进搜索候选。现有 CLI（`tools/material_supply_survey.gd`）自建库，不涉及玩家解锁。

## 2. 修法

只改 `core/run/calibration/material_supply_survey.gd`：进函数先取调用前的锁定集合（`items._locked.keys()`，ItemDatabase 没有公开读取接口，按范围不改它），抽样期间照旧换成 hide，出口改成 `items.set_locked(prior)`。不改玩家解锁、掉落、存档、统计口径。代码 `e217afbf7`。

## 3. 测试（新 `tests/run/test_qa_mod342_supply_locks.gd`，99 项）

调用前锁定 = `silver_ore`、`iron_ore`、`raw_salt`；hide 取空 / 部分重叠（`iron_ore` + `dense_basalt`）/ 不相交（`dense_basalt` + `copper_ore`）；free_mode 种子 1、2。

- 六组（三种 hide × 正常 / 开局失败，失败用没有 map_source 的章节）：统计前 = 调用方锁定；抽样中 hide 里的搜不到、原锁定里不在 hide 的照常搜得到（替换语义）；返回后集合与调用前逐项相同。
- 零样本：三种 hide 下返回后仍是调用前集合；调用前没锁时返回后也没锁。
- 同库同种子新局：六组统计后，用同一个库按种子 1、2 开新局搜满，产出与全新库预置同样锁定的完全一致，原锁定件一件不出；对照全新不锁的库这两个种子都搜得出三件。
- 单列：同一局里第二遍扫，节点已搜空，产出 0，与锁定无关，不拿来比资格。

## 4. 自测

见 [tests.txt](../../reports/testing/evidence/2026-12-19-qa-mod342-supply-locks/tests.txt)。

## 5. 交接

- 未叠加 #2291（三线明细开发）。
- 接收人：检验线独立复测。
