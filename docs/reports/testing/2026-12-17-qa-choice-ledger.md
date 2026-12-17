# MOD-47 四项行动跨版存读与共享次数

2026-12-17 · main `53cd7a4d4` · [QA-Entrust-Coverage](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#qa-1901) · [主线移交](2026-12-17-choice-restore.md) · [探针](evidence/2026-12-17-qa-choice-ledger/probe.gd.txt) · [运行日志](evidence/2026-12-17-qa-choice-ledger/results.txt)

**P2，独立复现。** 在 [#1888](https://github.com/oZlUche/packsoudc/pull/1888) 代码 `16839174e`、交件 `21f97939094734441ee7655946d73fe5b379554d` 上，行动模块恢复后，四个键各自的显式关闭和非法字符串均变为开启，选单显示对应行动。两种起档下，手动提交原应关闭的偷取都实际消耗一次。未观察到读档自动扣次或补次。范围限演练适配器。

## 复现

Linux Godot 4.7.1.stable.official.a13da4feb。按主线报告构造同一临时父目录下的 ga（#1888 原版，缺 MOD-30）和 gfull（另载 [#1856](https://github.com/oZlUche/packsoudc/pull/1856) `a7f159cd49ccab660bd8b9a57a8c188c7689979d` 的 core/run/mod_30、对应测试及 p07_action_choice、p07_action_choice_practice 脚本与 UID）。两边复用一致的资源缓存，独立 HOME 与 XDG。首次准备副本遇到空间不足，改用相同资源硬链接及单独导出脚本，两个副本均完成 --headless --import，退出 0。未改玩法。

将探针以 probe.gd 放入两版根目录。依序运行下列命令，每步单独使用测试目录，仅经父目录 cases.json 传递测试档。

```sh
godot --path gfull --headless -s res://probe.gd -- start
godot --path ga --headless -s res://probe.gd -- relay
godot --path gfull --headless -s res://probe.gd -- restore
```

每种起档分别轮换 action.escape、action.steal、action.ambush、action.feint，输入布尔 false、字符串 "false" 或缺键，合计 24 档。保留嵌套未知字段，关闭 rest.refill，剩余 2 次并记录已处理的休息号。缺席期每档两轮 Mod47Run 存读并尝试提交。恢复后与同输入直接构造的配置和选单对照，再重新开启休息补次重发原号。两份明确关闭偷取的档另试新确认号。

| 步骤 | 断言 | 退出码 | 判定 |
|---|---:|---:|---|
| start | 36/36 通过 | 0 | 配套起档 12 份 |
| relay | 108/108 通过 | 0 | 增加缺席起档 12 份，缺模块拒绝为预期负例，账本未变 |
| restore | 34/122 失败 | 1 | 16 项开关或原因、16 项选单、2 项显式提交失败 |

缺键 8 档遵守默认开启。恢复时原账本文本、休息号、未知字段样本均保持，原休息号无补发。失败均来自功能断言，无脚本加载错误，探针无跳过分支。未测正式宿主、物品最终归属、完整一局、图形、真人与实机。未触发阶段全量回归。

## 修复与复测边界

Mod47Config.from_dict 在缺席时未接收 mod30 子表，to_dict 写回空表。缺席起档时 from 将行动键放入 unknown，恢复时没有重新解析。建议仅在 MOD-47 配置层保留可还原的行动设置，区分缺键、坏值和显式关闭。复测时保留两种起档及缺席、恢复、同号重发对照，核对关闭项不能新扣费，原有合法结算不变。
