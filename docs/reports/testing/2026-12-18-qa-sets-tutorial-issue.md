# MOD-10 四项独立核实

2026-12-18 · [原单、分工和后续验收](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#qa-2050)。原版 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) `collab/mod-10-settle-r1` @ `c26bccbeba6293a0fb0361b7a7066acdd4849a8a`。仅战后工具另跑 [#2034](https://github.com/oZlUche/packsoudc/pull/2034) `b6d25ca6e817a8cbf29b1e7ac3d80999b2a55fcb`。核对 #2043 e78c1b262、#2045 50bbe7dd8、#2049 be8b8836c 的测试和开发记录，未用候选绕行替代原版验证。

## 优先处理 · 关闭套装导致战斗无结果

host 用标准装具、free_mode、种子 1，GameFlow 设置并保存 items.sets，正式出发选 1，抵达战斗点 13，试算、编译、start_battle。开启时两种编译均成功，胜场 1。关闭时即使没有专门配装也出现 RunState.compile_player:921 将 Array 赋给 Array[StatModifier] 的错误，预览及实编译均为空。后续出现 baseline、winner 等空值错误。开战返回 true，胜负均 0。清空 tracker 同现，后者为人工构造。未证明 922 行单独报错。仅在此候选的关闭路径按核心流程中断处理，未断言 main 默认局受影响。

setsqa 另用测试套装、war_pack 和两件 10 伤害武器。plain 为两件档伤害修饰，rule 另附刀的第一条规则。每组正式开局及两轮存读分别编译，最后真打。无追踪器组每轮临时移除，保存前恢复。

| 情况 | 计件及条目 | 试算、实编译与胜负 |
|---|---|---|
| 开启 | 2 件，套装条存在 | 两组均成功，规则数 0 / 1，各胜一次 |
| 关闭 | 2 件，单独查询 BattlePassives.of 仍列套装 | 两组均空，均无胜负 |
| 人工无追踪器 | 原追踪器保留计数，运行时无条目 | 两组均空，均无胜负 |

预期关闭只停套装效果并保留计件。建议显式建立带类型的修饰与规则空数组，增益条沿用同一许可。失败路径无法比较其余编译效果，待修后补。未核设置界面可达性或实际绘制。

## 教程奖励 · 少发与写失败分开处理

tutorialqa 调原 TutorialRewards.owed / claim。第一段正常 100 金币和 knife、bandage、salve。缺库得 100 金币、0 件物品，缺 salve 得 100 和两件，恢复定义再领均为空。人工开启携带抵扣并带回 salve 时应发两件，结果符合。库与定义缺失均为主动注入。

| 入口 | 正常金额 / 仓库件数 | 临时移除 salve | 写失败后从旧盘重试 |
|---|---|---|---|
| 开场拒绝、营地跳过 | 250 / 9 | 250 / 7，开局包和第一段各少一件 | 250 / 9 |
| 第一段通关 | 100 / 3 | 100 / 2 | 100 / 3 |

直接调用拒绝与营地跳过入口，通关用 begin_direct 后 force_extract 触发结算，未逐步打完教程。恢复定义再读两轮仍显示已领、欠件 0。不存在的测试目录模拟写失败，内存已发、已标记，未即刻回滚。磁盘仍为原值，通关局档保留，重载后重试并两轮读回未重奖。跳过两组起始无局档，未覆盖已有局档时的跳过。应先核全段、再提交，保留失败重试权益。

## 任务信 · 正常续玩未重复

letterqa / bagqa 通过真实委托簿接无人署名的信，种子 23。在 GameFlow 子类中仅于发放前设置容量，发放仍调用原函数。无背包落地有提示。war_pack 有位时 UID 2 入包，填满后 UID 15 落地有提示。正常两轮续玩 UID 不变。人工设置地面 1/1 且背包满时没有信、没有提示，两轮仍为 taken、阶段 0、进度 0。模拟败退后种子 24 再开仍能获得一封。默认地面容量 0 表示不限，未证实正常出发可双满。

额外直调一次发放函数，有位时出现第二封不同 UID 的信，双满仍无信。未发现正常续玩自动再发。按主线安排，接线时核失败提示和同局防重，不将注入结果当作正常路径吞件。

## 战后退出与测试环境

Godot 4.7.1.stable.official.a13da4feb，Linux headless。两版空跑、到战前退出均 0。真实战斗后直接退出、调用 dispose 清理后退出、两次存读后清理并等两帧退出均 134。胜场为 1，存读后仍为 1。#2034 原工具完成 7 行后退出 134。没有证据将其归因于候选新增逻辑或玩家实机，未定位具体释放点。不能用表已生成代替进程通过。

[脚本及日志](evidence/2026-12-18-qa-sets-tutorial-issue/)。将 .gd.txt 去掉 .txt 置于对应隔离工程根目录，每次独立 HOME 和 XDG 目录，禁用 core 文件输出。两版导入退出 0。

```bash
ulimit -c 0
h=$(mktemp -d)
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
timeout 135 godot --path "$copy" --headless --import
timeout 135 godot --path "$copy" --headless -s "res://$probe.gd" -- "$@"
```

| 探针 | 参数及日志 | 退出码 |
|---|---|---|
| host | h1838 / h2034 加 empty、raw、clean | 各 0、134、134 |
| host 仅原版 | off、missing | 0，均有脚本错误 |
| preqa / frames | clean，pre 或 frames 加版本号 | 两版均 0 / 134 |
| tools/mod_152_battle_output 仅候选 | 无参数，table152 | 134 |
| setsqa | on / off / missing 加 plain / rule，日志前缀 set | 开启均 134，其余均 0 但脚本报错 |
| tutorialqa、letterqa、bagqa | 无参数，同名日志 | 均 0 |

日志中的写失败、统计与回放注入失败是负向输入，ObjectDB 及资源清理警告另留。没有跳过上述组合。未做阶段回归、图形、真人或实机验证。
