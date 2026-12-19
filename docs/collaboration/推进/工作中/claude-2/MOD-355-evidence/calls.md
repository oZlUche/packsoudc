# MOD-355 接口

`const Q := preload("res://core/run/mod_355/mod355_sample_admission.gd")`（class_name `Mod355SampleAdmission`）

| 调用 | 返回 | 说明 |
|---|---|---|
| `Q.fingerprint(dir)` | `{kind → md5}` | 核输入文件未改 |
| `Q.lines_of(path, kind, opts, items)` | `[{line, verdict, reason, identity, run, seed, group, source, same_as, row}]` | 照原 _audit_file 的规则与顺序逐行重判；`same_as` = 重复的首行 / 冲突时先留下的行 |
| `Q.run_of(row)` | `{run, by}` | by = run_id / battle_prefix（battle_id「局:序号」取局）/ no_run |
| `Q.scan(dir, opts = {}, items = null)` | `{files, runs, orphans, seeds_shared, no_outcome, no_snapshots, mixed_runs, battles_unattached, groups, sources, exit_code, severe, warnings, original_chains, chains_same, unchanged}` | 原 `DataAudit.run` 一起跑，逐文件对账（`files[kind].same`）、记录链对账（`chains_same`） |

`opts` 同原审计（build / chapter / character / source / strict / allow_mixed）。只读；不改记录器与原审计。正式宿主（tools/audit_balance_data.gd）接不接、报告措辞归一线。
