# MOD-191 证据（代码 1b2b01998，基线 c26bccbeb）

命令：`godot --headless --path . --script res://tests/run_tests.gd -- test_mod_191`（隔离 HOME / XDG_DATA_HOME）→ 退出 0，通过 47 项断言。
邻近：`-- test_run_records_261 test_layering` → 退出 0，2 套件 161 项通过。
警告探针：只见探针自身 INTEGER_DIVISION 一条，本卡新增 0。字符集检查通过（代码里「淘汰」改写为「删掉」，字表没有这两个字）。

| 场景 | 候选 | 原版对照 |
|---|---|---|
| 满 20 行、收藏 2 行、再结算 3 局（真 absorb） | 预览的删除顺序 = 实际删掉的行；收藏的留着；预览不写 | _trim_history |
| 新增一局后拿旧凭据收藏 | stale，什么都不改；新凭据改到原来那一行 | 原版 pin_run(旧下标) 改到别的行 |
| 收藏到上限 19 再收藏 | full | pin_run 也拒 |
| 取消收藏 | 照常 | 同 |
| 关新收藏 | off，旧标记一个不少，取消照常；已收藏再收藏报 same | 原版无开关 |
| 坏值 | bad_value，只停新收藏 | — |
| 同名（没局号同第几局） | ambiguous 不改 | 原版按下标 |
| 内容变了 | changed | — |
| 写失败 | save_failed，撤回这一行，同一凭据再试成功 | 原版不撤回 |
| 结算凭据 | settled_runs、runs 不变 | — |
| 切档 | A 档凭据到 B 档对不上，不改 | — |
| 读回两轮（MetaSave） | 行序、收藏在，读回后旧凭据仍对得上同一行，可按它取消 | — |

未测：记录窗口的实际点星（界面归一线）；回放文件本模块不读不写。
