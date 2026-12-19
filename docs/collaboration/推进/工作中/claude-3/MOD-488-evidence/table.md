# MOD-488 证据

基线 be986b0e5。命令：`godot --headless --path . -s res://tools/mod_488_event_owned_sources.gd -- ...`

| 参数 | 退出码 | 条件可选 | 局外可见 | 含本局可见 | 预查可给 |
|---|---|---|---|---|---|
| `--ids=m488_u1 --put=m488_u1@run_board` | 0 | 是 | [] | [m488_u1] | 否 |
| `--ids=m488_u1 --put=m488_u1@warehouse` | 0 | 否「条件还没满足」 | [m488_u1] | [m488_u1] | 否 |
| `--ids=m488_u1,m488_u2 --put=m488_u2@market --off` | 0 | 否 | [m488_u2] | [m488_u2] | u1 是 / u2 否；独立账空 |
| `--ids=m488_u1 --no-meta` | 0 | 是 | [] | [] | 是 |
| `--ids=m488_u1 --put=m488_u1@moon` | 2 | `M488 bad_arg` | | | |
| `tests/run_tests.gd -- tests/run/test_mod_488_event_owned_sources.gd` | 0 | 通过 41 项断言 | | | |
