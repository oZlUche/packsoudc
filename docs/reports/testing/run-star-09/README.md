# RUN-STAR-09 经尺出征候选

代码 2efb7fc20a1120311ae3cac2eb553a6f4c740499，冻结目标 collab/run-star-09-base。Godot 4.7.1 Linux，断网副本，Xorg 软件 GL。默认关闭，启动加 `-- --run-star-09`。

## 正式路径

[复现脚本](capture.gd) 使用独立测试存档，通过教程标记并解锁章节，给仓库构造两块磨刀石，未改出征发放。自动调用准备页按钮及界面处理函数，物品经库存转移后按坐标摆放，没有模拟鼠标轨迹。

1. andreus，free_mode，种子 5。配道具页点[试借](offer.png)，再次确认第 1 列第 4 行。空包归还成功，重借后两块磨刀石放首行第 1、3 列。[非空归还被拒绝](loadout.png)，自有物品保留。
2. [出发](map.png)，经尺 UID 1，AA、ABA 已学，三线无旧名。由地图节点 1 经 GameFlow.step_to 到普通战斗 2，进入[战前](prebattle.png)。GameFlow.start_battle 成功，[战斗](battle.png)结束信号的起始护甲为 8，线路记 AA、剩余 0。
3. 同次运行的独立夹具验证预估不提交、零步旧名读档、加纱布换 ABA 锁 4、一次免费步减至 3、续玩与停用、撤离与失败估算排除借件。18 项断言通过。结算估算不等同于整趟实机撤离。

## 命令与限制

- `godot --rendering-method gl_compatibility --script res://docs/reports/testing/run-star-09/capture.gd -- --run-star-09` 退出 0。
- `godot --headless --script res://tests/run_tests.gd -- test_run_star_09 test_star_opening test_compiler test_node_events test_setup_pages_161` 默认关闭，424 项通过，退出 0。
- 先前给通用运行器传候选开关被当作未命中过滤词，50 项断言无失败但退出 1。改用窗口脚本调用开启夹具。运行环境提示不支持 VSync，退出有资源、着色器、RID 和 ObjectDB 清理报错，归因未确定。未观察到路径内脚本错误。
- 未验证全角色、无空间和预算极限、封存、跨图、完整商店和委托拒绝、等待及整趟撤离或失败。仅一个借件核心，无第二核心切换入口。校准与本体同源甲按无来源处理。未独立验收，不开放投放。
