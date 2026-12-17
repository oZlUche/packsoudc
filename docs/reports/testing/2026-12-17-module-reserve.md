# 12 月 17 日 · 未分配任务的基线与借势战斗锁

## 结论

MOD-64～72 的九组起点和指定配件可在独立副本运行。共通过 2681 项断言，含重复分层及配套测试。MOD-63 沿用[前轮 63 组](2026-12-17-escape-growth-pairs.md#inputs)，本次未重复计入。新任务的接口、开关和联动尚待开发，本文只核实开工条件。

**玩法问题。** 另跑 [#1913](https://github.com/oZlUche/packsoudc/pull/1913) 的借势配套，137 项通过。原套的[run_plan](https://github.com/oZlUche/packsoudc/blob/b5f371120af9be4d3aab2f5cb89003a344414f33/tests/run/test_mod_52_momentum_growth.gd#L105-L128)把战中升级成功写为预期。背包拿一份借势，按假退开战，结束前调用两次升级，实持从 1 变 3，本场方案仍为 1，下一场读 3。原先只锁本场效果，未锁新增持牌。候选演练已复现，未证实正式战斗页面可操作。[已交检验线独立复核](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#momentum52)。

**工具与预期负例。** 导入与定向测试均退出 0。52 的 run_alone 只适用于无账本副本，本次带 31 因而跳过一项。未见引擎错误或警告。套件内按设计拒绝旧意图、非法操作等用例按对应断言计数，未另计游戏故障。

**未覆盖。** 未跑完整快速层、实机图形、真人、正式宿主、未开发接口及新版角色提案。无头界面测试仅覆盖原演练用例。本次结果不替代独立验收。

<a id="inputs"></a>
## 复现步骤和文件边界

1. 用下表版本分别建空目录，从起点用 git archive 取 assets、core、data、project.godot、tools、tests、ui。复用导入资源缓存，各组独立 HOME、XDG 目录。
2. 按表中顺序临时补入配件 PR 的 `core/run/mod_N/` 与 `tests/run/test_mod_N_*` 及 UID。配件号 22、35、30、24、31 分别对应 #1857、#1864、#1856、#1850、#1859。52 另取 #1859 的 `core/run/faith/` 下 p07_action_ledger、p07_action_ledger_cards、p07_action_ledger_practice 三份脚本和 UID。66 起点已有行动选单原件。无覆盖同名文件，不引入配件分支的其他改动。
3. Godot 4.7.1 stable 运行 `godot --path 目录 --headless --import`，再执行 `godot --path 目录 --headless --script res://tests/run_tests.gd -- 表内过滤参数`。各组末尾节选附后，counts 后的数为该组运行日志中 ERROR 或 WARNING 行数。

| 任务 | 起点 | 配件 | 过滤参数 | 通过 |
|---|---|---|---|---:|
| 64 | [#1879](https://github.com/oZlUche/packsoudc/pull/1879) | [#1857](https://github.com/oZlUche/packsoudc/pull/1857)、[#1864](https://github.com/oZlUche/packsoudc/pull/1864) | `test_mod_43 test_mod_22 test_mod_35 test_mod_40 test_layering` | 279 |
| 65 | [#1754](https://github.com/oZlUche/packsoudc/pull/1754) | 无 | `test_p07_trial_headstart test_layering` | 380 |
| 66 | [#1763](https://github.com/oZlUche/packsoudc/pull/1763) | [#1856](https://github.com/oZlUche/packsoudc/pull/1856) | `test_mod_30 test_p07_trial_revisit test_layering` | 474 |
| 67 | [#1783](https://github.com/oZlUche/packsoudc/pull/1783) | [#1850](https://github.com/oZlUche/packsoudc/pull/1850) | `test_mod_24 test_p07_trial_waymark test_layering` | 486 |
| 68 | [#1774](https://github.com/oZlUche/packsoudc/pull/1774) | [#1857](https://github.com/oZlUche/packsoudc/pull/1857) | `test_mod_22 test_p07_trial_redraw test_layering` | 469 |
| 69 | [#1829](https://github.com/oZlUche/packsoudc/pull/1829) | 无 | `test_mod_19 test_layering` | 64 |
| 70 | [#1832](https://github.com/oZlUche/packsoudc/pull/1832) | 无 | `test_mod_21 test_layering` | 90 |
| 71 | [#1850](https://github.com/oZlUche/packsoudc/pull/1850) | 无 | `test_mod_24 test_layering` | 71 |
| 72 | [#1849](https://github.com/oZlUche/packsoudc/pull/1849) | 无 | `test_mod_23 test_layering` | 368 |
| 52 | [#1913](https://github.com/oZlUche/packsoudc/pull/1913) | [#1859](https://github.com/oZlUche/packsoudc/pull/1859) | `test_mod_52 test_mod_31 test_mod_34 test_layering` | 137 |

| 候选 | 固定版本 |
|---|---|
| [#1879](https://github.com/oZlUche/packsoudc/pull/1879) | [f0da965140756467f8bc52afd43a4a49ec59c4b4](https://github.com/oZlUche/packsoudc/commit/f0da965140756467f8bc52afd43a4a49ec59c4b4) |
| [#1857](https://github.com/oZlUche/packsoudc/pull/1857) | [71981b93b908f9577a2b95fba72d9ba5dac30e40](https://github.com/oZlUche/packsoudc/commit/71981b93b908f9577a2b95fba72d9ba5dac30e40) |
| [#1864](https://github.com/oZlUche/packsoudc/pull/1864) | [1205af2cc9d1331fda87f6860509632e5b029f9d](https://github.com/oZlUche/packsoudc/commit/1205af2cc9d1331fda87f6860509632e5b029f9d) |
| [#1754](https://github.com/oZlUche/packsoudc/pull/1754) | [fe399ddbf7b1ecd351fd00ffefca93ffbdb4f827](https://github.com/oZlUche/packsoudc/commit/fe399ddbf7b1ecd351fd00ffefca93ffbdb4f827) |
| [#1763](https://github.com/oZlUche/packsoudc/pull/1763) | [75b9262746e1e72c472870cd16c2a70d140afb68](https://github.com/oZlUche/packsoudc/commit/75b9262746e1e72c472870cd16c2a70d140afb68) |
| [#1856](https://github.com/oZlUche/packsoudc/pull/1856) | [a7f159cd49ccab660bd8b9a57a8c188c7689979d](https://github.com/oZlUche/packsoudc/commit/a7f159cd49ccab660bd8b9a57a8c188c7689979d) |
| [#1783](https://github.com/oZlUche/packsoudc/pull/1783) | [981450c29b5706a805640167638f9efd8146bee2](https://github.com/oZlUche/packsoudc/commit/981450c29b5706a805640167638f9efd8146bee2) |
| [#1850](https://github.com/oZlUche/packsoudc/pull/1850) | [2559f5f3faa4b74aa0cfc833619aff3f6a2082f3](https://github.com/oZlUche/packsoudc/commit/2559f5f3faa4b74aa0cfc833619aff3f6a2082f3) |
| [#1774](https://github.com/oZlUche/packsoudc/pull/1774) | [dc6654c2aa67eb23fca0b01cf45e11bbd4ddd81f](https://github.com/oZlUche/packsoudc/commit/dc6654c2aa67eb23fca0b01cf45e11bbd4ddd81f) |
| [#1829](https://github.com/oZlUche/packsoudc/pull/1829) | [8f9443e6470c6de46561019c1f8be7ce0ad7aa87](https://github.com/oZlUche/packsoudc/commit/8f9443e6470c6de46561019c1f8be7ce0ad7aa87) |
| [#1832](https://github.com/oZlUche/packsoudc/pull/1832) | [35f80f4d5b8a4791634f561e3f7f9f30b58762c0](https://github.com/oZlUche/packsoudc/commit/35f80f4d5b8a4791634f561e3f7f9f30b58762c0) |
| [#1849](https://github.com/oZlUche/packsoudc/pull/1849) | [48787e4801b300b70d2c186e9a6b13eb026baab6](https://github.com/oZlUche/packsoudc/commit/48787e4801b300b70d2c186e9a6b13eb026baab6) |
| [#1913](https://github.com/oZlUche/packsoudc/pull/1913) | [b5f371120af9be4d3aab2f5cb89003a344414f33](https://github.com/oZlUche/packsoudc/commit/b5f371120af9be4d3aab2f5cb89003a344414f33) |
| [#1859](https://github.com/oZlUche/packsoudc/pull/1859) | [53e42e932ec24a9e5e3c91a06ae2a34b9ab2009b](https://github.com/oZlUche/packsoudc/commit/53e42e932ec24a9e5e3c91a06ae2a34b9ab2009b) |

## 结果节选

```text
4.7.1.stable.official.a13da4feb
64 import=0
64 exit=0
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

只跑含「test_mod_43、test_mod_22、test_mod_35、test_mod_40、test_layering」的套件：5 个
最慢套件（仅计方法执行时间）
  8758.1 ms  12 项  res://tests/test_layering.gd
  332.0 ms  59 项  res://tests/run/test_mod_43_gear_battle.gd
  306.4 ms  84 项  res://tests/run/test_mod_22_appraiser.gd
  126.9 ms  57 项  res://tests/run/test_mod_40_gear_effects.gd
  48.2 ms  67 项  res://tests/run/test_mod_35_search_risk.gd
跳过 0，未覆盖 0

======================================================
通过  279 项断言，5 个套件，耗时 10016 ms
======================================================
65 import=0
65 exit=0
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

只跑含「test_p07_trial_headstart、test_layering」的套件：3 个
最慢套件（仅计方法执行时间）
  7090.4 ms  12 项  res://tests/test_layering.gd
  806.1 ms  334 项  res://tests/ui/test_p07_trial_headstart.gd
  8.1 ms  34 项  res://tests/run/test_p07_trial_headstart.gd
跳过 0，未覆盖 0

======================================================
通过  380 项断言，3 个套件，耗时 8572 ms
======================================================
66 import=0
66 exit=0
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

只跑含「test_mod_30、test_p07_trial_revisit、test_layering」的套件：4 个
最慢套件（仅计方法执行时间）
  6659.3 ms  12 项  res://tests/test_layering.gd
  2854.0 ms  366 项  res://tests/ui/test_p07_trial_revisit.gd
  690.9 ms  39 项  res://tests/run/test_p07_trial_revisit.gd
  687.1 ms  57 项  res://tests/run/test_mod_30_action_choice.gd
跳过 0，未覆盖 0

======================================================
通过  474 项断言，4 个套件，耗时 11527 ms
======================================================
67 import=0
67 exit=0
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

只跑含「test_mod_24、test_p07_trial_waymark、test_layering」的套件：4 个
最慢套件（仅计方法执行时间）
  6890.5 ms  12 项  res://tests/test_layering.gd
  5280.6 ms  376 项  res://tests/ui/test_p07_trial_waymark.gd
  3191.2 ms  39 项  res://tests/run/test_p07_trial_waymark.gd
  2181.2 ms  59 项  res://tests/run/test_mod_24_star.gd
跳过 0，未覆盖 0

======================================================
通过  486 项断言，4 个套件，耗时 18355 ms
======================================================
68 import=0
68 exit=0
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

只跑含「test_mod_22、test_p07_trial_redraw、test_layering」的套件：4 个
最慢套件（仅计方法执行时间）
  6879.8 ms  12 项  res://tests/test_layering.gd
  2607.1 ms  322 项  res://tests/ui/test_p07_trial_redraw.gd
  443.5 ms  51 项  res://tests/run/test_p07_trial_redraw.gd
  289.3 ms  84 项  res://tests/run/test_mod_22_appraiser.gd
跳过 0，未覆盖 0

======================================================
通过  469 项断言，4 个套件，耗时 10987 ms
======================================================
64 counts
0
65 counts
0
66 counts
0
67 counts
0
68 counts
0

4.7.1.stable.official.a13da4feb
69 import=0
69 exit=0
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

只跑含「test_mod_19、test_layering」的套件：2 个
最慢套件（仅计方法执行时间）
  7250.7 ms  12 项  res://tests/test_layering.gd
  455.0 ms  52 项  res://tests/run/test_mod_19_return.gd
跳过 0，未覆盖 0

======================================================
通过  64 项断言，2 个套件，耗时 8007 ms
======================================================
70 import=0
70 exit=0
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

只跑含「test_mod_21、test_layering」的套件：2 个
最慢套件（仅计方法执行时间）
  7182.7 ms  12 项  res://tests/test_layering.gd
  360.6 ms  78 项  res://tests/run/test_mod_21_garden.gd
跳过 0，未覆盖 0

======================================================
通过  90 项断言，2 个套件，耗时 7787 ms
======================================================
71 import=0
71 exit=0
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

只跑含「test_mod_24、test_layering」的套件：2 个
最慢套件（仅计方法执行时间）
  7895.7 ms  12 项  res://tests/test_layering.gd
  2245.4 ms  59 项  res://tests/run/test_mod_24_star.gd
跳过 0，未覆盖 0

======================================================
通过  71 项断言，2 个套件，耗时 10368 ms
======================================================
72 import=0
72 exit=0
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

只跑含「test_mod_23、test_layering」的套件：2 个
最慢套件（仅计方法执行时间）
  7964.1 ms  356 项  res://tests/run/test_mod_23_formation.gd
  7614.9 ms  12 项  res://tests/test_layering.gd
跳过 0，未覆盖 0

======================================================
通过  368 项断言，2 个套件，耗时 15837 ms
======================================================
69 counts
0
70 counts
0
71 counts
0
72 counts
0

4.7.1.stable.official.a13da4feb
52 import=0
52 exit=0
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

只跑含「test_mod_52、test_mod_31、test_mod_34、test_layering」的套件：4 个
最慢套件（仅计方法执行时间）
  7792.2 ms  12 项  res://tests/test_layering.gd
  9.5 ms  66 项  res://tests/run/test_mod_31_ledger.gd
  5.9 ms  30 项  res://tests/run/test_mod_52_momentum_growth.gd
  1.9 ms  29 项  res://tests/run/test_mod_34_feint.gd
跳过 1，未覆盖 0
  跳过 [res://tests/run/test_mod_52_momentum_growth.gd::run_alone] MOD-31 present: the stand-alone check runs on the branch without it

======================================================
通过  137 项断言，4 个套件，耗时 8140 ms
======================================================
```
