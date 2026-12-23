# MOD-559 证据表

工具：`godot --headless --path . -s res://tools/mod_559_leave_listeners.gd -- --case=NAME [--seed=N] [--off]`（通用局：自由模式、无进阶、无角色；原入口 `RunState.step_to`）。

监听（每一局都一样，按连接顺序）：见第一行「监听」列。离点差异 = 入口前 → 离点那一刻（原监听都跑完，leaving 末尾追加的只读快照）；走完差异 = 离点那一刻 → 走完。

| 命令 | 监听 | 起→目标 | 入口放行（离点） | 走成 | 二次拒绝 | refused | 离点差异 | 走完差异 | 离点时目标合法 | 物品归属 | 退出 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `--case=plain` | Safe → NodeStorage → Altar | 3→2 | True | True | False | — | — | at,clock,target_ok,cost | True | — | 0 |
| `--case=ground` | Safe → NodeStorage → Altar | 3→2 | True | True | False | — | ground,kept | at,clock,target_ok,cost | True | {"1": ["kept@3"], "2": ["kept@3"]}；重访 {"1": ["ground"], "2": ["ground"]} | 0 |
| `--case=storage_off` | Safe → NodeStorage → Altar | 3→2 | True | True | False | — | — | at,clock,target_ok,cost,ground,kept | True | {"1": ["kept@3"]} | 0 |
| `--case=trade` | Safe → NodeStorage → Altar | 3→21 | True | True | False | — | shop,ground,kept | at,clock,target_ok,cost | True | {"1": ["shop"], "12": ["kept@30"]} | 0 |
| `--case=battle` | Safe → NodeStorage → Altar | 3→2 | False | False | False | — | — | — | — | — | 0 |
| `--case=ransom` | Safe → NodeStorage → Altar | 3→2 | False | False | False | — | — | — | — | — | 0 |
| `--case=far` | Safe → NodeStorage → Altar | 3→0 | False | False | False | not_adjacent | — | — | — | — | 0 |
| `--case=inject` | Safe → NodeStorage → Altar | 3→2 | True | False | True | not_adjacent | roads,roads_md5,target_ok,cost | — | False | — | 0 |
| `--case=plain --seed=11` | Safe → NodeStorage → Altar | 3→2 | True | True | False | — | — | at,clock,target_ok,cost | True | — | 0 |
| `--case=ground --seed=23` | Safe → NodeStorage → Altar | 4→13 | True | True | False | — | ground,kept | at,clock,target_ok,cost | True | {"1": ["kept@4"], "2": ["kept@4"]}；重访 {"1": ["ground"], "2": ["ground"]} | 0 |
| `--case=plain --off` | 关（set） | 3→2 | — | True | — | — | — | — | — | — | 0 |
| `--case=x` | — | — | — | — | — | — | — | — | — | bad_arg | 2 |
| `--case=plain --seed=0` | — | — | — | — | — | — | — | — | — | bad_arg | 2 |

trade：先走到商店点（种子 7 是点 30）开店，再把自己地上的一件放上他的棋盘、他的一件拿到地上；离点时会话关、桌面退回。inject 是阳性对照（注入一个删掉目标路的 leaving 监听），不是实局复现。原始输出见同目录 `tool.txt`。
