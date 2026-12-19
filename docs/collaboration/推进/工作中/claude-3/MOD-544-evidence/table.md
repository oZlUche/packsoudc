# MOD-544 编辑器删点重用 证据表

工具 `tools/mod_544_editor_route_reuse.gd`，每行一种情形；阶段 = 删点后 / 补点后 / 连边后（有 --link 时）/ 清路线后（有 --clear 时）。

| 参数 | 删 | 新号 | 阶段 | 路线合法 | 失效引用 | 阻断 | 提示 | 分区门一致 |
|---|---|---|---|---|---|---|---|---|
| `--map=hand --kind=middle` | 3 | 3 | deleted | F T | 3:missing | - | edge_length | 1:Y |
| `` | 3 | 3 | added | F T | 3:reborn_same_slot | isolated,reachable | edge_length | 1:Y |
| `--map=hand --kind=middle --link` | 3 | 3 | deleted | F T | 3:missing | - | edge_length | 1:Y |
| `` | 3 | 3 | added | F T | 3:reborn_same_slot | isolated,reachable | edge_length | 1:Y |
| `` | 3 | 3 | linked | T T | 3:reborn_same_slot | - | edge_length | 1:Y |
| `--map=hand --kind=middle --slot=other --link` | 3 | 3 | deleted | F T | 3:missing | - | edge_length | 1:Y |
| `` | 3 | 3 | added | F T | 3:reborn_other_slot | isolated,reachable | edge_length | 1:Y |
| `` | 3 | 3 | linked | T T | 3:reborn_other_slot | - | edge_length | 1:Y |
| `--map=hand --kind=entry --link` | 1 | 1 | deleted | F T | 1:missing | - | edge_length | 1:Y |
| `` | 1 | 1 | added | F T | 1:reborn_same_slot | isolated,reachable | edge_length | 1:Y |
| `` | 1 | 1 | linked | T T | 1:reborn_same_slot | - | edge_length | 1:Y |
| `--map=hand --kind=shared --link` | 7 | 7 | deleted | F F | 7:missing 7:missing | - | edge_length | 1:Y |
| `` | 7 | 7 | added | F F | 7:reborn_same_slot 7:reborn_same_slot | isolated,reachable | edge_length | 1:Y |
| `` | 7 | 7 | linked | T T | 7:reborn_same_slot 7:reborn_same_slot | - | edge_length | 1:Y |
| `--map=hand --kind=gate --link` | 6 | 6 | deleted | T T | - | - | edge_length | 1:Y |
| `` | 6 | 6 | added | T T | - | isolated,reachable | edge_length | 1:Y |
| `` | 6 | 6 | linked | T T | - | - | edge_length | 1:Y |
| `--map=hand --kind=middle --clear --link` | 3 | 3 | deleted | F T | 3:missing | - | edge_length | 1:Y |
| `` | 3 | 3 | added | - | - | isolated,reachable | edge_length | 1:Y |
| `` | 3 | 3 | linked | - | - | - | edge_length | 1:Y |
| `` | 3 | 3 | cleared | - | - | - | edge_length | 1:Y |
| `--map=gen --kind=gate --seed=1` | 17 | 17 | deleted | T T T | - | reachable | zone_content,zone_gate,zone_size | 1:Y |
| `` | 17 | 17 | added | T T T | - | isolated,reachable | coverage,zone_content,zone_gate,zone_size | 1:Y |
| `--map=gen --kind=gate --seed=1 --link` | 17 | 17 | deleted | T T T | - | reachable | zone_content,zone_gate,zone_size | 1:Y |
| `` | 17 | 17 | added | T T T | - | isolated,reachable | coverage,zone_content,zone_gate,zone_size | 1:Y |
| `` | 17 | 17 | linked | T T T | - | - | zone_content,zone_size | 1:Y |
| `--map=gen --kind=middle --seed=1 --link` | 27 | 27 | deleted | F T T | 27:missing | - | - | 1:Y |
| `` | 27 | 27 | added | F T T | 27:reborn_same_slot | isolated,reachable | coverage | 1:Y |
| `` | 27 | 27 | linked | T T T | 27:reborn_same_slot | - | - | 1:Y |
| `--map=gen --kind=shared --seed=1 --link` | 0 | -1 | deleted | F T F | 0:missing 0:missing | goals | - | 1:Y |
| `` | 0 | -1 | added | F T F | 0:missing 0:missing | goals | - | 1:Y |
| `` | 0 | -1 | linked | F T F | 0:missing 0:missing | goals | - | 1:Y |
| `--map=hand --kind=middle --link --off` | - | - | 开关关：只出 {"own":"off"}，不读编辑器 | - | - | - | - | EXIT 0 |
| `--map=hand` | - | - | bad_arg | - | - | - | - | EXIT 2 |
| `--map=moon --kind=middle` | - | - | bad_arg | - | - | - | - | EXIT 2 |
