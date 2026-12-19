# MOD-497 证据

基线 be986b0e5。手搭小图，每次实走用新副本。命令：`godot --headless --path . -s res://tools/mod_497_parallel_road.gd -- ...`（路 = 起,止,单行,种类,费用）。

| 参数 | 退出码 | 目标表 | 仅相连第一条 | 实走那条 | 意图与费用 | 实走 | 独立账 |
|---|---|---|---|---|---|---|---|
| `--nodes=2 --edge=2,1,1,,3 --edge=1,2,0,,1 --at=1 --to=2` | 0 | [2] | 0 | 1 | step 1 | 到 2，花 1，探索 1 | 一致 |
| `--nodes=2 --edge=2,1,1,,3 --at=1 --to=2` | 0 | [] | 0 | -1 | - -1 | 拒绝 not_adjacent，留在 1 | 一致 |
| `--nodes=2 --edge=1,2,0,portal,5 --edge=1,2,0,,2 --at=1 --to=2` | 0 | [2] | 0 | 0 | teleport 5 | 到 2，花 5，探索 0 | 一致 |
| `--nodes=2 --edge=1,2,0,,2 --edge=1,2,0,portal,5 --at=1 --to=2` | 0 | [2] | 0 | 0 | step 2 | 到 2，花 2，探索 1 | 一致 |
| `--nodes=2 --edge=1,2,0,,4 --edge=2,1,0,,1 --at=1 --to=2 --seen=2` | 0 | [2] | 0 | 0 | step 4 | 到 2，花 4，探索 0 | 一致 |
| `--nodes=3 --edge=1,3,0,portal,0 --at=1 --to=3` | 0 | [3] | 0 | 0 | teleport 0 | 到 3，花 0，探索 0 | 一致 |
| `--nodes=3 --edge=1,2,0,,2 --at=1 --to=3` | 0 | [2] | -1 | -1 | - -1 | 拒绝 not_adjacent，留在 1 | 一致 |
| `--nodes=2 --edge=1,2,0,,2 --edge=2,1,1,portal,7 --at=2 --to=1 --reload` | 0 | [1] | 0 | 0 | step 2 | 到 1，花 2，探索 1；存读后花 2 | 一致 |
| `--nodes=2 --edge=1,2,0,,2 --at=1 --to=2 --off` | 0 | [2] | 0 | 0 | step 2 | 到 2，花 2，探索 1 | 一致 |
| `--nodes=2 --edge=1,2,0,road,2 --at=1 --to=2` | 2 | `M497 bad_arg` | | | | | |
| `--nodes=2 --at=1` | 2 | `M497 bad_arg` | | | | | |
| `tests/run_tests.gd -- tests/run/test_mod_497_parallel_road.gd` | 0 | 通过 56 项断言 | | | | | |
