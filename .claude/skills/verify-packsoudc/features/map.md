# 地图

脚本 `walks/map.gd`，`run.sh map <截图目录>`。截图 4 张。

1. `boot_run(&"battle")` → 地图屏，出生点已选。截 `01-map-spawn`。
2. `map.toggle_bag()` → `map.bag_open()` 为真，背包叠在地图上。截 `02-bag-open`。再开关一次，收起。
3. 从 `run.travel.available_moves()` 挑一个不是战斗的邻点，`map.step(id)` 返回真 → 棋子沿路线走。截 `03-walking`。
4. 等到 `run.travel.current_id == id` 或有叠层屏出现（最多 5 秒）→ 到了。截 `04-arrived`。到达后的叠层屏编号打印在 `VERIFY_INFO`（7 = 事件）。

## 坑

- 一步要走 0.6–1.6 秒，不能 `step` 完立刻断言到达。
- 地图节点可能在画布外（不平移），所以用 `step(id)` 而不是点坐标；xvfb 下节点悬停提示弹不出来，要看提示就直接调 `_on_node_hovered`。
