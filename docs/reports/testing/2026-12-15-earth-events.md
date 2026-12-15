# P07-1D · 战后双盾格挡传递

2026-12-15 · 主 Codex · [#1476](https://github.com/oZlUche/packsoudc/pull/1476) · [一线简报](https://github.com/oZlUche/packsoudc/blob/545b5f944/docs/collaboration/推进/2026-12-15-claude-1-P07-1D-earth-events.md) · [开发样本和画面](https://github.com/oZlUche/packsoudc/tree/545b5f944/docs/reports/testing/evidence/2026-12-15-p07-1d-earth-events)

**可接 1E 开发。** 实战编译、结果接收和即时重放在指定布局上符合预期。未证实玩家能在正式背包上自然完成整条路线，未放行 P07。

## 独立复跑

基线 `fed319a98`。Linux 隔离项目、存档和缓存，Godot 4.7.1.stable.official.a13da4feb。两版各运行 `godot --headless --path . --import`、`godot --headless --path . --script res://tests/run_tests.gd -- /test_p07_earth_events`、`godot --headless --path . --script res://tools/p07/earth_events_sample.gd -- /tmp/events.json`。输出路径可换。

| 版本 | 核心 / 界面断言 | 导入、测试、样本退出码 |
|---|---|---|
| 简报指定 `9fd9331b8b0cb40dbede536fa7f1437888e91e42` | 28 / 67 | 0、0、0 |
| 交件头 `545b5f944ef64f8997b7537c329b160828e8e4c0` | 29 / 67 | 0、0、0 |

末次提交还重命名了事件循环变量、拆分读档断言并清理界面测试缓存。表中两次有重叠，不累计。检查 [事件实现](https://github.com/oZlUche/packsoudc/blob/545b5f944/core/run/p07/earth_events.gd) 与结果接收路径，取开战编译的实际贡献，开关关闭不交事件。

种子 81，7×7 无缺格草稿，钢圆盾甲有守护，乙无。独立比对输出 JSON 的来源、目标、增量、重放结果和账本条数，末版 jq 检查为 true，退出 0。

| 甲、乙左上角 | 甲贡献给自己 / 给乙 | 同一结果再收后条数 |
|---|---|---|
| (1,1)、(3,1) | 1 / 1 | 1 |
| (1,1)、(4,1) | 1 / 0 | 0 |
| (0,1)、(3,1) | 2 / 0 | 0 |
| (2,2)、(4,0) | 0 / 0 | 0 |

套件覆盖同点再打、序列化往返、开关对照、战果与后续抽牌。仅自保、预览、秒杀、无种子、非大地不记传递，属于预期负例。界面套件用种子 38 正式出发，搜索取得甲并挂守护，随后替换为草稿棋盘、创建乙，直接调用普通战斗。未走完整移动与战前准备。

## 图形与未测范围

在 `9fd9331b8` 运行 `PACKSDC_TEXT_SIZE=large xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_events_shot.gd -- /tmp/shots en`，zh、en 分别跑 small、medium、large。六次退出均为 0，各有一条反馈和一条事件。核看六张 1600×900 画面，英文大号反馈框与时间轴局部重叠，见 [QA-Earth-Facts](../../collaboration/qa/未解决区/QA-Earth-Facts.md)。截图工具直接放盾并设置临时层，仅证实显示。末版未重拍。

未见脚本错误。日志含无声卡回退、垂直同步、RenderingServer、纹理、RID、ObjectDB 和退出资源清理提示，未据此归因玩法。未重跑全量，未验跨场延迟重投、真实存档续战、真人与实机。事件边界交 [QA-Earth-Discovery](../../collaboration/qa/未解决区/QA-Earth-Discovery.md)。

7×6 无缺格时，边界深度 0，最深 2。2×2 不贴边就会碰到最深圈。1×2 在 (1,1)、(1,2) 均处深度 1，可与右侧盾共边。按[接续决定](../../collaboration/推进/acceptance.md#earth-events)在正式局验证。几何与物品表核对不代表已验证掉落、包体覆盖和实战。
