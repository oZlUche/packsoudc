# P07-1U · 地图背包拖动预览

2026-12-16 · [任务卡](../../collaboration/推进/发布/P07-1U.md) · [#1523](https://github.com/oZlUche/packsoudc/pull/1523) · [开发简报](https://github.com/oZlUche/packsoudc/blob/f33429e46c41157e95078df00aac012dfb861254/docs/collaboration/推进/2026-12-16-claude-1-P07-1U-earth-drag.md) · [文案与接入](../../collaboration/推进/acceptance.md#earth-drag)

**地图背包核心路线通过，可供后续候选接入。** 未合并开发 PR，未放行整个 P07。

## 版本和方法

对照 1R `f56dd6229` 与 `f33429e46c41157e95078df00aac012dfb861254`。功能与测试在 `37cc7e67a`，工具及图证在 `8f82ed584`，其后只有四份文档变化。审阅[只读规则](https://github.com/oZlUche/packsoudc/blob/f33429e46c41157e95078df00aac012dfb861254/core/run/p07/earth_drag.gd)、地图开包、面板和拖动层差异。拿起前按战斗编译取出战与休眠清单，比较原位置和拟放位置。显示沿用当前试用状态，未改通用落子和费用。

独立展开该提交，隔离存档、缓存及临时目录。Godot 4.7.1.stable.official.a13da4feb。以下命令从项目根执行，GODOT 指向该版本。

```bash
bash tools/test.sh --related /test_p07_1u /test_drag_layer
"$GODOT" --headless --path . --script res://tests/run_tests.gd -- /test_drag_markers_193
PACKSDC_TEXT_SIZE="$size" "$GODOT" --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p07/earth_drag_shot.gd -- "$out" "$lang"
```

- 第一条退出 0，[规则](https://github.com/oZlUche/packsoudc/blob/f33429e46c41157e95078df00aac012dfb861254/tests/run/test_p07_1u_earth_drag.gd) 52 项、[地图界面](https://github.com/oZlUche/packsoudc/blob/f33429e46c41157e95078df00aac012dfb861254/tests/ui/test_p07_1u_earth_drag_ui.gd) 47 项、原拖动层 135 项。脚本错误和非预期错误均为 0。
- 第二条退出 0，旧落点标记 20 项。合计 4 套 254 项，无跳过。旧拖动层构造原位被占后取消，自动装填有预期告警。

## 操作和观察

自由模式种子 38，安德烈乌斯，7×6 背包，开大地试验。铆接护板横放支柱 (1,1)，钢圆盾在 (3,1)。数对依次表示护板与钢圆盾从该来源获得的额外格挡。

| 玩家操作 | 主线复跑结果 |
|---|---|
| 未接受试用，将护板悬在 (1,2) 接触穹顶 | 原为 1、1，提示各自归零。松手编译 0、0，下场战斗没有传递 |
| 旋转至 (1,1)，再取消 | 盾失去 1，显示无相邻出战盾。取消后位置、方向、编号、随机、试用和存档文件不变 |
| 拖走接收盾，或悬在交换、顶替和越界位置 | 拖走时显示接收盾失去 1。后三种不显示预测值 |
| 辅助恢复布局，普通传递后接受试用 | 原位编译 0、2。悬到穹顶时仅盾 +2→0，放下编译 0、0 |
| 拖回支柱，再打一场 | 盾 0→+2，编译 0、2。战报仅一条试用传递，来源和接收者格位及数值一致 |
| 拖动时关包、非地图入口、试验未开启 | 关包还原，其他入口不接入。开关关闭仍可移动 |

[规则样本](https://github.com/oZlUche/packsoudc/blob/f33429e46c41157e95078df00aac012dfb861254/tests/run/test_p07_1u_earth_drag.gd) 单独覆盖同名换接收者、仅碰角、休眠、转向、改信与相同落点缓存。休眠使用改造的盾副本。原局左侧有短剑，移到大地格只在样本中验证。战后清出空格、选牌机会和战斗推进使用辅助操作。

## 图形与未覆盖

- Xvfb 中英各跑 small、medium、large，六次退出均为 0，每组 5 张，共 30 张。六组均记录 `SAME_AFTER_CANCEL true`、`ACCEPT true` 与 `GRANTS [0, 2]`。目视抽查本轮中英大号竖放画面。两组都能读完原因，英文行尾接近属性栏。对应开发侧样例见[中文](https://github.com/oZlUche/packsoudc/blob/f33429e46c41157e95078df00aac012dfb861254/docs/reports/testing/evidence/2026-12-16-p07-1u-earth-drag/p07_1u_zh_large_3_upright.jpg)和[英文](https://github.com/oZlUche/packsoudc/blob/f33429e46c41157e95078df00aac012dfb861254/docs/reports/testing/evidence/2026-12-16-p07-1u-earth-drag/p07_1u_en_large_3_upright.jpg)。
- 未发现阻止后续开发的实际缺陷。多来源长提示、换局及辅助布局外的边界交 [QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md)。图形工具用程序移动鼠标并调用预览，关闭教程，静音。真实手感、手柄和实机另验。
- 无头退出有资源未释放记录，图形退出有纹理、RID 和 RenderingServer 清理日志。未据此推断玩家运行期泄漏。工具日志与游戏功能分开核对。
- 仅引用开发侧在 `8f82ed584` 的完整回归。454 套、62,923 项断言通过，进程退出 **1**。开发者归因于 #1395 的 5 条窗口日志和 #1364 的 3 条 bake.gd 警告。主线未重复跑全量，最终候选仍由检验线核验。
