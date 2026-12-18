# MOD-284 证据

| 项 | 命令 | 结果 |
|---|---|---|
| 本卡测试 | `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_284_draw` | 26 项通过，EXIT 0 |
| 邻近 | `... -- test_portals test_ring_map_generator test_map_walk_277 test_layering` | 919 项通过 |
| 警告 | 收集器 + `check_scripts --remote-debug`，加探针 | 只见探针 `INTEGER_DIVISION` 一条 |
| 字表 | 对 `assets/fonts/charset.txt` | 无缺字 |

| 小图 | 路口 | 单独的线 |
|---|---|---|
| 两组共边（3 号 tier 2） | 三岔 [1,2,3] | 0:1、0:2 |
| 两组共边（同档） | 三岔 [0,1,2] | 1:3、2:3 |
| 只共顶点 | [0,1,2]、[2,3,4] | 无 |
| 相交不连通 | 无 | 0:1、2:3 |
| 链 | 无 | 4 条 |
| K4 | 四岔 [0,1,2,3] | 无 |
| 两普通 + 一传送 | 无 | 3 条（传送照画） |
| K4 关合并 | 无 | 6 条 |
