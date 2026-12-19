# MOD-535 独立进程对照

每例：放下的出口与喘气处（哪一步放、哪一步被改走），结论第一次改变的那一步与节点，偏好未满足项（沿路往前超步、相邻路线没有共用撤离点、放下又被改走），独立账推出的校验项与宿主校验是否一致；实图另列重跑 = 真实生成与整图校验。扫描只列有反例或拒图的种子数。

| 参数 | 退出 | 放下与去留 | 首个改变 | 偏好未满足 | 校验项一致 | 宿主校验 | 实图 |
|---|---|---|---|---|---|---|---|
| `--small=shared_ok` | 0 | 2=rest@start；6=rest@start；7=extract@extracts；11=extract@extracts | extracts 节点[7, 11] | [] | True | 通过 |  |
| `--small=shared_missing` | 0 | 3=rest@start；7=rest@start；9=extract@extracts；11=extract@extracts | extracts 节点[9, 11] | [["pair_no_shared", [0, 1]]] | True | 通过 |  |
| `--small=shared_missing --seed=3` | 0 | 3=rest@start；7=rest@start；11=extract@extracts；12=extract@extracts | extracts 节点[11, 12] | [["pair_no_shared", [0, 1]]] | True | 通过 |  |
| `--small=retype_ok` | 0 | 3=rest@start；7=rest@start 改走于 adjacency→battle；9=extract@start；11=extract@start；12=rest@start | adjacency 节点[7] | [["route_dir", 1, "rest", 1048576], ["pair_no_shared", [0, 1]], ["lost", 7, "rest", ["adjacency", "battle"]]] | True | 通过 |  |
| `--small=retype_fail` | 0 | 3=rest@start；7=rest@start 改走于 adjacency→battle；9=extract@start；11=extract@start | adjacency 节点[7] | [["route_dir", 1, "rest", 1048576], ["pair_no_shared", [0, 1]], ["lost", 7, "rest", ["adjacency", "battle"]]] | True | {"coverage": 1} |  |
| `--small=danger_hi` | 0 | 3=rest@start；7=rest@start；9=extract@start；11=extract@start | 无 | [["pair_no_shared", [0, 1]]] | True | 通过 |  |
| `--small=danger_lo` | 0 | 3=rest@start；7=rest@start；9=extract@start；11=extract@start | 无 | [["route_dir", 1, "rest", 3], ["pair_no_shared", [0, 1]]] | True | {"coverage": 1} |  |
| `--small=danger_rest` | 0 | 3=rest@start；7=rest@start；9=extract@start；11=extract@start；13=rest@start | 无 | [["pair_no_shared", [0, 1]]] | True | {"haven": 1} |  |
| `--small=no_supply` | 0 | 9=extract@start；11=extract@start | 无 | [["route_dir", 0, "rest", 1048576], ["route_dir", 1, "rest", 1048576], ["pair_no_shared", [0, 1]]] | True | {"coverage": 1} |  |
| `--small=off_route` | 0 | 9=rest@start；11=extract@start；12=extract@start | 无 | [["route_dir", 0, "rest", 1048576], ["route_dir", 1, "rest", 1048576], ["pair_no_shared", [0, 1]]] | True | 通过 |  |
| `--real=4` | 0 | 25=extract@ends；24=shop@exit_shops；18=rest@havens；23=rest@havens；29=shop@havens；32=rest@havens；36=shop@havens；22=extract@extracts | ends 节点[25] | [["pair_no_shared", [1, 2]]] | True | 通过 | 重跑一致 True，整图 通过 |
| `--real=30` | 0 | 22=extract@ends；23=shop@exit_shops；13=rest@havens；25=shop@havens；26=rest@havens；29=rest@havens；33=shop@havens | ends 节点[22] | [] | True | {"extract_band": 1} | 重跑一致 True，整图 {"extract_band": 1} |
| `--real=9 --rings=7` | 0 | 45=extract@ends；46=shop@exit_shops；21=rest@havens；30=rest@havens；37=rest@havens；50=shop@havens；57=shop@havens；51=rest@coverage | ends 节点[45] | [["route_dir", 0, "shop", 7], ["route_dir", 1, "shop", 9], ["route_dir", 2, "shop", 8], ["pair_no_shared", [0, 1]], ["pair_no_shared", [2, 0]]] | True | {"extract_band": 1} | 重跑一致 True，整图 {"extract_band": 1} |
| `--scan=1-200 --rings=5` | 0 | 生成 199 张 | | {"route_dir": 156, "重跑不同": 0, "校验项不一致": 0, "pair_no_shared": 165, "拒图:zone_missing": 9, "放行且缺共用口": 152, "拒图:extract_band": 6, "未生成": 1} | | | |
| `--small=shared_ok --off` | 0 | 关 | | | | 通过 | |
| `--small=nope` | 2 | bad_arg | | | | | |
| `--real=4 --scan=1-3` | 2 | bad_arg | | | | | |

## 实图扫描（种子 1～200，各环数）

```
4 195 {'same_false': 0, 'match_false': 0, 'pair_no_shared': 148, 'pass_noshared': 121, 'gen:zone_missing': 27, 'route_dir': 23, 'notbuilt': 5, 'gen:extract_band': 8}
5 199 {'same_false': 0, 'match_false': 0, 'route_dir': 156, 'pair_no_shared': 165, 'gen:zone_missing': 9, 'pass_noshared': 152, 'gen:extract_band': 6, 'notbuilt': 1}
6 195 {'same_false': 0, 'match_false': 0, 'pair_no_shared': 176, 'route_dir': 181, 'gen:extract_band': 41, 'pass_noshared': 130, 'notbuilt': 5, 'gen:zone_missing': 6}
7 197 {'same_false': 0, 'match_false': 0, 'pair_no_shared': 185, 'route_dir': 197, 'pass_noshared': 163, 'gen:extract_band': 21, 'notbuilt': 3, 'gen:reachable': 1}
8 199 {'same_false': 0, 'match_false': 0, 'pair_no_shared': 155, 'route_dir': 199, 'pass_noshared': 151, 'gen:zone_missing': 3, 'gen:extract_band': 1, 'notbuilt': 1}
```

每行：环数、生成成功张数、计数（只计有反例或拒图的种子）。`same_false` = 重跑与真实生成不同，`match_false` = 独立账推出的校验项与宿主不一致，两者全为 0；`pass_noshared` = 整图放行但至少一对相邻路线没有共用撤离点；`route_dir` = 至少一条路线沿路往前到补给超过覆盖步数；放下的出口与喘气处被后续改走（lost）在 1000 张图里一次也没有。
