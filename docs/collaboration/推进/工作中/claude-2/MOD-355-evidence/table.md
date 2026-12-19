# MOD-355 对照表

`godot --headless --path . --script res://tools/mod_355_sample_admission.gd -- --table`（自造目录 user://test_mod355/all/，三种文件各一份，跑完删掉；不给物品库）

## snapshots.jsonl

| 行 | 内容 | 结论 | 原因 | 同第几行 | 归局 |
|---:|---|---|---|---:|---|
| 1 | run-a 第 1 步 | kept | — | — | run-a（run_id） |
| 2 | 同第 1 行 | duplicate | — | 1 | run-a（run_id） |
| 3 | 坏 JSON | bad_line | — | — | — |
| 4 | run-a 第 1 步换了内容 | excluded | conflict | 1 | run-a（run_id） |
| 5 | run-a 第 2 步（git:bbb） | kept | — | — | run-a（run_id） |
| 6 | run-b 第 1 步（同种子 7） | kept | — | — | run-b（run_id） |
| 7 | run-c 第 1 步 | kept | — | — | run-c（run_id） |
| 8 | 老格式、没局标识 | kept | — | — | no_run |
| 9 | schema 99 | excluded | unknown_schema | — | run-a（run_id） |
| 10 | run-d（真人） | kept | — | — | run-d（run_id） |

计数：有效 6 · 坏行 1 · 重复 1 · 排除 2 {"conflict":1,"unknown_schema":1} · 筛掉 0；与原审计 一致

## runs.jsonl

| 行 | 内容 | 结论 | 原因 | 同第几行 | 归局 |
|---:|---|---|---|---:|---|
| 1 | run-a 结局 | kept | — | — | run-a（run_id） |
| 2 | run-c 结局缺 outcome | excluded | missing_field | — | run-c（run_id） |
| 3 | run-d 结局（真人） | kept | — | — | run-d（run_id） |

计数：有效 2 · 坏行 0 · 重复 0 · 排除 1 {"missing_field":1} · 筛掉 0；与原审计 一致

## assumptions.jsonl

| 行 | 内容 | 结论 | 原因 | 同第几行 | 归局 |
|---:|---|---|---|---:|---|
| 1 | run-a 第 1 场 | kept | — | — | run-a（run_id） |
| 2 | 只写 battle_id run-a:2 | kept | — | — | run-a（battle_prefix） |
| 3 | 都没写 | kept | — | — | no_run |
| 4 | run-z 第 1 场 | kept | — | — | run-z（run_id） |
| 5 | 同第 1 行 | duplicate | — | 1 | run-a（run_id） |

计数：有效 4 · 坏行 0 · 重复 1 · 排除 0 {} · 筛掉 0；与原审计 一致

## 归局

| 局 | 快照 | 结局 | 战斗 | 靠前缀 | 构建 | 种子 |
|---|---:|---:|---:|---:|---|---|
| run-a | 2 | 1 | 2 | 1 | git:aaa, git:bbb | 7 |
| run-b | 1 | 0 | 0 | 0 | git:aaa | 7 |
| run-c | 1 | 0 | 0 | 0 | git:aaa | 9 |
| run-d | 1 | 1 | 0 | 0 | git:aaa | 8 |
| run-z | 0 | 0 | 1 | 0 | git:aaa | 7 |

- 归不回局：[{"kind":"snapshots","line":8},{"kind":"assumptions","line":3}]
- 同种子多局：{"7":["run-a","run-b","run-z"]}
- 没结局：["run-b","run-c"]；有结局没快照：[]；只有战斗行：["run-z"]；同局跨构建：["run-a"]
- 原记录链：{"result_without_snapshots":0,"runs_with_result":2,"runs_with_snapshots":4,"snapshots_without_result":2,"step_regressions":0}（一致）

## 分母（按构建）

| 构建 | 快照 | 结局 | 战斗 | 完整局 |
|---|---:|---:|---:|---:|
| git:aaa | 5 | 2 | 4 | 1 |
| git:bbb | 1 | 0 | 0 | 0 |

## 分母（按来源）

| 来源 | 快照 | 结局 | 战斗 |
|---|---:|---:|---:|
| auto | 5 | 1 | 4 |
| human | 1 | 1 | 0 |

输入文件未改：是

## 退出码

| 参数 | 退出码 | 严重 | 警告 |
|---|---:|---|---|
| `{}` | 0 | mixed_builds, snapshots:bad_lines, snapshots:unknown_schema, snapshots:conflict | mixed_sources, snapshots:duplicates, assumptions:duplicates |
| `{"strict":true}` | 2 | mixed_builds, snapshots:bad_lines, snapshots:unknown_schema, snapshots:conflict | mixed_sources, snapshots:duplicates, assumptions:duplicates |
| `{"allow_mixed":true,"strict":true}` | 2 | snapshots:bad_lines, snapshots:unknown_schema, snapshots:conflict | mixed_builds, mixed_sources, snapshots:duplicates, assumptions:duplicates |

隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变 · 与原审计 一致
