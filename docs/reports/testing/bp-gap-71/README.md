# BP-GAP-71 试摆缺件候选

代码 ac07dd353f91a4f342802b78ec48cf3b15c0bc89，冻结目标 collab/bp-gap-71-base。Godot 4.7.1 Linux，断网副本，Xorg 软件 GL。游戏启动参数 `-- --bp-gap-71`，默认关闭。出征背包 → 试摆 → 记布局 → 重新进入 → 缺位追踪选同款 → 从暂存摆实物 → 撤销 → 重摆并确认。

## 复现与证据

- [窗口脚本](capture.gd) 用种子 5 构造出生后库存，经 BagWindow 打开真实试摆窗，发按钮信号并调用拾取和落点处理。皮革包 1，伤药 2、3，鹿角 4 旋转 90°。伤药 2 经 transfer_auto 移入另一个容器，严格复原拒绝，无移位。[缺件](missing.png)。
- 关窗重开，品质 2 的同款 5 进入地面库存。[允许同款后可补](ready.png)，原件 3 留原位。摆到第一格，撤销回 ready，再摆到第一格。[确认前](before.png) → [确认重开](after.png)。实盘 1、3、4、5，5 保留引用及品质且不再在地面，2 留在外部容器。
- `godot --rendering-method gl_compatibility --script res://docs/reports/testing/bp-gap-71/capture.gd -- --bp-gap-71` 退出 0，verified true。仅 VSync 不支持警告。
- `godot --headless --script res://tests/run_tests.gd -- test_blueprint test_p03_layout test_bp_gap_71` 退出 0，144 项通过，未跳过。退出时有 ObjectDB、资源与 RID 清理告警。初次误用不存在的 test_layout_trial 过滤词退出 1，改用 test_p03_layout。初版截图脚本参数错误已修正。

未发现该样本丢件。使用构造库存和窗内处理函数，未验证完整鼠标输入、自然掉落、各语言与全部容量或过期组合。仅候选，待独立验收。
