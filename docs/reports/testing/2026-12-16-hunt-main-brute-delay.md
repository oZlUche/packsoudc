# P07 · 狩猎手选主标与蛮神压怒演练

2026-12-16 · 主 Codex · [交接结论](../../collaboration/推进/acceptance.md#hunt-main-brute)

两个候选均通过下列核心开发交接。狩猎仍缺普通数值实战路线，压怒只验演练。未合并开发候选，未作阶段放行。

## 环境与复现

Godot `4.7.1.stable.official.a13da4feb`。根分区无可用空间，分别在内存盘导出两个指定提交的项目、资源、数据、代码、工具、测试与内容校验依赖。各用独立用户目录，导入退出 0。两份代码差异检查均无空白错误。使用原套件和工具，没有修改实现和测试。

| 任务与差异起点 | 独立执行 | 实际命中与退出 |
|---|---|---|
| [#1531](https://github.com/oZlUche/packsoudc/pull/1531) 从 `57b1586ef` 到 [`c4c228ab0`](https://github.com/oZlUche/packsoudc/commit/c4c228ab046c0f589f59fb4247b4832f7a0902e5) | `bash tools/test.sh --focus test_p07_hunt_run_main` | 核心、界面共 2 套件，53 断言通过，退出 0 |
| [#1559](https://github.com/oZlUche/packsoudc/pull/1559) 从认领 `6f7b4f3d9` 经 `7a5fb2555` 到 [`579079cbf`](https://github.com/oZlUche/packsoudc/commit/579079cbfa3859205c69ef5e7b30f166bc047e86) | `bash tools/test.sh --focus test_p07_brute_delay` | 核心、界面共 2 套件，722 断言通过，退出 0 |
| 压怒逐击对照 | `"$GODOT" --headless --path . --script res://tools/p07/p07_brute_delay.gd -- --table` | 退出 0 |
| 压怒大号重放 | Xvfb 1920×1200，`PACKSDC_TEXT_SIZE=large timeout 125 "$GODOT" --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p07/p07_brute_delay.gd -- --replay --shot=<独立目录> --lang=<zh或en>` | 中英各 20 步、0 不符、19 帧，均退出 0。目检中文 02、英文 06 |

两组定向均无脚本错误、套件判定的非预期错误，所选套件显示跳过和未覆盖均为 0。此统计不包含下文列出的流程缺口。共享截图目录未挂载，截图未入库，按命令可重放。

## 一线 · L1-03 第三段

- **差异。** 核对 MetaState、GameFlow、P07HuntRun、分标窗口和战前屏。开局读取本档偏好，分标确认同时提交主副目标，结算提交发现。写偏好失败的回退仅看过代码。
- **亲测 A1。** [核心用例](https://github.com/oZlUche/packsoudc/blob/c4c228ab046c0f589f59fb4247b4832f7a0902e5/tests/run/test_p07_hunt_run_main.gd)给定三种本领的敌人，默认主护甲，改主恢复后副目标刷新为护甲或攻击节奏。[界面用例](https://github.com/oZlUche/packsoudc/blob/c4c228ab046c0f589f59fb4247b4832f7a0902e5/tests/ui/test_p07_hunt_run_main_ui.gd)按键确认后再改主目标，触发旧确认作废。选定、锁定与编译另用构造的待战节点验证。模拟种子 5、借样 5000 生命，主恢复第一档每秒减 2，第二档只有一条改拆护甲记录。反向组合与原专拆对照符合预期。这里没有证明空甲也能削弱。
- **亲测 A2 的部分边界。** 同目标拒绝，暴露与单目标不能强开。第一档线索不记发现，预置已发现后提交一次、重复提交不重记，默认不推荐。旧档、坏值和大地记录隔离，主动开启偏好后可读回，下一趟只出现「选用」，跳过不激活。界面落盘用隔离账号预置发现，未贯通自然出征与战败结算。
- **继续。** 一线交普通数值、实际装备与对手、到档点数和副标实扣，再回 L1-06 接本档拜访。跨槽、失败重试、空甲和恢复组合由 [QA-Hunt-Split](../../collaboration/qa/未解决区/QA-Hunt-Split.md) 与 [QA-Hunt-Pending-Key](../../collaboration/qa/未解决区/QA-Hunt-Pending-Key.md) 接续。

## 二线 · L2-04

[首交简报](https://github.com/oZlUche/packsoudc/blob/579079cbfa3859205c69ef5e7b30f166bc047e86/docs/collaboration/推进/工作中/claude-2/P07-L2-04.md)给出两段时间与来源，后续代码新增节奏选择、窗口、测试和工具。核对新规则在 BruteRage 处理前后读取新增批次，延后部分不重发获得事件。以下取独立运行结果，使用真实怒气规则和借样对战，种子 20261216。

| 选择 | 原样 | 压怒 | 判断 |
|---|---|---|---|
| A1 快手，第 1 秒得 8，持续 4 秒 | 第 2、4、6 秒为 8、8、0 层 | 4、8、4 层，第 3 秒补入，第 7 秒散去 | 基础 40，每层 0.5%，第 2 秒少 0.8，第 6 秒多 0.8。第 6 秒实际 40.8，整场仍为 163.2 |
| 慢手 | 第 2.6、5.2 秒为 8、0 层 | 4、4 层 | 第 5.2 秒出现发现候选，两边总计 121.6 |
| 奇数 5 层，提前结束 | 两击共 82 | 即用 3、延后 2，共 81.6 | 原到期后未兑现，不记发现 |
| 裸怒气 | 单击 40 | 单击 40 | 无按层增伤来源，不能凭层数报增伤 |

**A2。** 首笔全挡或仅一层保留机会，后笔 6 层拆为 3 与 3。重叠时第 4 秒双方均 12 层。整秒边界样本先出手再处理同刻进出，第 5 秒仍用原层，第 6 秒才认兑现。30 层触发的免费出手双方各一次。阵亡、战终、延绵与余怒冲突样本均命中。界面套件含中英三档几何检查，图形重放仅大号。仅验发现候选，未写正式账号。

**需修订与待核。** 选中键难辨，提前结束选项 4.5 秒与结果 4.4 秒口径不同，未据此断言少算一击。见 [QA-Brute-Delay](../../collaboration/qa/未解决区/QA-Brute-Delay.md)。另核非整拍、恨意额外层与破甲实际生效。二线交简报后续自然嫁接。

## 日志与范围

狩猎定向退出有 1214 个 ObjectDB 实例、784 个资源、PagedAllocator 与 RID 日志。压怒定向为 1315 个实例、5 个资源，图形每次 307 个实例、5 个资源及 V-Sync 警告。未证实运行中持续增长。未复测修复分支，未跑阶段全量、狩猎新图形重放、真人或实机。真人和实机按约定另验。
