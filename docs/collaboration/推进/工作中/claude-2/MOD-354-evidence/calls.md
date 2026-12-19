# MOD-354 接口

`const Q := preload("res://core/run/mod_354/mod354_snapshot_roundtrip.gd")`（class_name `Mod354SnapshotRoundtrip`）

| 调用 | 返回 | 说明 |
|---|---|---|
| `Q.live(run)` | `[{uid, id, origin, rot, pinned, bag}]` | 棋盘上实际的装备，顺序同原 `layout_of`（包、随身之物、其他） |
| `Q.fingerprint(run)` | String | 编号 + 定义 + 落点 + 朝向 + 状态，核源棋盘不变 |
| `Q.write(run, rec)` | `{ok, lines_before, lines_after, written_before, written_after, landed, honest, board_same, row}` | 用原 `record` 写一行再读文件核实；`honest` = 返回值与文件、计数一致 |
| `Q.missing(row)` | `{字段 → 原默认值}` | board_size / requires_bag / layout / baseline |
| `Q.reread(row, items)` | `{placed, moved, dropped, unknown, baseline, order, max_hp, spec, missing}` | 原 `board_of` / `baseline_of` / `compile`；逐条核还在原位、被挪、丢掉、认不得 |
| `Q.live_input(run)` | `{order, max_hp, spec, baseline}` | 源棋盘 + 玩家基线直接编译（口径同原 compile，不带套装与 buff） |
| `Q.fight(me, foe, seed)` | `{winner, duration, events}` | `BattleSim.run`，自带 RNG |
| `Q.compare(run, row, items, foe = null, seeds = [])` | `{items, baseline, order, fights, same, diff, live_order, back_order, missing, moved, dropped, unknown}` | 实际装备与读回逐项比，同对手同种子各打一场 |

编号流在 reread / live_input 后复原。不改记录器，不改源棋盘。正式宿主、导出与界面归一线。
