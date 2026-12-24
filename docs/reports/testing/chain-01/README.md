# CHAIN-01 掉队的驴 · 走查

固定地图 `tests/fixtures/maps/four_events_line.json`（出生 — 事件 — 搜索 — 事件 ×3 — 撤离，一条直路），头一段挂在第二个点，一路走到卸货。大字档，中英文各一套（英文带 `-en`）。

| 图 | 看什么 |
|---|---|
| 1-rope | 头一段：跟着蹄印走 / 解下缰绳（麻绳卷 ×1）/ 不管 |
| 2-map | 地图上标着「蹄印」，三步以内 |
| 3-found | 找到驴：没带口粮时第三项置灰，写着需要口粮 |
| 4-map | 「货袋上的地址」标在下一个点 |
| 5-home | 送到地方，三种收法 |
| 6-paid | 卸货，金币 +45（喂过口粮是 60，由专项测试核对） |

复跑：把 `walk.gd` 复制到 `tools/`，`xvfb-run godot --path . -s res://tools/walk.gd -- <存图目录> [en]`。输出见 `walk-output.txt`。
