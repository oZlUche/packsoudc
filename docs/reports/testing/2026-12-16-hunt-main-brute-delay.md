# P07 · 狩猎手选主标与蛮神压怒演练

2026-12-16 · 主 Codex · [交接结论](../../collaboration/推进/acceptance.md#hunt-main-brute)

两个候选均通过下列核心开发交接。狩猎普通数值路线见[后续补验](#hunt-route)，压怒只验演练。未合并开发候选，未作阶段放行。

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

<a id="hunt-route"></a>
## 12 月 16 日补验 · L1-03 第三段普通数值

[原简报](https://github.com/oZlUche/packsoudc/blob/1395020fc9bf290123e69d47acc7995d797bd07d/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-03-hunt-run-seg3.md) · [交接与下一步](../../collaboration/推进/acceptance.md#hunt-route-target)。从上次 `c4c228ab0` 到 [`d9c6f6824`](https://github.com/oZlUche/packsoudc/commit/d9c6f682425ee224a028d44187248aa3c1c2f75e) 增加路线检查与种子扫描工具。实测 [`21bd6686b`](https://github.com/oZlUche/packsoudc/commit/21bd6686b4e42089389dba75875564b0b89cfde0) 仅再改工具注释，至 `1395020fc` 只改文档。差异无空白错误。沿用上文引擎和隔离环境。已验手选与账号接口不重复计数。

1. `bash tools/test.sh --focus /test_p07_hunt_run_main.gd` 命中 [1 套件](https://github.com/oZlUche/packsoudc/blob/21bd6686b4e42089389dba75875564b0b89cfde0/tests/run/test_p07_hunt_run_main.gd#L202-L229)，50 项通过，其中新增路线 11 项。跳过、未覆盖、脚本错误及非预期 ERROR 均为 0，退出 0。
2. `HUNT_DEBUG=1 "$GODOT" --headless --path . --script res://tools/p07/p07_hunt_run_route_seeds.gd -- 5 6`。先不设 HUNT_KIT，再加 `HUNT_KIT=plate_cuirass,legion_tower_shield,bonesteel_greatsword,greatsword,longbow`。两次均输出 DONE，退出 0。种子 5、节点 32 的同一蛮兵，双长剑 6.0 秒落败，未到一档。板甲、军团塔盾、骨钢巨剑、巨剑与长弓组合 16.0 秒获胜，到达一档。预选狩猎，自组 7×7 棋盘，预置试用与待兑现状态，调用真实战斗，未调整生命、伤害或敌人数值。
3. 用 `"$GODOT" --headless --path . --debug --breakpoints res://core/run/p07/p07_hunt_run_split.gd:70 --script res://tests/run_tests.gd -- /test_p07_hunt_run_main.gd`，在[二档写入处](https://github.com/oZlUche/packsoudc/blob/21bd6686b4e42089389dba75875564b0b89cfde0/core/run/p07/p07_hunt_run_split.gd#L43-L70) 读 `p line`、`p st` 后 `c` 继续。退出 0，重复套件只作观测。早先扫描命令断点误写成双冒号，超时退出 124，未采用。

| 主目标 → 副目标 | 二档实际记录 | 判定 |
|---|---|---|
| 护甲 → 攻击节奏 | 主值 0，副目标 tempo，replace，3 层共 9% | 计发现，接收并提交至内存账号，默认不推荐 |
| 攻击节奏 → 护甲 | 主值 9，副目标 armor，replace，实扣 0 | 不计发现，未额外削弱主目标 |

**范围。** 受控实战通过开发交接。未验证正式拜访、出征资格、存盘后下一趟或实战中途丢失副目标。入口归 [#1551](https://github.com/oZlUche/packsoudc/pull/1551)，结算与重试见 [QA-Hunt-Split](../../collaboration/qa/未解决区/QA-Hunt-Split.md)。仅引用一线旧版全量 61,408 项、451 套件，字体检查失败 4 项，注释修订后字体专项 42 项通过。另有独占窗口与 bake 告警，未取得本版全量退出 0。未跑全量、真人体验或实机。

<a id="opener-directory"></a>
## 12 月 16 日补验 · L1-06 免费演练第五行

[#1551 增补](https://github.com/oZlUche/packsoudc/blob/3cf2f12315b68fbb2124da879b44ce206049df73/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-06-pantheon-play.md) 从 `2641600a1` 到 [`179c4029d`](https://github.com/oZlUche/packsoudc/commit/179c4029d079740755f4b5f7ce33e584f1f3fdab) 引入先手演练，扩展目录、开窗、测试和取图步骤。到 `3cf2f1231` 只有文档与截图。差异检查无空白错误，独立副本导入退出 0。

- `bash tools/test.sh --focus test_p07_pantheon_play`，规则 27、界面 109，共 136 项通过，跳过、未覆盖、脚本错误及工具判定的非预期 ERROR 均为 0，退出 0。中英五行按序，两项无信者均为角色演练。进入先手时目录让位，换组关闭后回到原行，再开从 a1_side 起步。账号、存档、设置与物品编号隔离检查通过。
- Xvfb 1920×1200，`PACKSDC_TEXT_SIZE=large "$GODOT" --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p07/p07_pantheon_play_shot.gd -- <独立目录> <zh或en>`。初次缺 xvfb-run，提前启动时导入尚未结束，弃用该轮。导入完成后直接在独立 Xvfb 重放，两种语言各 9 帧，均退出 0。目检第 2 帧目录与第 8 帧先手。大号目录需滚动，先手窗显示仅练习，选中键深字深底。可对照一线同位置截图[中文](https://github.com/oZlUche/packsoudc/blob/3cf2f12315b68fbb2124da879b44ce206049df73/docs/reports/testing/evidence/2026-12-16-p07-l1-06/p07_play_zh_large_8_opener.jpg)和[英文](https://github.com/oZlUche/packsoudc/blob/3cf2f12315b68fbb2124da879b44ce206049df73/docs/reports/testing/evidence/2026-12-16-p07-l1-06/p07_play_en_large_8_opener.jpg)。
- 定向退出有 2 个 CanvasItem RID、27,397 个 ObjectDB 实例及 5,132 个资源日志。重放中英分别 20,971、20,958 个实例，各 5,054 个资源，有纹理、着色器、RID 退出日志及 V-Sync 警告。未确认运行期增长。沿用 [QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md) 和 [QA-Faithless-Scout](../../collaboration/qa/未解决区/QA-Faithless-Scout.md)。
- 第五行通过演练入口交接。未复测修复候选，未验八牌同趟合流、狩猎正式出征、其他字号截图、完整回归、真人或实机。先手演练内部 791 项仅引用一线自测。

<a id="brute-diff"></a>
## 压怒后续版本范围

[二线终稿](https://github.com/oZlUche/packsoudc/blob/0a17b43860cc468991870c2aba8ab29fffa825cc/docs/collaboration/推进/工作中/claude-2/P07-L2-04.md)。静态对照 `579079cbf` 至 [`39cb66031`](https://github.com/oZlUche/packsoudc/commit/39cb66031221761b0c795ca53131e1179fd69d26)，暂存层单列，未分胜负时结局改用所选时长，工具表列末拍，另改界面测试。战斗实现未变。至 `0a17b4386` 仅文档和证据。旧版核心实测仍适用，显示修订交检验线。新版界面 593 项、双语重放各 20 步退出 0 仅引用。旧版快档退出 1、静态告警退出 3，未据此认定全量通过。实战写入按[八问答复](../../collaboration/推进/acceptance.md#brute-rules)另验。
