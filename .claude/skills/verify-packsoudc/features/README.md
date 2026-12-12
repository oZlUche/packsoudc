# 功能地图

每个文件是一个玩家功能的走查配方，对应 `walks/` 里同名脚本。先读这里的约定，再照对应文件做。

## 基线

- 用 `run.sh <专项名> <截图目录>` 启动：一次性存档，中文，非切片（要切片加 `-- --profile=slice`）。
- `setup`、`camp` 从「新游戏」开始；`map`、`battle`、`loot` 用 `boot_run()` 直接开一局（自由模式、标准装备、固定种子）。

## 约定

- 每步写清楚做什么、预期看到什么。预期没出现就 `expect` 失败，不要继续往下猜。
- 动作前、后都截，不只截最后一屏；有副作用的（拿东西、写存档）要再读一次状态确认。

| 功能 | 文件 | 脚本 | 最近跑通 |
|---|---|---|---|
| 出征准备 | setup.md | walks/setup.gd | 2026-12-12 |
| 地图 | map.md | walks/map.gd | 2026-12-12 |
| 战斗 | battle.md | walks/battle.gd | 2026-12-12 |
| 战利品 | loot.md | walks/loot.gd | 2026-12-12 |
| 营地 | camp.md | walks/camp.gd | 2026-12-12 |
| 物品悬浮窗（现有探针） | item-tooltip.md | tools/probe_*.gd | — |
| 任意场景截图（现有探针） | scene-capture.md | tools/capture_scene.gd | — |
