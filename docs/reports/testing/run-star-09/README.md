# RUN-STAR-09 经尺出征候选

代码 2efb7fc20a1120311ae3cac2eb553a6f4c740499，冻结目标 collab/run-star-09-base。Godot 4.7.1 Linux，断网副本，Xorg 软件 GL。当时默认关闭，启动加 `-- --run-star-09`。

> **LIVE-STAR-09 起（2026-12-23）开关已去掉，正式出征就有入口**，正式验收见 `tests/ui/test_live_star_09.gd` 和本页末节。原来的 5 张截图按「截图不进仓库」移到共享文件夹 `fix-05/live-star-09/`，下文链接只作历史记录；`capture.gd` 现在把截图写到 `user://`。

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

## LIVE-STAR-09 正式入口（2026-12-23，fix-05）

- 去掉三处 `--run-star-09`：准备页「试借经尺」按钮、背包窗两条线路的停用开关（显示「石座」「负重前行」，不显示内部编号）、开战护甲 `StarCoreState.compile_run`。玩家文字进 `UiText`，补英文。
- `tests/ui/test_live_star_09.gd`（58 项）走真实准备页：两下确认才借；借件钉住，不能回仓库、上包架，悬浮窗没有出售；空的能还、装着东西不能还；返回基地后仓库和包架都没有经尺。出征后经尺是本趟核心，预估比停用石座多 8 甲且不写锁，开战再多 8 甲并记下石座；续玩状态一致；撤离与失败两条结算都不带出经尺，磨刀石撤离回仓库、失败按原规则丢。
- 变异：恢复开关 → 6 项失败；借件不钉住 → 3 项失败。
- 局内商店拒收钉住的东西（`ShopSession.refuse_reason`），结算跳过钉住的东西（`RunResult`），这两条只核了代码，测试走的是结算这一条。
