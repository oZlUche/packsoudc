# MOD-52 借势战斗锁独立复测

2026-12-18 · main `ecd3f4222` · [原单](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#qa-1938) · [运行日志](evidence/2026-12-18-qa-momentum-lock/results.txt)

**定向通过，待合回。** [#1930](https://github.com/oZlUche/packsoudc/pull/1930) 代码 `d8d4d54aa`、送测头 `7aafe7ff058214bf6aba8f5a7f278889db32a428` 对 [#1913](https://github.com/oZlUche/packsoudc/pull/1913) `b5f371120af9be4d3aab2f5cb89003a344414f33`。游戏差异限 52 升级入口与专属测试。沿用[上次复现](2026-12-17-qa-lock-lean.md)的隔离副本，按交件头替换两处脚本。Linux Godot 4.7.1.stable.official.a13da4feb，各进程独立 HOME、XDG 和演练档。配套版复用导入缓存，含 #1859 `53e42e932` 的 MOD-31 与账本。另取不带这些配件的独立副本，--headless --import 退出 0。

## 运行与结果

在对应副本根目录执行 `godot --headless -s res://tests/run_tests.gd -- <过滤词>`。探针去掉 .txt 放在配套版根目录，运行 `godot --headless -s res://<脚本名>`。

| 版本与入口 | 结果 | 退出码 |
|---|---|---|
| 无 31，test_mod_52 | 1 项通过，跳过依赖 31 的供选、回耐、方案与锁定四项，自报未覆盖 0 | 0 |
| 配套版，test_mod_52 test_layering | 49 项功能、12 项分层通过，跳过无 31 专用 run_alone，自报未覆盖 0 | 0 |
| 配套版，[p52.gd](evidence/2026-12-17-qa-lock-lean/p52.gd.txt) | 原六处失败均消失 | 0 |
| 配套版，[retry52.gd](evidence/2026-12-18-qa-momentum-lock/retry52.gd.txt) | 112 项通过 | 0 |

原探针从一份借势开始，分别有、无战前待选。两轮读回后，战中开新升级、选牌、跳过均返回 mod52:in_fight，状态未改，原成交同号重发不增加持牌。战后合法领取并重发仍为两份，下场按两份结算。

追加对照在 4/10 和满耐下分别开关借势。每个 T22 third_4 事件前做两轮存读，再尝试四类写入和关闭供选后的原成交重发。所有事件行和汇总均与无干扰组一致。四组均闪避三次，关闭时不回耐，开启时上限 10。战后待选只发一次。原套也通过了随机流和战中新增请求战后重新提交的检查。

以上锁定拒绝为预期负例。未见新的游戏异常或测试工具错误。只覆盖演练接口，未验证正式游戏存档、图形、真人或实机，未执行阶段全量回归。
