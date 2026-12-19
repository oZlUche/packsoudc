# MOD-359 对照表

`godot --headless --path . --script res://tools/mod_359_archive_check.gd -- --table`（虚拟目录只在 user://test_mod359/ 里造：calibration 三份（含空文件）、battle_logs 嵌套与中文名、diagnostics 嵌套与空子目录；跑完删掉）

## 各情形

| 情形 | 原返回 | 结论 | 包内文件 | 缺 | 多 | 内容不同 | 重复 | 空目录没目录项 | 原返回 = 文件数 | 原件不变 |
|---|---:|---|---:|---|---|---|---|---|---|---|
| 嵌套 + 中文名 + 空文件 + 空子目录 | 6 | ok | 6 | — | — | — | — | diagnostics/pinned/ | 是 | 是 |
| 空目录 + 缺目录 | 0 | empty | 0 | — | — | — | — | — | 是 | 是 |
| 两个同名目录（父目录不同） | 3 | mismatch | 3 | — | — | calibration/runs.jsonl | calibration/runs.jsonl | — | 是 | 是 |
| 目标位置被目录占住 | -1 | failed | 0 | battle_logs/run-a/0001.json，battle_logs/run-a/战斗记录.json，calibration/empty.jsonl，calibration/runs.jsonl，calibration/snapshots.jsonl，diagnostics/battles/b1/info.json | — | — | — | diagnostics/pinned/ | 否 | 是 |

## 第一行的包内条目（读包列出的原样）

- `calibration/`
- `calibration/`
- `calibration/empty.jsonl`（0 字节）
- `calibration/runs.jsonl`（20 字节）
- `calibration/snapshots.jsonl`（24 字节）
- `battle_logs/`
- `battle_logs/`
- `battle_logs/run-a/`
- `battle_logs/run-a/0001.json`（13 字节）
- `battle_logs/run-a/战斗记录.json`（13 字节）
- `diagnostics/`
- `diagnostics/`
- `diagnostics/battles/b1/`
- `diagnostics/battles/b1/info.json`（2 字节）

读包时目录项会按文件路径补出（顶层目录项因此列两次），里层空目录 `diagnostics/pinned/` 没有条目。
同名目录那一包：`calibration/runs.jsonl` 有两条，按名字读出来的是 `A`（源里两份分别是 `A`、`BB`）。

隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变 · 各行结论 合预期
