# MOD-554 证据表

工具：`godot --headless --path . -s res://tools/mod_554_ground_warn_move.gd -- --case=NAME [--off]`（真实 `game.tscn`，种子 7，标准行装，设置在隔离目录，每一下之间过真实帧）。

| 命令 | 清单 件/个/按件价/按个价 | 弹窗数字（件、价） | 结果 | 扣点 | 物品去向 | 退出 |
|---|---|---|---|---|---|---|
| `--case=empty` | 0/0/0/0 | 没弹 | click_a at=2<br>go at=2 warn_open=false | 1 | {} | 0 |
| `--case=stack` | 2/4/10/20 | 开 [2, 10] | click_a at=3<br>go at=2 warn_open=false | 1 | {"7": "kept@3", "8": "kept@3"} | 0 |
| `--case=other_node` | 1/1/5/5 | 没弹 | step_a_then_click at=1 due=false | 2 | {"7": "kept@3"} | 0 |
| `--case=adjacent` | 1/1/5/5 | 开 [1, 5] | click_a at=3<br>go at=2 warn_open=false | 1 | {"7": "kept@3"} | 0 |
| `--case=multi` | 1/1/5/5 | 开 [1, 5] | click_b at=3<br>go at=1 history_tail=[3, 2, 1] | 2 | {"7": "kept@3"} | 0 |
| `--case=unreachable_never` | 1/1/5/5 | 开 [1, 5] | click_far at=3<br>never_go at=3 pref=false file_pref=false | 0 | {"7": "here@3"} | 0 |
| `--case=never_cancel` | 1/1/5/5 | 开 [1, 5]；开 [1, 5] | click_a<br>stay at=3 pref=true file_pref=true<br>click_again | 0 | {"7": "here@3"} | 0 |
| `--case=never_go` | 1/1/5/5 | 开 [1, 5] | click_a<br>go at=2 pref=false file_pref=false | 1 | {"7": "kept@3"} | 0 |
| `--case=repeat` | 1/1/5/5 | — | click_x3 at=3 popups=1<br>stay_then_reopen_same_frame name="GroundWarn2" warn_open=false<br>after_frames name="GroundWarn2" warn_open=false | 0 | {"7": "here@3"} | 0 |
| `--case=stack --off` | 关（set） | 开 [2, 10] | click_a at=3<br>go at=2 warn_open=false | 1 | {"7": "kept@3", "8": "kept@3"} | 0 |
| `--case=nope` | — | — | bad_arg | — | — | 2 |
| `（无参数）` | — | — | bad_arg | — | — | 2 |

起点 3，相邻 a = 2；multi 目标 1 经 2；unreachable_never 目标 0（walk_path 空、不相邻）。

原始输出见同目录 `tool.txt`。
