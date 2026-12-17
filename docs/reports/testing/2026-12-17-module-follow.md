# 配置跟随和暂停恢复

代码 `599a65f63`，Linux，Godot 4.7.1 stable a13da4feb，隔离 HOME。在项目根目录执行以下命令。三轮有重叠，不累计。

```bash
godot --headless --script res://tests/run_tests.gd -- run_hooks crystal_148 characters_256 run_buffs food_eat_458 belt_147 test_erosion test_hunters test_layering test_action_preview test_altar test_commissions_w1_336 test_countdown test_growth_207 test_level_372 test_node_storage test_safe test_save_migration test_save_reliability_173
godot --headless --script res://tests/run_tests.gd -- test_level_372 test_countdown test_canteen_355 test_blessed_fusion_312 test_hunters test_erosion test_save_migration test_run_modules
godot --headless --script res://tests/run_tests.gd -- test_run_modules test_growth_207 test_node_storage test_run_hooks test_window_setup test_settings_export_1022
```

| 阶段 | 结果 | 退出码 |
|---|---|---|
| 核心接线后的回归 | 20 套件 2858 项通过，172002 ms | 0 |
| 设置持久化与难度机制补测 | 9 套件 1362 项通过，67374 ms | 0 |
| 节点与生长恢复调整后最终复测 | 6 套件 565 项通过，30051 ms，其中模块 262 项 | 0 |

## 复现和观察

- [模块测试](../../../tests/run/test_run_modules.gd) 的 run_config_restart 用独立测试文件和三个 GameFlow 实例模拟重启。先存 11 点经验，再在设置中关闭升级，第二次继续游戏不提供升级能力。保持关闭再存，清空设置覆盖后继续游戏，恢复 11 点经验。
- run_follow_config 将 14 个标准模块和两个难度机制全部关闭后续玩。已托付物品战败仍归托付，节点存物保留，公共事件槽不被猎手占用。发出步进、离开、抵达和战斗信号后各模块数据未变。全局时钟从 3 增加 30，单开倒计时仍只花了 3 点，再花 2 点后存退。按空配置继续，倒计时已花 5 点，猎手仍是第 3 步，侵蚀剩余步数不变，原地点恢复原猎手遭遇。逐个暂停恢复 16 项，通过。暂停时到达暂存节点，恢复后地上有原 UID，节点没有副本。
- 初测发现暂停起点早于配置读取，已修复并复测。旧版拒绝暂停保险箱的断言已改为暂停期间仍保留物品归属。未发现未解决的断言失败。
- 预期负向用例包括故意拼错 saef_open、损坏 JSON、版本不匹配、章节缺失与备用存档。引擎退出时仍报告对象、资源和部分 RID 未释放，来源未定位。未做全量、图形交互、跨平台和所有开关组合验证，重启场景使用实例重建和磁盘文件，没有重启整个游戏进程。
