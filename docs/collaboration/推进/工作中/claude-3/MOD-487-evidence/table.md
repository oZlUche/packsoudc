# MOD-487 证据

基线 be986b0e5。台架：RingMapConfig.sample(5) 种子 3，出生点第一个邻点。

| 命令（--spec=） | 退出码 | 宿主 option_state | 查询先后 | 副本 choose |
|---|---|---|---|---|
| `{"c":[["a",false,"need A"],["b",false,"need B"]],"o":[["x","no X"]]}` | 0 | 否「need A」 | check:a, describe:a | 假，事件仍挂 |
| `{"c":[["a",true,"A"]],"o":[["x","no X"],["y","no Y"]]}` | 0 | 否「no X」 | check:a, blocked:x | 假，事件仍挂 |
| `{"c":[["a",false,""]],"o":[["x","no X"]]}` | 0 | 是（空原因）；独立账：否 | check:a, describe:a | 真，执行 apply:x，事件了结 |
| `{"c":[["a",false,"need A"]]}` + `--off` | 0 | 否「need A」；独立账空 | check:a, describe:a | 假 |
| `--spec=nope` | 2 | `M487 bad_arg` | | |
| `tests/run_tests.gd -- tests/run/test_mod_487_event_lock_order.gd` | 0 | 通过 43 项断言 | | |

命令：`godot --headless --path . -s res://tools/mod_487_event_lock_order.gd -- --spec=JSON [--off]`
