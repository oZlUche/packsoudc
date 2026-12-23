# 佯退、鉴宝与求饶定向复跑

2026-12-17 · [交接裁决](../../collaboration/推进/acceptance.md#gear-ransom-feint) · [模块化任务](../../collaboration/推进/发布/模块化核查与分批改造.md#m48)

## 交件复跑

| 起点 | 临时配套 | 过滤词（另加 test_layering） | 断言 |
|---|---|---|---|
| [#1885](https://github.com/oZlUche/packsoudc/pull/1885) [1d22d3567](https://github.com/oZlUche/packsoudc/commit/1d22d356782d345e6070a3ebf14bbb7bca555784) | 无 | test_mod_34 | 29 + 12 = 41 |
| [#1879](https://github.com/oZlUche/packsoudc/pull/1879) [f0da96514](https://github.com/oZlUche/packsoudc/commit/f0da965140756467f8bc52afd43a4a49ec59c4b4) | [#1857](https://github.com/oZlUche/packsoudc/pull/1857) [71981b93b](https://github.com/oZlUche/packsoudc/commit/71981b93b908f9577a2b95fba72d9ba5dac30e40) | test_mod_43 test_mod_22 | 59 + 84 + 12 = 155 |
| [#1882](https://github.com/oZlUche/packsoudc/pull/1882) [eaef9a79d](https://github.com/oZlUche/packsoudc/commit/eaef9a79d00dd7236735c227e56f0e19a9f774ca) | [#1858](https://github.com/oZlUche/packsoudc/pull/1858) [2286f891e](https://github.com/oZlUche/packsoudc/commit/2286f891e9da77abf2ca394e71b2fe79528f35bc) | test_mod_44 test_mod_26 | 42 + 63 + 12 = 117 |

合计 313 项，含新卡 130 项、配套 147 项和三次分层各 12 项。#1885 后续 c160adfb2 仅改认领记录。佯退覆盖必闪、普通概率、耐力与重复事件。鉴宝在含预查模块的副本上覆盖换装、16 组开关、旧意图拒绝和开战重放。求饶在含趁乱模块的副本上覆盖 85% 两侧、八组开关、旧报价与钱物守恒。胜败由演练给定。

## 后续卡的版本检查

| 任务 | 起点 | 临时配套 | 过滤词（另加 test_layering） | 断言 |
|---|---|---|---|---|
| 46 | [#1877](https://github.com/oZlUche/packsoudc/pull/1877) [13d6a53e1](https://github.com/oZlUche/packsoudc/commit/13d6a53e18a85995bd790faa9b975f206b364665) | [#1859](https://github.com/oZlUche/packsoudc/pull/1859) [53e42e932](https://github.com/oZlUche/packsoudc/commit/53e42e932ec24a9e5e3c91a06ae2a34b9ab2009b) | test_mod_33 test_mod_31 | 33 + 66 + 12 = 111 |
| 49 | [#1877](https://github.com/oZlUche/packsoudc/pull/1877) [13d6a53e1](https://github.com/oZlUche/packsoudc/commit/13d6a53e18a85995bd790faa9b975f206b364665) | [#1885](https://github.com/oZlUche/packsoudc/pull/1885) [1d22d3567](https://github.com/oZlUche/packsoudc/commit/1d22d356782d345e6070a3ebf14bbb7bca555784) | test_mod_33 test_mod_34 | 33 + 29 + 12 = 74 |
| 50 | [#1876](https://github.com/oZlUche/packsoudc/pull/1876) [96c412855](https://github.com/oZlUche/packsoudc/commit/96c412855447e6ee83fbbc310f0910932584e7c1) | [#1866](https://github.com/oZlUche/packsoudc/pull/1866) [3fd39e475](https://github.com/oZlUche/packsoudc/commit/3fd39e475b9a1c72592ef3c0443328251bf9a266) 和 [#1859](https://github.com/oZlUche/packsoudc/pull/1859) [53e42e932](https://github.com/oZlUche/packsoudc/commit/53e42e932ec24a9e5e3c91a06ae2a34b9ab2009b) | test_mod_42 test_mod_28 test_mod_31 | 53 + 55 + 66 + 12 = 186 |
| 51 | [#1874](https://github.com/oZlUche/packsoudc/pull/1874) [cfe03022c](https://github.com/oZlUche/packsoudc/commit/cfe03022c8dbe707f82be82d9235b69b303eb80f) | [#1856](https://github.com/oZlUche/packsoudc/pull/1856) [a7f159cd4](https://github.com/oZlUche/packsoudc/commit/a7f159cd49ccab660bd8b9a57a8c188c7689979d) | test_mod_41 test_mod_30 | 31 + 57 + 12 = 100 |
| 52 | [#1885](https://github.com/oZlUche/packsoudc/pull/1885) [1d22d3567](https://github.com/oZlUche/packsoudc/commit/1d22d356782d345e6070a3ebf14bbb7bca555784) | [#1859](https://github.com/oZlUche/packsoudc/pull/1859) [53e42e932](https://github.com/oZlUche/packsoudc/commit/53e42e932ec24a9e5e3c91a06ae2a34b9ab2009b) | test_mod_34 test_mod_31 | 29 + 66 + 12 = 107 |

仅核实原规则与原测试可共同加载运行，交叉操作仍需开发。#1877 从 fb34041af 到 13d6a53e1 仅变更测试文件，#1859 从 52fd69c50 到 53e42e932 仅追加记录。48 沿用[上轮 132 项](2026-12-17-choice-cost.md)。

## 复现

Linux，Godot 4.7.1.stable.official.a13da4feb。每行从起点另导出 assets、core、data、project.godot、tools、tests、ui，复用导入资源缓存，隔离 HOME 与 XDG。配套列取对应提交的 core/run/mod_NN/、tests/run/test_mod_NN_*.gd 与 UID。另在 core/run/faith/ 取下列脚本和 UID。

- #1859 取 p07_action_ledger、p07_action_ledger_cards、p07_action_ledger_practice。
- #1885 作配套时取 p07_trial_dodge。
- #1856 作配套时取 p07_action_choice_practice，沿用起点已有且相同的 p07_action_choice。

每行替换下例的模块过滤词，保留分层检查。

```sh
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd -- test_mod_43 test_mod_22 test_layering
```

八组导入及测试退出码均为 0，跳过与套件自报未覆盖均为 0。未见新增游戏失败、工具错误或异常日志。禁用、过期和非法成交等拒绝为预期负例。未独立复跑快速层、图形界面、正式实局、真人和实机，不作为返修或整阶段通过的依据。
