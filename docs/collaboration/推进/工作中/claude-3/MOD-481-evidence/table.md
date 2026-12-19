# MOD-481 证据

基线 be986b0e5。通用样本：局外 m481_m1（t_a）；地图 m481_p1（t_a）、m481_p2（无标签）、m481_p3（t_b）。

| 命令 | 退出码 | 结果 |
|---|---|---|
| `godot --headless --path . -s res://tools/mod_481_event_buff_match.gd -- --tag=t_a --map=m481_p2 --grant=m481_p2` | 0 | 编号中（可选）、标签不中「需要特定的状态」；独立账同 |
| `... --tag=t_a --map=m481_p1 --meta --grant=m481_p1 --remove=m481_p1` | 0 | 标签中（来源局外 m1）；编号不中，原因「需要「数据缺失」」 |
| `... --tag=t_a --map=m481_p1 --meta --off` | 0 | 宿主同上；明细关，独立账为空 |
| `... --tag=t_a` | 2 | `M481 bad_arg` |
| `tests/run_tests.gd -- tests/run/test_mod_481_event_buff_match.gd` | 0 | 通过 36 项断言 |
