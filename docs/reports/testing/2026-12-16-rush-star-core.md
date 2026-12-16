# P07 · 抢先一步与占星师改星

2026-12-16 · [推进区结论](../../collaboration/推进/acceptance.md#rush-star-core) · 仅测独立开发候选，未并入正式游戏。

## 测试环境与复现

根分区空间不足，在独立内存盘目录导出各提交的项目、脚本、数据、资源、工具、测试和所需文档。隔离 HOME 与临时目录。核对一线 [A2 差异](https://github.com/oZlUche/packsoudc/compare/e7c699adaa6124e44d782adba5e8760b4608d3ce...4b89d7e6c2e05fbf08e786e05ba7d49430531385) 和二线 [认领至八牌差异](https://github.com/oZlUche/packsoudc/compare/9ccb4bd43cd4dc837746eaa842325e306fb99fb7...ecff6e359f40427497bb69f7953c1273cd1509bb)，两段 git diff --check 通过。Godot `4.7.1.stable.official.a13da4feb`，各版本导入和下列定向运行退出 0，所选套件跳过 0、工具报告未覆盖 0。调试重放沿用已有测试，以 `--debug --breakpoints` 指定脚本行号，用 locals、c 读取局部变量和继续，不累加断言。

```bash
"$GODOT" --headless --path . --import
# 4b89d7e6c
"$GODOT" --headless --path . --script res://tests/run_tests.gd -- /test_p07_andreus_rush_run_rush_flow /test_p07_faithless_run
# 46bbeb135
"$GODOT" --headless --path . --script res://tests/run_tests.gd -- /run/test_p07_star_reroll.gd
# ecff6e359
"$GODOT" --headless --path . --script res://tests/run_tests.gd -- /run/test_p07_star_reroll
```

## P07-L1-08 · 抢先一步

[任务](../../collaboration/推进/发布/P07-L1-08.md) · [#1573](https://github.com/oZlUche/packsoudc/pull/1573) · [代码 4b89d7e6c](https://github.com/oZlUche/packsoudc/commit/4b89d7e6c2e05fbf08e786e05ba7d49430531385) · [A1 已验](2026-12-16-andreus-marks.md)

**A2 开战与计时主路径通过。** [正式流程测试](https://github.com/oZlUche/packsoudc/blob/4b89d7e6c2e05fbf08e786e05ba7d49430531385/tests/ui/test_p07_andreus_rush_run_rush_flow.gd#L65-L226) 50 项，无信者规则 84 项、界面 37 项，合计 171 项。断点 169、201 核两场战斗，另在 176 首次停下时读取实际出手序列。首次尝试在含匿名函数的行停下会重复进断点，未以该次退出判通过，改在 169、201 后单套件完整跑完 50 项。

1. 种子 38，明确选择无信，出生点 7，先到 17，辅助升至 6、12 级拿暗记、抢先。走 16、15，右包换入棍棒。为保证流程可走，将角色生命上限设为 10000，未评估正常难度胜率。
2. 构造敌方生命 200 对照，直接偷袭余 140，绕行两记余 120，两记再选抢先余 140。独立核算为基础削 20% 加两记共 10 个百分点，合计削 30%。
3. 真实 26 号战斗，关窗或卸下装备后确认均未扣次。重新装备连按两次仅开战一次，余次 3→2。生命定点数 3150000→2205000，即 315→220.5。UID 38 仅一条抢先事件，首次 24000→9000，前两次实际出手为 9000、33000，即 0.9、3.3 秒，间隔仍为 2.4 秒。
4. 27 号将余次置零，强行确认被拒。调用休息回调补一次，使用一记与抢先共削 25%，165→123.75，余次归零。没持牌也被拒。这里直接调休息回调，未从地图走入休息点。

### 自动图形与日志

[31bd4c5e1](https://github.com/oZlUche/packsoudc/commit/31bd4c5e1db882016c47d94a10673614e503c47b) 相对被测代码只加截图工具、UID 和证据。在同一代码副本加入该工具，Xvfb 与 Mesa llvmpipe 下分别执行 `PACKSDC_TEXT_SIZE=large "$GODOT" --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p07/p07_andreus_rush_run_rush_shot.gd -- "$OUT" "$LANGUAGE"`，zh、en 各退出 0。独立查看每种语言四帧，[开发侧对应画面](https://github.com/oZlUche/packsoudc/tree/31bd4c5e1db882016c47d94a10673614e503c47b/docs/reports/testing/evidence/2026-12-16-p07-l1-08-rush/)可对照。12 级可见专属牌，战前可选抢先，确认窗明列抢先削 30%、提早 1.5 秒与不抢先削 40%，战记可见 0.9 秒出手。选中项不够醒目，空圆图标与出生点提示仍可见，留 [QA-Faithless-Scout](../../collaboration/qa/未解决区/QA-Faithless-Scout.md)。

当前环境缺 xvfb-run，首次包装命令退出 127，未启动游戏。改直接启动 Xvfb 执行上述截图工具。正常测试结束有引擎残留日志，图形退出有纹理等释放报错及垂直同步警告，详见 [QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md)。未独立覆盖全部字号、极短首动、同名切换、弹药与耐力消耗对照。

## P07-L2-07 · 占星师改星

[任务](../../collaboration/推进/发布/P07-L2-07.md) · [#1576](https://github.com/oZlUche/packsoudc/pull/1576) · [A1 简报](https://github.com/oZlUche/packsoudc/blob/46bbeb135af77b7414095ad92435ebd46faba5e6/docs/collaboration/推进/工作中/claude-2/P07-L2-07.md) · [八张牌增量](https://github.com/oZlUche/packsoudc/compare/46bbeb135af77b7414095ad92435ebd46faba5e6...ecff6e359f40427497bb69f7953c1273cd1509bb)

**A1 目标与概率通过。A2 规则层提前核过，演练界面待交。** 样图使用实际节点规则及物品、敌人数据。地图拓扑、来源标签和内容种子为构造输入。全池和全特殊取 standard，仅战斗取 slice_ruins。代码在演练副本上重建内容，未改正式地图。

| 版本与复现入口 | 结果 |
|---|---|
| [46bbeb135](https://github.com/oZlUche/packsoudc/commit/46bbeb135af77b7414095ad92435ebd46faba5e6) · `/run/test_p07_star_reroll.gd` | 1 套件 152 项通过。断点 92、130、163、205 |
| [ecff6e359](https://github.com/oZlUche/packsoudc/commit/ecff6e359f40427497bb69f7953c1273cd1509bb) · `/run/test_p07_star_reroll` | 2 套件 287 项通过，含更新后的原套件 152 项及牌组 135 项。改动包含按章与节点联合记账，核对跨章同号点。牌组断点 110、167、286、318 |

### 实测

- [目标与概率](https://github.com/oZlUche/packsoudc/blob/46bbeb135af77b7414095ad92435ebd46faba5e6/tests/run/test_p07_star_reroll.gd#L69-L132)。出生点可改 1、5、6。19 看似相邻，单向路反向不可走，实距三边。开远引后新增 9、10、19。已搜索的 8、四边外的 11 仍拒绝。保底、未揭示、已访、未结和特殊点均有对应拒绝原因。
- 1 号战斗点去掉战斗，剩余权重合计 7，事件和搜索各 2/7，其余各 1/7。按种子 0～6999 各抽一次，断点读出事件 2027、搜索 1956、休息 1023、宝箱 1024、商店 970，合计 7000，无战斗。6 号紧邻休息，休息剔除，分母为 6。用避忌排除 1 号的事件后，搜索变为 2/5。
- 看过两点仍余两次。确认 1 号变休息，锁点、余一次，5 号随邻点重算不再出休息。再改 5 后第三次被拒。无敌人池时 10 号抽到战斗，返回 `build_failed`，宝箱和次数保留，未锁点。有敌人池时同点成功重建，不留旧宝箱。全特殊、仅战斗和忙碌均不扣。JSON 读回后下一次与连续操作一致。
- [选牌与双解](https://github.com/oZlUche/packsoudc/blob/ecff6e359f40427497bb69f7953c1273cd1509bb/tests/run/test_p07_star_reroll_cards.gd#L52-L130)。两趟按五个位置分配，第一趟 04P1、04P2、04S1、04S2、04S4，第二趟 04P3、04P4、04S3 加两个通用位。与八个指定 ID 对照无缺项。双解在 6 号揭晓搜索与商店，扣一次，读回仍为这两项，选第二项前不落图。悔棋保留 1 号战斗，仍扣次锁点，不能再次悔棋。
- [抵达与耗用](https://github.com/oZlUche/packsoudc/blob/ecff6e359f40427497bb69f7953c1273cd1509bb/tests/run/test_p07_star_reroll_cards.gd#L205-L369)。择路实际抵达才加 4，折返不重复，最多四层。移星 0→3→6 分别消耗目标 6、9 的路标，两步各耗时 0，远离目标不消耗。守成首战余两次记盾 16，之后 6 号余一次记盾 4。观星每点 4 经验，每章最多 8。这里只核演练记录及规则返回值，未验证正式战斗伤害、护盾或账号经验入账。

### 范围与待办

两版定向套件均核到物品编号、全局随机流与用户文件对照。生成失败是预期负例。调试模式下出现局部命名警告，已和 Claude 提到的共用改点风险一并交 [QA-Star-Reroll](../../collaboration/qa/未解决区/QA-Star-Reroll.md)。此处未复现正式图残留，也未验图形交互、全部牌组组合与正式存档迁移。

**共同未测范围。** 未做跨分支合流与阶段全量回归。真人体验和实机待统一验证。开发自测不计入本报告。
