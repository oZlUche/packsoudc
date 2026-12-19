# MOD-517 证据

基线 6dd4aa4b3。主档 = A 局（111、ale、stampA），上一份 = B 局（222、2 件 antidote_kit、stampB）。命令：`godot --headless --path . -s res://tools/mod_517_prev_report.gd -- ...`，隔离目录 user://mod517/tool/。

| 参数 | 退出码 | 资金 | 棋盘 | prev_used | 内容标记 | 打捞 | 独立账取 | 原文件未变 |
|---|---|---|---|---|---|---|---|---|
| `--main=good --prev=good` | 0 | 111 | ['ale'] | False | stampA | [] | main | 是 |
| `--main=missing --prev=good` | 0 | 222 | ['antidote_kit', 'antidote_kit'] | True | stampB | [] | prev | 是 |
| `--main=trunc --prev=good` | 0 | 222 | ['antidote_kit', 'antidote_kit'] | True | stampB | [] | prev | 是 |
| `--main=nochap --prev=good` | 0 | 222 | ['antidote_kit', 'antidote_kit'] | True | stampB | [] | prev | 是 |
| `--main=nochap --prev=nochap` | 0 | 空 | [] | False | - | ['bag_leather', 'ale'] | 都不能用 | 是 |
| `--main=trunc --prev=nochap` | 0 | 空 | [] | False | - | [] | 都不能用 | 是 |
| `--main=missing --prev=missing` | 0 | 空 | [] | False | - | [] | 都不能用 | 是 |
| `--main=trunc --prev=good --no-report` | 0 | 222 | ['antidote_kit', 'antidote_kit'] | - | - | - | prev | 是 |
| `--main=good --prev=good --off` | 0 | 111 | ['ale'] | False | stampA | [] | - | 是 |
| `--main=bad --prev=good` | 2 | `M517 bad_arg` | | | | | | |
| `--main=good` | 2 | `M517 bad_arg` | | | | | | |
| `tests/run_tests.gd -- tests/run/test_mod_517_prev_report.gd` | 0 | 通过 43 项断言 | | | | | | |
