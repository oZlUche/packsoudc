# MOD-526 独立进程对照

每例：造出的情形，宿主连边尝试（阶段 起点→目标 新增边），独立账开始 / 结束的孤点与岛，回接每轮（可达数、未达点、本轮接上），一致，最终校验失败项。

| 参数 | 退出 | 情形 | 尝试 | 开始 → 结束 | 回接各轮 | 一致 | 校验 |
|---|---|---|---|---|---|---|---|
| `--kind=none --seed=1` | 0 | {} | 无 | {"islands": [], "lone": []} → {"islands": [], "lone": []} | 37 [] [] | True | 通过 |
| `--kind=strand --seed=1` | 0 | {"node": 2, "删边": 4} | rescue 2→1 ["1:2"] | {"islands": [], "lone": [2]} → {"islands": [], "lone": []} | 37 [] [] | True | 通过 |
| `--kind=join --seed=4 --k=1` | 0 | {"max": 7, "moved": [19, 1], "node": 11, "zone": 1, "删边": 4} | rescue 11→10 []；rescue 11→19 ["11:19"] | {"islands": [], "lone": [11]} → {"islands": [], "lone": []} | 38 [] [] | True | 通过 |
| `--kind=full --seed=2` | 0 | {"max": 8, "moved": [29, 23, 13, 14], "node": 22, "zone": 1, "删边": 4} | 无 | {"islands": [], "lone": [22]} → {"islands": [], "lone": [22]} | 39 [22] [] | True | {"coverage": 1, "isolated": 1, "reachable": 1, "zone_connected": 1, "zone_gate": 1} |
| `--kind=join --seed=2` | 0 | {"max": 9, "moved": [29, 23, 13, 14], "node": 22, "zone": 1, "删边": 4} | rescue 22→29 ["22:29"] | {"islands": [], "lone": [22]} → {"islands": [], "lone": []} | 40 [] [] | True | {"zone_connected": 1, "zone_gate": 1} |
| `--kind=full --seed=1` | 0 | {"max": 7, "moved": [15, 24, 23, 6], "node": 16, "zone": 1, "删边": 6} | rescue 16→7 ["7:16"] | {"islands": [], "lone": [16]} → {"islands": [], "lone": []} | 37 [] [] | True | 通过 |
| `--kind=pair --seed=1` | 0 | {"pairs": [[2, 3]], "删边": 5} | reconnect 2→1 ["1:2"] | {"islands": [[2, 3]], "lone": []} → {"islands": [], "lone": []} | 35 [2, 3] [2, 1]；37 [] [] | True | 通过 |
| `--kind=two --seed=1` | 0 | {"pairs": [[2, 3], [5, 6]], "删边": 10} | reconnect 2→1 ["1:2"]；reconnect 5→4 ["4:5"] | {"islands": [[2, 3], [5, 6]], "lone": []} → {"islands": [], "lone": []} | 33 [2, 3, 5, 6] [2, 1]；35 [5, 6] [5, 4]；37 [] [] | True | 通过 |
| `--kind=pair --seed=1 --k=1` | 0 | {"pairs": [[2, 10]], "删边": 7} | rescue 1→2 ["1:2"]；reconnect 1→11 ["10:11", "1:10", "1:11", "2:11"] | {"islands": [[2, 10]], "lone": [1]} → {"islands": [], "lone": []} | 34 [1, 2, 10] [1, 11]；37 [] [] | True | 通过 |
| `--kind=cut --seed=1` | 0 | {"members": [8, 9, 17], "zone": 1, "删边": 4} | 无 | {"islands": [[8, 9, 17]], "lone": []} → {"islands": [[8, 9, 17]], "lone": []} | 34 [8, 9, 17] [] | True | {"reachable": 1, "zone_gate": 1} |
| `--kind=cut --seed=2` | 0 | {"members": [30, 31, 36, 37], "zone": 1, "删边": 7} | 无 | {"islands": [[30, 31, 36, 37]], "lone": []} → {"islands": [[30, 31, 36, 37]], "lone": []} | 36 [30, 31, 36, 37] [] | True | {"reachable": 1, "zone_gate": 1} |
| `--kind=pair --seed=1 --off` | 0 | {"pairs": [[2, 3]], "删边": 5} | reconnect 2→1 ["1:2"] | 关 | | | {} |
| `--kind=nope --seed=1` | 2 | bad_arg | | | | | |
| `--kind=pair` | 2 | bad_arg | | | | | |
