# MOD-359 接口

`const Q := preload("res://core/run/mod_359/mod359_archive_check.gd")`（class_name `Mod359ArchiveCheck`）

| 调用 | 返回 | 说明 |
|---|---|---|
| `Q.inventory(dirs)` | `{entries: {相对路径 → {md5, size}}, empty_dirs, roots, missing, clashes, dup_paths}` | 相对路径写法同原打包（顶层目录名 + 里面的路径） |
| `Q.fingerprint(dirs)` | String | 路径 + 摘要 + 修改时间，核原件不变 |
| `Q.reopen(zip_path)` | `{opened, files, dirs, names, dups}` | ZIPReader 重开；目录项去重（读包会按路径补出上层目录），重复只算文件 |
| `Q.check(out_path, dirs)` | `{count, verdict, missing, extra, differ, dups, lost_dirs, root_dirs, count_same, file_entries, source_same, inventory, archive}` | 调原 `DataExport.pack`；verdict = ok / empty / failed / mismatch |

只打调用方给的目录；不碰默认 DIRS 指向的真实数据，不上传。设置页入口接不接、空包与失败怎么提示玩家归一线。
