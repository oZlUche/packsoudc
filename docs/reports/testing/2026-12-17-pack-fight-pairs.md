# 背包选牌与战斗候选的配套验证

主 Codex，2026-12-17。五份独立副本运行原有套件，共 26 个套件次、1,103 项断言通过，含重复运行的公共套件。五次导入和五次定向测试退出均为 0，跳过均为 0。验证取件可行性，尚未验收 MOD-55～59。

## 发现与范围

- **候选 MOD-46 战中还能选牌。** [#1898](https://github.com/oZlUche/packsoudc/pull/1898) 的 [run_snapshot](https://github.com/oZlUche/packsoudc/blob/28f53c46e1a4c638eadfb67017b8acb7d6d296d9/tests/run/test_mod_46_light_growth.gd) 可复现。在下表 55 副本换轻、持三份，确认开战，换货和再次确认均被拒。测试中 `_grow(st, 1, "mid")` 经 open_up、pick 取得第四份。首击仍按 40%，end_fight 后下场为 45%。原断言证明快照不变，也证明持牌能在锁定期增加。按背包阶段决策要求，新增玩家操作应被拒，保留未领机会到战后。仅证实演练接口可写，未证实正式界面有入口。[移交检验](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#light-lock)。
- 换货、旧确认和重复开战拒绝均为预期负例。未见本次工具报错。[#1868](https://github.com/oZlUche/packsoudc/pull/1868)、[#1870](https://github.com/oZlUche/packsoudc/pull/1870) 另报快速层退出 1，[#1836](https://github.com/oZlUche/packsoudc/pull/1836) 另报 MOD-35 磁盘满重排，均不在本次定向范围，未重新归因。
- 未覆盖整局、真人交互、正式存档、完整快速层、合流、尚未实现的跨组件提交和缺件降级。MOD-54 的负数预览来自交件记录，需另验实际显示。

<a id="inputs"></a>
## 取件与复跑

每行从起点提交单独导出 assets、core、data、project.godot、tools、tests、ui。配套 MOD-XX 仅取 `core/run/mod_XX/`、`tests/run/test_mod_XX_*` 和 UID。下列额外脚本均在 `core/run/faith/`，含 .gd 及 UID。只补缺件，56 起点已有 p07_action_choice.gd 和 UID，与 #1856 逐字节相同。

- [#1856](https://github.com/oZlUche/packsoudc/pull/1856) [a7f159cd4](https://github.com/oZlUche/packsoudc/commit/a7f159cd49ccab660bd8b9a57a8c188c7689979d) 取 MOD-30，另取 p07_action_choice、p07_action_choice_practice。
- [#1859](https://github.com/oZlUche/packsoudc/pull/1859) [53e42e932](https://github.com/oZlUche/packsoudc/commit/53e42e932ec24a9e5e3c91a06ae2a34b9ab2009b) 取 MOD-31，另取 p07_action_ledger、p07_action_ledger_cards、p07_action_ledger_practice。
- [#1866](https://github.com/oZlUche/packsoudc/pull/1866) [3fd39e475](https://github.com/oZlUche/packsoudc/commit/3fd39e475b9a1c72592ef3c0443328251bf9a266) 取 MOD-28。
- [#1885](https://github.com/oZlUche/packsoudc/pull/1885) [c160adfb2](https://github.com/oZlUche/packsoudc/commit/c160adfb213dc0d7d580c6e2c551a89bf7d85e4c) 取 MOD-34，另取 p07_trial_dodge。
- [#1891](https://github.com/oZlUche/packsoudc/pull/1891) [9ad9ddafd](https://github.com/oZlUche/packsoudc/commit/9ad9ddafd57b4e3f92b49d63a210fd9674244f29) 取 MOD-49。
- [#1900](https://github.com/oZlUche/packsoudc/pull/1900) [b385c2639](https://github.com/oZlUche/packsoudc/commit/b385c2639cc514f44fe8feca9bf998bbf5d03130) 取 MOD-53。

Linux Godot 4.7.1.stable.official.a13da4feb，临时用户目录，复用导入资源缓存。每份先跑 `godot --headless --path 目录 --import`，再跑 `godot --headless --path 目录 --script res://tests/run_tests.gd -- 筛选列表`。

| 对应卡 | 起点 | 配套 | 筛选列表 | 通过 |
|---|---|---|---|---|
| 55 | [#1898](https://github.com/oZlUche/packsoudc/pull/1898) [28f53c46e](https://github.com/oZlUche/packsoudc/commit/28f53c46e1a4c638eadfb67017b8acb7d6d296d9) | [#1859](https://github.com/oZlUche/packsoudc/pull/1859)、[#1885](https://github.com/oZlUche/packsoudc/pull/1885)、[#1891](https://github.com/oZlUche/packsoudc/pull/1891) | test_mod_46 test_mod_31 test_mod_33 test_mod_34 test_mod_49 test_layering | 308 |
| 56 | [#1897](https://github.com/oZlUche/packsoudc/pull/1897) [a20a83a97](https://github.com/oZlUche/packsoudc/commit/a20a83a97859ef8150dcd8ca123f076beee5d0da) | [#1856](https://github.com/oZlUche/packsoudc/pull/1856)、[#1859](https://github.com/oZlUche/packsoudc/pull/1859)、[#1900](https://github.com/oZlUche/packsoudc/pull/1900) | test_mod_51 test_mod_53 test_mod_41 test_mod_30 test_mod_31 test_layering | 222 |
| 57 | [#1894](https://github.com/oZlUche/packsoudc/pull/1894) [04ae68418](https://github.com/oZlUche/packsoudc/commit/04ae684188ac2c04e465be3ea5cc7e84ec42e173) | [#1859](https://github.com/oZlUche/packsoudc/pull/1859)、[#1866](https://github.com/oZlUche/packsoudc/pull/1866)、[#1856](https://github.com/oZlUche/packsoudc/pull/1856) | test_mod_50 test_mod_42 test_mod_28 test_mod_30 test_mod_31 test_layering | 289 |
| 58 | [#1902](https://github.com/oZlUche/packsoudc/pull/1902) [3206884c9](https://github.com/oZlUche/packsoudc/commit/3206884c99393f5352fce9d4d269011b2435600b) | [#1859](https://github.com/oZlUche/packsoudc/pull/1859)、[#1885](https://github.com/oZlUche/packsoudc/pull/1885) | test_mod_54 test_mod_38 test_mod_31 test_mod_34 test_layering | 168 |
| 59 | [#1870](https://github.com/oZlUche/packsoudc/pull/1870) [ccf87f129](https://github.com/oZlUche/packsoudc/commit/ccf87f1295131ffbe9663c2ab5a0e1510f68737b) | [#1859](https://github.com/oZlUche/packsoudc/pull/1859) | test_mod_37 test_mod_31 test_layering | 116 |

## 原始测试输出

```text
4.7.1.stable.official.a13da4feb
56 identical core/run/faith/p07_action_choice.gd
56 identical core/run/faith/p07_action_choice.gd.uid
55 import=0
55 exit=0
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

只跑含「test_mod_46、test_mod_31、test_mod_33、test_mod_34、test_mod_49、test_layering」的套件：6 个
最慢套件（仅计方法执行时间）
  7141.5 ms  12 项  res://tests/test_layering.gd
  10.6 ms  119 项  res://tests/run/test_mod_49_load_feint.gd
  8.3 ms  49 项  res://tests/run/test_mod_46_light_growth.gd
  8.2 ms  66 项  res://tests/run/test_mod_31_ledger.gd
  1.6 ms  29 项  res://tests/run/test_mod_34_feint.gd
跳过 0，未覆盖 0

======================================================
通过  308 项断言，6 个套件，耗时 7554 ms
======================================================
56 import=0
56 exit=0
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

只跑含「test_mod_51、test_mod_53、test_mod_41、test_mod_30、test_mod_31、test_layering」的套件：6 个
最慢套件（仅计方法执行时间）
  7081.9 ms  12 项  res://tests/test_layering.gd
  656.8 ms  57 项  res://tests/run/test_mod_30_action_choice.gd
  120.9 ms  33 项  res://tests/run/test_mod_51_ambush_start.gd
  99.0 ms  23 项  res://tests/run/test_mod_53_seize_hit.gd
  48.0 ms  31 项  res://tests/run/test_mod_41_wait_hit.gd
跳过 0，未覆盖 0

======================================================
通过  222 项断言，6 个套件，耗时 8442 ms
======================================================
57 import=0
57 exit=0
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

只跑含「test_mod_50、test_mod_42、test_mod_28、test_mod_30、test_mod_31、test_layering」的套件：6 个
最慢套件（仅计方法执行时间）
  6931.1 ms  12 项  res://tests/test_layering.gd
  655.9 ms  57 项  res://tests/run/test_mod_30_action_choice.gd
  112.0 ms  53 项  res://tests/run/test_mod_42_theft_turn.gd
  70.2 ms  46 项  res://tests/run/test_mod_50_theft_ledger.gd
  41.0 ms  55 项  res://tests/run/test_mod_28_theft.gd
跳过 0，未覆盖 0

======================================================
通过  289 项断言，6 个套件，耗时 8253 ms
======================================================
58 import=0
58 exit=0
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

只跑含「test_mod_54、test_mod_38、test_mod_31、test_mod_34、test_layering」的套件：5 个
最慢套件（仅计方法执行时间）
  7061.2 ms  12 项  res://tests/test_layering.gd
  13.0 ms  30 项  res://tests/run/test_mod_54_scurry_growth.gd
  8.1 ms  66 项  res://tests/run/test_mod_31_ledger.gd
  3.3 ms  31 项  res://tests/run/test_mod_38_rat.gd
  1.6 ms  29 项  res://tests/run/test_mod_34_feint.gd
跳过 0，未覆盖 0

======================================================
通过  168 项断言，5 个套件，耗时 7417 ms
======================================================
4.7.1.stable.official.a13da4feb
59 import=0
59 exit=0
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

只跑含「test_mod_37、test_mod_31、test_layering」的套件：3 个
最慢套件（仅计方法执行时间）
  6667.7 ms  12 项  res://tests/test_layering.gd
  8.0 ms  66 项  res://tests/run/test_mod_31_ledger.gd
  1.1 ms  38 项  res://tests/run/test_mod_37_ransom_tray.gd
跳过 0，未覆盖 0

======================================================
通过  116 项断言，3 个套件，耗时 6997 ms
======================================================
```
