# 战利品

脚本 `walks/loot.gd`，`run.sh loot <截图目录>`。截图 4 张。

1. 和 battle 一样打完第一场，`proceed()` → 战利品屏（`LOOT`）。截 `01-loot-silhouettes`，`loot_view().unrevealed_count() > 0`。
2. `skip_reveal()`（快速搜索）→ 未揭开数为 0。截 `02-loot-revealed`。
3. `take_all()`（【全部拾取】）→ 背包加仓库的物品数变多（2026-12-12：6 → 11）。截 `03-loot-taken`。
4. `to_map()` → 叠层撤掉，回到地图屏。截 `04-back-to-map`。

## 坑

- 拿完不会自动关，要手动 `to_map()`。
- 「背包变多」读的是 `run.board.item_count()` 加 `run.storage.items()`，这是副作用的二次确认，不能只看截图。
