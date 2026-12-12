# 战斗

脚本 `walks/battle.gd`，`run.sh battle <截图目录>`。截图 3 张。

1. `boot_run(&"battle", 10000.0)`：玩家生命调到 10000，保证打得完、打得赢，这一项验证的是流程，不是数值。
2. `map.step(next)` → 战前准备屏（`GameFlow.Screen.PREBATTLE`）叠上来，`enemy_view().inventory` 不为空。截 `01-prebattle`。
3. `start_battle()` → 战斗回放屏（`BATTLE`）。放开开场和教学暂停（`view.release(HOLD_INTRO / HOLD_COACH)`），等 90 帧。截 `02-battle-mid`。
4. `view.skip_to_end()` → `verdict_shown()` 为真。截 `03-battle-end`。
5. `proceed()` → 下一屏是战利品（`LOOT`），`run.is_over()` 为假。

## 坑

- 不放开 `HOLD_INTRO`，战斗会停在开场动画。
- 要看数值平衡别用这个脚本，用 `tools/bench_*.gd`。
