# MOD-502 证据

基线 be986b0e5。命令：`godot --headless --path . -s res://tools/mod_502_map_roundtrip.gd -- ...`，不写存档。

| 参数 | 退出码 | 输出 |
|---|---|---|
| `--case=content` | 0 | `{"back": "{\"keyed\": {\"3\": 1},\"loot\": [1, 2, {\"w\": 4}],\"mult\": 2,\"rate\": 0.5}", "diff": ["host .mult:float→int", "host .loot[1]:float→int", "host .loot[2].w:float→int", "json .keyed.3<key>:int→String"], "expect_same": true}` |
| `--case=bounds` | 0 | `{"back": "{\"at\": 9e+15,\"ibig\": 1e+16,\"negz\": 0,\"under\": 8999999999999998}", "diff": ["host .under:float→int", "host .ibig:int→float", "host .negz:float→int"], "expect_same": true}` |
| `--case=produce` | 0 | `{"back": "{\"herb\": 2.0,\"ore\": 1.5,\"wood\": 1.0}", "diff": ["host .wood:int→float"]}` |
| `--case=null_produce` | 0 | 宿主脚本出错：Invalid call. Nonexistent 'float' constructor. |
| `--case=null_produce` | 0 | `{"node_null": true}` |
| `--case=legacy` | 0 | `{"back": {"content": {}, "content_seed": 0, "danger": 1, "erosion_band": 0, "id": 6, "layout": {}, "state": 0, "tier": 2, "type": "", "zone": 0}}` |
| `--case=real --seed=3` | 0 | `{"diff_count": {"host": 0, "json": 0}, "edges": 70, "first": [], "nodes": 40, "produce_nodes": 0, "seed": 3, "stable": true}` |
| `--case=real --seed=11` | 0 | `{"diff_count": {"host": 0, "json": 0}, "edges": 73, "first": [], "nodes": 40, "produce_nodes": 0, "seed": 11, "stable": true}` |
| `--case=content --off` | 0 | `{"back": "{\"keyed\": {\"3\": 1},\"loot\": [1, 2, {\"w\": 4}],\"mult\": 2,\"rate\": 0.5}", "diff": [], "expect_same": true}` |
| `--case=nope` | 2 | `M502 bad_arg` |
| `--case=real --seed=x` | 2 | `M502 bad_arg` |
| `tests/run_tests.gd -- tests/run/test_mod_502_map_roundtrip.gd` | 0 | 通过 47 项断言 |
