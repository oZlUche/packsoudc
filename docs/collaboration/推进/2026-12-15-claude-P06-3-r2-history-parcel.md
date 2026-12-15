# P06-3 r2 · 局外历史行补上包裹件数（修复线）

一线在 [#1466](https://github.com/oZlUche/packsoudc/pull/1466) 接线时转来，属 [#1454](https://github.com/oZlUche/packsoudc/pull/1454) 的缺陷。候选 `collab/p06-3-map-parcels-r2` `94b846a8d`（代码 `d0d26b5ef`）· 修复分支 `fix/P06-3-r2-history-parcel` → `collab/p06-3-map-parcels-r2`。

## 原因

- `RunResult.to_dict` 在 `parcel_done` 为生成或替换时写 `"parcel"`（包里条目数）。
- `GameFlow._settle_run` 的顺序是：算 `parcel_plan`，然后 `meta.absorb`，最后 `P06MapParcels.commit` 设 `parcel_done`。
- `absorb` 里用 `result.to_dict()` 写 `MetaState.history` 那一行。这时 `parcel_done` 还是空的，所以局外历史行从来没有 `"parcel"`。
- 对局记录 `runs.jsonl`（`CalibrationRecorder.record_run`）在 `commit` 之后写，带这个键。两处对不上。
- 目前没有界面读这个数，玩家看不到差别。

## 改了什么

- `RunResult.parcel_count()`：生成或替换了包时返回条目数，否则 -1。`to_dict` 改用它，输出不变。
- `MetaState.note_parcel(result)`：按局号 `run_no == runs` 和 `run_id` 找到本局那一行，写 `"parcel"`。没有包、找不到那一行，都不动。
- `GameFlow._settle_run`：`commit` 之后调 `meta.note_parcel(result)`，和结算同一次写盘。重复结算在这之前就返回了，不会补写。
- 结算顺序、包裹去向、其他账目都不变。

## 测试

新套件 `tests/run/test_qa_parcel_history.gd`（`run_history`），共 15 项。用一线测试里的两图夹具 `_flow` / `_go` / `_fail` / `_extract`。

1. A 失败（地上两件）生成包：最新历史行是这一局，`parcel` = 包里条目数 = `to_dict` 的值；写盘读回仍是整数。
2. A 撤离：那一行没有键。
3. B 失败：B 自己的包，那一行写 B 的件数。
4. A 再败一件，替换：那一行写新包件数。第一局那行、B 那行不变；四行里只有入包的三行带键。

| 命令 | 结果 |
|---|---|
| `--script res://tests/run_tests.gd -- test_qa_parcel_history` | 15 项通过，退出 0 |
| 同上，注释掉 `meta.note_parcel(result)` | 8 / 15 不过（[证据](evidence/2026-12-15-p06-3-r2-history-parcel/mutation_no_note.txt)），恢复后 `cmp` 一致 |
| `-- test_p06` | 341 项、5 个套件通过 |
| `tools/check_scripts.gd` | 1366 个脚本无解析错误 |
| `tools/warnings.sh`（除 field_kit） | 0 条 |

字集：改动的 4 个 `.gd` 非 ASCII 字符都在 `assets/fonts/charset.txt` 里。

## 合流

- 只改 `game_flow.gd`（一行）、`meta_state.gd`、`run_result.gd`，和 [#1475](https://github.com/oZlUche/packsoudc/pull/1475) / [#1478](https://github.com/oZlUche/packsoudc/pull/1478)（都只改 `map_parcels.gd`）代码不重叠。三个分支都在 `development.md` 末尾加一行，合并时文档会有冲突，保留各行即可。
- 未合并，等 Codex 复验。未跑全量。
