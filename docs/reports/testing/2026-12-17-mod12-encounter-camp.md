# MOD-12 遭遇开关与借包分版核验、MOD-05 交件增量

[原始输出](evidence/2026-12-17-mod12-encounter-camp/results.txt) · [开发答复](../../collaboration/推进/acceptance.md#encounter-12) · [报告索引](README.md)

主 Codex 独立执行。Linux Godot 4.7.1 stable a13da4feb，按下列版本分别导出 core、ui、project.godot、data、assets、tools、tests。复用导入资源缓存，每份独立 HOME。各跑 `godot --headless --import` 和 `godot --headless --script res://tests/run_tests.gd -- <筛选>`。三次导入与三次测试均退出 0，套件跳过 0。仅同意下列范围交接。

## [MOD-12 #1802](https://github.com/oZlUche/packsoudc/pull/1802)

**本版适配层通过，宿主尚未接入。** 实测 [6f7a010e6b1325552233e83cab64f32de365b8c7](https://github.com/oZlUche/packsoudc/commit/6f7a010e6b1325552233e83cab64f32de365b8c7)，交件头 489ee7e8a 仅补记录和证据。核对五个新增脚本与测试，筛选 `test_mod_12`，80 项。

- 只读两次遭遇事实，原记录、次数及战利品编号不动。关逃跑，旧请求被拒，不能再挑战，仍可偷取，重复请求只扣一次。关偷取不锁批、不扣共享次数，胜利战利品与同种子未偷对照一致。移除共享服务时偷取拒绝、免费逃跑可用。
- 已偷中待选后模拟缺快照的旧档，关闭偷取仍可凭原回执取件，新请求被挡。四秒估算重复查询不改存档，关闭无估算，空敌人和非适用角色未展示，两局逃跑结果及掷点一致。
- 测试包装显式携带快照，两次 JSON 往返保留关闭值与未知键。原宿主独自读回显示 missing。缺次数、未知敌与旧档分别用移除技能、空战点与删除快照构造。未实测真实页面、正式存档接线、旧留守点收尾、已取后胜利去重及财富显示与结算同版组合。
- 退出报 43129 个 ObjectDB 对象、4829 份资源，沿 [QA-Entrust-Coverage](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#qa-1799) 跟踪。未据此判断实际长局泄漏。

## L1-19 借包独立对照

在 [4bd2d9b4bb38d3455d0e3e1f23775046e2419925](https://github.com/oZlUche/packsoudc/commit/4bd2d9b4bb38d3455d0e3e1f23775046e2419925) 临时副本将[已交探针原文](https://github.com/oZlUche/packsoudc/blob/489ee7e8ad8ae416e898e828c28bb63077df568a/docs/collaboration/推进/工作中/claude-3/MOD-12-evidence/l1-19-probe.gd.txt)原样放入 tests/run/test_mod12_probe_bags.gd，筛选 `test_mod12_probe_bags`，12 项。关新借，旧记录保留下一趟号 2，空包回收，载刀借包在置入后归还，小刀入库一次，包架不增，借包本体拒售拆。使用已构造的撤离结果和局外存读，未跑两次真实登录。L1-22 没有该模块。

## [MOD-05 #1797](https://github.com/oZlUche/packsoudc/pull/1797)

实测 [5232721fdf8029e90f87d3eb29b34023b27fa829](https://github.com/oZlUche/packsoudc/commit/5232721fdf8029e90f87d3eb29b34023b27fa829)，筛选 `test_mod_05`，133 + 94 项。与[上轮 e7a3bf858](2026-12-17-mod-camp-map-progress.md)相比仅 A2 测试及记录变化，按 227 项记一次。收费预设用替身清单核对实际估价与正值，委托无已接单改为显式跳过，本次未跳过。仍沿用原卖出与营地旧键映射，07 接线时按新规则另验。开发报告中全量静态检查失败与更换警告端口的情况仅引用，未复跑全量，未宣称告警清零。

上述关闭、拒绝及缺字段为预期对照。借包、营地未见同类退出错误。本轮未做图形、真人体验、实机或阶段完整回归。
