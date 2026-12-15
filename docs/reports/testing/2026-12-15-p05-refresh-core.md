# P05-4 单槽刷新核心首验

[开发 #1375](https://github.com/oZlUche/packsoudc/pull/1375) · [简报](https://github.com/oZlUche/packsoudc/blob/23bf44b5d/docs/collaboration/推进/2026-12-15-claude-P05-4-refresh.md) · [放行决定](../../collaboration/推进/acceptance.md)

相对 cdba50f43 检查规则、实例保护、交易、存档与界面差异。被测 a358653f79b4e3f0ca99a2adcef314068a9f3c0e。23bf44b5d 只加文档和证据。隔离目录校验 core、data、tests、tools、ui 和 project.godot 跟踪文件的 Git 对象摘要。Godot 4.7.1 stable a13da4feb，隔离 HOME、TMPDIR，编辑器无头导入退出 0。

## 主线独立运行

- `godot --headless --path . --script res://tests/run_tests.gd -- /test_p05_refresh` 退出 0，逻辑 140、界面 84，共 224 项，跳过与未覆盖计数均为 0。遍历 126/126 件，双向差集为空，空、单项、多项分别 246、532、1011。待选目标不能带出的警告为预期负例。
- B7。测试大魔导杖 flat、pct、edge。取消无扣，第三位首次付款后余额从 1000/1000 到 920/960，留旧保锁，不可换位。同位再付至 840/920，换为 room，前两条、掉落来源和第四空位保留。棋盘角落无包时由贴边生效转为留白休眠，编译伤害下降。换 UID 用序列化副本验证，未实际跑跨局携带。
- B9。确认和选择写失败回滚、落盘前中断、重读已付结果及待奖励并存的正常对照通过。读档重交断言使用报价前缀，只能证明该用例未重扣，不能证明完整请求匹配。
- B10。分别连续刷新三次后实际出售与炼化。手算回收前应余 760 金、880 尘。套件以刷新前卖价及炼化预览作为回收基准，两条路径账差符合预期。未独立穷举经济闭环，未验证独立装备拆解或临时层组合。

## 图形与限制

用 PACKSDC_TEXT_SIZE 分别取 small、medium、large，语言取 zh、en。逐组运行 `xvfb-run -a godot --path . --rendering-method gl_compatibility --audio-driver Dummy --script res://tools/p05/refresh_shot.gd -- <目录> <语言>`。Mesa llvmpipe 下六次均退出 0，共 36 帧，V-Sync 警告属虚拟显示限制。逐步查看中文中号六帧，其余组合抽看报价、待选或结果。探针直接调用界面操作，重建基地画面复用内存，磁盘恢复由 B9 另测。

首次付款告知见 [QA-Refresh-Warn](../../collaboration/qa/未解决区/QA-Refresh-Warn.md)。引用[检验线 #1376](https://github.com/oZlUche/packsoudc/pull/1376) 的 QA-Refresh-Pending、QA-Refresh-Quote，异常恢复、换新及重交暂缓放行。主线未重复复现检验单或跑全量。真人体验、实机及实际滚动手感未测。待检验线确认并按新代码核验相关核心后再整体交接。
