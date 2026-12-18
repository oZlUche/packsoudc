# MOD-162 对照表

`godot --headless --path . --script res://tools/mod_162_resume_config.gd -- --table`（c2 本机，Godot 4.7.1，退出 0）。真 RunState.start 开局时关 items.honor、progress.xp、hunters，记一笔事件账 battle:x:1，to_dict 后 JSON 读回作局档；「缺键旧档」去掉 mod08 / mod09 / mod09_ledger 并清空 module_switches。格子写「有效值（来源）」。

| 情形 | 军功 items.honor | 经验 progress.xp | 猎手 hunters | 重新打开 | 事件账 |
|---|---|---|---|---|---|
| 续玩：当前设置空表 | 开（current:default） | 开（current:default） | 开（current:default） | items.honor, progress.xp, hunters | 有 |
| 续玩：未传设置 | mod162:no_settings | mod162:no_settings | mod162:no_settings | — | — |
| 续玩：当前关军功 | 关（current:cfg） | 开（current:default） | 开（current:default） | progress.xp, hunters | 有 |
| 续玩：当前开猎手 | 开（current:default） | 开（current:default） | 开（current:key） | items.honor, progress.xp, hunters | 有 |
| 回放：原快照 | 关（snapshot:cfg） | 关（snapshot:key） | 关（snapshot:key） | — | 有 |
| 回放：缺键旧档 | 开（snapshot:default） | 开（snapshot:default） | 关（snapshot:paused） | — | 空 |
隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变
