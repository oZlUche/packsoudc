# MOD-489 证据

基线 be986b0e5。命令：`godot --headless --path . -s res://tools/mod_489_event_recipe_stock.gd -- ...`（件数含开局皮包）

| 参数 | 退出码 | 齐 | 正支 / 退路 | 独立账 |
|---|---|---|---|---|
| `--recipe=poisoned_knife --put=knife@board,poison_vial@ground` | 0 | 是 | 可 / 锁「原料已经凑齐了」 | knife 1/1、poison_vial 1/1 |
| `--recipe=fuse_twin_blades --put=knife@board,knife@ground!` | 0 | 否 | 锁「原料还没凑齐」 / 可 | knife 需要 2，可用 1，锁住 1 |
| `--recipe=fuse_twin_blades --put=knife@board,knife@ground --off` | 0 | 是 | 可 / 锁 | 空（明细关） |
| `--recipe=m489_none` | 0 | 否 | 锁 / 可 | 未找到配方 |
| `--recipe=poisoned_knife --put=knife@sky` | 2 | `M489 bad_arg` | | |
| `tests/run_tests.gd -- tests/run/test_mod_489_event_recipe_stock.gd` | 0 | 通过 45 项断言 | | |
