# 躲藏、轻步与偷取结算定向复跑

2026-12-17 · [交接决定](../../collaboration/推进/acceptance.md#choice-cost) · [后续任务](../../collaboration/推进/发布/模块化核查与分批改造.md#m45)

## 已交候选

| 起点 | 临时配套 | 过滤词（另加 test_layering） | 断言及退出码 |
|---|---|---|---|
| [#1877](https://github.com/oZlUche/packsoudc/pull/1877) [fb34041af](https://github.com/oZlUche/packsoudc/commit/fb34041afa10cd23cbd4f08a9db64968b367b3e4) | 无 | test_mod_33 | 33 + 12 = 45，退出 0 |
| [#1876](https://github.com/oZlUche/packsoudc/pull/1876) [96c412855](https://github.com/oZlUche/packsoudc/commit/96c412855447e6ee83fbbc310f0910932584e7c1) | [#1866](https://github.com/oZlUche/packsoudc/pull/1866) [3fd39e475](https://github.com/oZlUche/packsoudc/commit/3fd39e475b9a1c72592ef3c0443328251bf9a266) | test_mod_42 test_mod_28 | 53 + 55 + 12 = 120，退出 0 |

MOD-33 覆盖两组 25% 闪过后下一击概率不同、换货旧单、开战后改键和重发。MOD-42 在配套副本实际命中 53 项，含三键组合、第二手掷 89、扣次与原批次选物。#1866 比原卡指定的 db9e05648 仅改 tools/mod_28_theft.gd，未取该工具。合计 165 项，含每版各 12 项分层检查。

## 接续前的同版加载验证

| 起点 | 临时配套 | 过滤词（另加 test_layering） | 断言及退出码 |
|---|---|---|---|
| [#1877](https://github.com/oZlUche/packsoudc/pull/1877) [fb34041af](https://github.com/oZlUche/packsoudc/commit/fb34041afa10cd23cbd4f08a9db64968b367b3e4) | [#1859](https://github.com/oZlUche/packsoudc/pull/1859) [52fd69c50](https://github.com/oZlUche/packsoudc/commit/52fd69c502a7a925bb45a0d90dfc5eda3edbba10) | test_mod_33 test_mod_31 | 33 + 66 + 12 = 111，退出 0 |
| [#1859](https://github.com/oZlUche/packsoudc/pull/1859) [52fd69c50](https://github.com/oZlUche/packsoudc/commit/52fd69c502a7a925bb45a0d90dfc5eda3edbba10) | [#1856](https://github.com/oZlUche/packsoudc/pull/1856) [a7f159cd4](https://github.com/oZlUche/packsoudc/commit/a7f159cd49ccab660bd8b9a57a8c188c7689979d) | test_mod_31 test_mod_30 | 66 + 57 + 12 = 135，退出 0 |
| [#1858](https://github.com/oZlUche/packsoudc/pull/1858) [2286f891e](https://github.com/oZlUche/packsoudc/commit/2286f891e9da77abf2ca394e71b2fe79528f35bc) | [#1856](https://github.com/oZlUche/packsoudc/pull/1856) [a7f159cd4](https://github.com/oZlUche/packsoudc/commit/a7f159cd49ccab660bd8b9a57a8c188c7689979d) | test_mod_26 test_mod_30 | 63 + 57 + 12 = 132，退出 0 |

这三组只验证原有接口能在该版一起运行，重复套件未计入上方交件数字。升级后实际开场、选单扣次和趁乱分流还需分别开发和联测。采集与熬汤沿用[上轮 181 项](2026-12-17-paired-actions.md)。

## 复现与范围

Linux，Godot 4.7.1.stable.official.a13da4feb。逐行单独导出起点的 assets、core、data、project.godot、tools、tests、ui，复用导入资源缓存，隔离 HOME 和 XDG。配套列只从指定提交取 core/run/mod_NN/、tests/run/test_mod_NN_*.gd 及 UID。#1859 另取 core/run/faith/ 下 p07_action_ledger、p07_action_ledger_cards、p07_action_ledger_practice 的脚本和 UID。#1856 另取同目录 p07_action_choice、p07_action_choice_practice 的脚本和 UID。每行替换下例的模块过滤词。

```sh
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd -- test_mod_42 test_mod_28 test_layering
```

五组导入及运行均退出 0，各组跳过与套件自报未覆盖均 0。未见游戏或工具新增错误。过期、停用与重复输入按负例预期检查，无意外错误日志。未复跑全量快速层、正式实局、窗口、实机及真人操作。本报告不覆盖侦察与回看修复，也不放行开发候选。
