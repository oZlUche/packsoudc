# 12 月 18 日 · 存档、合流与遭遇开关复核

[QA-Entrust-Coverage](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#merge-2088) · main f6b61e355 · Godot 4.7.1.stable.official.a13da4feb。各候选独立副本，按进程隔离 HOME 和 XDG 数据、缓存、配置。以下宿主实测均为 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a8bd9e5204ff26a802deb6fc55b8dfbd。重启对照为重建 GameFlow 读同一临时档，未重启设备。

## 存档与物品归属

[切档、报告、历史与难度原始记录](evidence/2026-12-18-qa-slot-combo-encounter/slots.txt) · [独立模块套件](evidence/2026-12-18-qa-slot-combo-encounter/suites.txt)

- **P1 MOD-192**。创建 A 金币 111、B 222。A 改 999，用目录占住临时写入位置，回主菜单进存档页。期望写失败留在 A、保留未保存状态。save_meta 返回 false，调用 SlotsScreen.load_slot(2) 仍返回 true，显示 B 222。重读本位亦报成功，立刻退至 111。另用实际 _row 构建的读取按钮发出 pressed，两个目标均进入屏幕 9，重建 A 均只剩 111。可写对照均保留 999。正常菜单可调用同位读取，局中直接同位调用会替换局实例，已有局档时仍有活动局。未证明从局中菜单可带着未保存局进入此页。余额为人工输入，未实测自然交易后断写或旧档损坏。建议检查原档写入结果，失败留在原档并提示重试，同位保护单独处理。[#2086](https://github.com/oZlUche/packsoudc/pull/2086) b9771a59d8e40de474414e91a8d46899b151a52d 独立运行 37 项通过，候选保护未接宿主。
- **MOD-180**。A 正常摘要消费后分别 use_slot、load_slot 切 B，重建 B 仍为空。损坏摘要写入 nope，读取返回空并删除原文件。隔离目录临时只读，两次加载摘要重显、原件 SHA256 不变，恢复写权限后正常消费。建议坏报告保留，删除失败标明未确认。[#2071](https://github.com/oZlUche/packsoudc/pull/2071) f295635ae2ff2f2dffa849576ad274135d988f50 独立 41 项通过。
- **MOD-191 / 194**。#2085 用 absorb 增第六局后，沿用下标 2 将第 4 局而非第 3 局置顶，两次读回仍为 4。只证明旧下标问题，尚未证明玩家能保留旧按钮。#2087 人工 best_run 进阶五撤离，newer_slot=99 执行 check_achievements 后内存解锁进阶六，文件哈希不变，两轮读回均未解锁，可写对照均已解锁。建议写前验可写性。未用真实新版玩家档。

## #2066 与 #2077 回到 #1838

[混跑及序章探针](evidence/2026-12-18-qa-slot-combo-encounter/combo.txt)。四个玩法文件分别与通过的候选头逐文件一致。同进程混跑 199 项通过。序章种子 7，关套装、关战斗追踪，走 1→2，搜索一次、战败一次，保存续玩仍为一负。定位至撤离点后走正式 extract。缺 salve 先欠，恢复定义后 use_slot 补领。写失败保留局档，恢复可写后继续原局再撤。两组与正常组两轮读回均 100 金、3 件、1 盒 salve，已完成且无残留局档。未自然走完全章，未复验已登记的追踪退出 134。

## 界面

[规则卡与百科](evidence/2026-12-18-qa-slot-combo-encounter/ui.txt)。#2070 构造有规则的章节，在地图关闭首读卡，阻断写入后 pending 从真变假，重读恢复真。正常退主菜单一帧后原地图已释放，B 仍未读。未确认同帧旧回调可达。建议写失败撤销已读。#2068 两档中英文四组，菌血正文实际渲染 term:buff:poison，触发 meta_clicked 留在原页，直接打开 buff:poison 均成功。建议修链接，不补造页面。人工清空手写页后旧缓存 161 页、重建 112 页，正常切档未证实换源。

## MOD-14

[#2072](https://github.com/oZlUche/packsoudc/pull/2072) c7e6d38d611823d8b58a8a57a43196ba7c7a5aa5 · [探针与日志](evidence/2026-12-18-qa-slot-combo-encounter/encounter.txt)。两套 146 项通过，含缺共享服务、旧档缺字段不补资格、再入，以及直接读回有效快照替换原未接线断言，保留两轮值和未知键检查。

- 正式 GameSettings.load_from 读含反向 module_switches 的 JSON，字段为 null，逃跑、偷取、四秒均跟 earth_trial。encounter_switch 注入下总键开关各四组合与显示一致。零次数返回 left，固定点关逃跑可退，未计胜负、随机流未变。暂不能将注入覆盖算正式设置可用。
- 单开四秒未开十牌，未估算。十牌可用且已知敌时开有估算、关无估算，未知敌由套件覆盖。默认、显式关、十牌预览开关均实际开战一负，战后随机流哈希相同。未对估算调用计数。财富、借包等本版缺项不计通过。
- 固定掉落，首手命中后次数 3→2，两轮真实保存续玩重放不再扣。总键开关 × 立即或两轮续玩，先取件、收完回战前，再调胜利结算，四组均从六件精确移除被取一件，余五件位置词条相符。matrix 和 compare 中绕过取件或整理的直接结算仅为人工对照，不能据此判重复发放。胜利使用 _settle_won，未自然打赢。

## 命令、退出与限制

证据用 ===== 分段。将 gd 段放对应副本根目录，前缀 timeout 135 godot --headless --path <副本>，关闭 core dump。以下最终运行均退出 0，套件跳过 0、未覆盖 0。探针按输出逐项核对。

```
1838 -s res://tests/run_tests.gd -- test_qa_mod10_sets_compile test_qa_tutorial_claim
1838 -s res://<combo|together|slotsqa|button|kept|records|ruleqa|book2>.gd
2086 -s res://tests/run_tests.gd -- test_mod_192_slot_switch
2071 -s res://tests/run_tests.gd -- test_mod_180_repair_report
2072 -s res://tests/run_tests.gd -- test_mod_14_encounter_host test_mod_12
2072 -s res://<matrix|compare|lootqa>.gd
```

工具和环境另列。#2086、#2071 首次旧类缓存缺新类，均退出 1，分别 6、7 未覆盖，--import 后重跑。#2072 首次数据目录创建失败退出 134，释放临时空间后重跑，与战后退出分开。三次 --import 均 0。百科初稿 bookqa.gd 错用无类型数组超时 124，修正后另跑 book2。坏 JSON、缺定义和写失败提示属负向输入，退出时 ObjectDB、RID、资源残留另保留。未跑地图校验、警告收集器、全套自动图形、阶段全量。真人体验、实机未测。未合并开发或修复候选，未作阶段放行。
