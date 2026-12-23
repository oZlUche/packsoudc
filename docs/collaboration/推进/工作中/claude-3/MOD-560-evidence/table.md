# MOD-560 证据表

工具：`godot --headless --path . -s res://tools/mod_560_relocate_gates.gd -- --case=NAME [--seed=N] [--off]`（通用局：自由模式；两份同种子同准备的副本分别走 `step_to(to)` 与 `relocate(原解析器解出的这一步意图)`）。

准入：entry = 宿主入口直接拒（不离点、不发 refused）；travel = 旅程拒（发 refused）；moved = 动了；held = 动了但进点挂起。

## 直接调用对照

| 命令 | step_to | relocate | 不同的项 | 退出 |
|---|---|---|---|---|
| `--case=on_map` | moved；refused —；离点 1；stepped step；扣 1；后 at 2 待战 False 待付 False 挂起 False | moved；refused —；离点 1；stepped relocate；扣 1；后 at 2 待战 False 待付 False 挂起 False | stepped | 0 |
| `--case=off_map` | entry；refused —；离点 0；stepped —；扣 0；后 at 3 待战 False 待付 False 挂起 False | entry；refused —；离点 0；stepped —；扣 0；后 at 3 待战 False 待付 False 挂起 False | — | 0 |
| `--case=battle` | entry；refused —；离点 0；stepped —；扣 0；后 at 3 待战 True 待付 False 挂起 False | moved；refused —；离点 1；stepped relocate；扣 1；后 at 2 待战 True 待付 False 挂起 False | ok,leaving,stepped,moved,spent,after.at,after.clock | 0 |
| `--case=ransom` | entry；refused —；离点 0；stepped —；扣 0；后 at 3 待战 False 待付 True 挂起 False | moved；refused —；离点 1；stepped relocate；扣 1；后 at 2 待战 False 待付 True 挂起 False | ok,leaving,stepped,moved,spent,after.at,after.clock | 0 |
| `--case=holding` | travel；refused stale；离点 0；stepped —；扣 0；后 at 2 待战 False 待付 False 挂起 True | entry；refused —；离点 0；stepped —；扣 0；后 at 2 待战 False 待付 False 挂起 True | refused | 0 |
| `--case=invalid` | travel；refused not_adjacent；离点 0；stepped —；扣 0；后 at 3 待战 False 待付 False 挂起 False | entry；refused —；离点 0；stepped —；扣 0；后 at 3 待战 False 待付 False 挂起 False | refused | 0 |
| `--case=revisit` | moved；refused —；离点 1；stepped step；扣 1；后 at 3 待战 False 待付 False 挂起 False | moved；refused —；离点 1；stepped relocate；扣 1；后 at 3 待战 False 待付 False 挂起 False | stepped | 0 |
| `--case=battle --seed=11` | entry；refused —；离点 0；stepped —；扣 0；后 at 3 待战 True 待付 False 挂起 False | moved；refused —；离点 1；stepped relocate；扣 1；后 at 2 待战 True 待付 False 挂起 False | ok,leaving,stepped,moved,spent,after.at,after.clock | 0 |
| `--case=on_map --off` | 关：ok True | ok True | — | 0 |

## 正式入口（事件 / 能力 → relocate）

| 命令 | 入口 | 结果 | 退出 |
|---|---|---|---|
| `--case=earth_walk` | {"from": 3, "targets": 18, "to": 33} | moved；refused —；离点 1；stepped relocate；扣 1；后 at 33 待战 True 待付 False 挂起 False | 0 |
| `--case=retreat` | {"from": 2, "reason": "", "start": 3} | moved；refused —；离点 1；stepped relocate；扣 1；后 at 3 待战 False 待付 True 挂起 False | 0 |
| `--case=teleport` | {"event_node": 2} | moved；refused —；离点 1；stepped relocate；扣 1；后 at 0 待战 False 待付 False 挂起 False | 0 |

## 坏参数

| 命令 | 结果 | — | 退出 |
|---|---|---|---|
| `--case=x` | bad_arg | — | 2 |
| `--seed=3` | bad_arg | — | 2 |

原始输出见同目录 `tool.txt`。
