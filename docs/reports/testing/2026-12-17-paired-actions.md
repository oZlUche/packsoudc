# 12 月 17 日 · 四份开关候选与配套版本复跑

[交接答复](../../collaboration/推进/acceptance.md#paired-actions) · [首张组合卡](../../collaboration/推进/发布/模块化核查与分批改造.md#m42)

四个独立版本共 207 项功能断言和 48 项分层断言通过。另在四个临时副本中分别加载两组代码，复跑各自现有套件。这一步确认配套脚本可在同版加载并通过原断言。两组效果共用同一操作、账本和存读仍须新卡验证。两表存在重复用例，不累加为独立覆盖数。

## 各候选单独运行

| 送测头 | 首个过滤词 | 功能与分层 | 关注点 |
|---|---|---|---|
| [#1866](https://github.com/oZlUche/packsoudc/pull/1866) [db9e05648](https://github.com/oZlUche/packsoudc/commit/db9e056489175fbc2e6da038992da3ed732339ab) | test_mod_28 | 55 + 12 | 眼力与暗记预告 |
| [#1872](https://github.com/oZlUche/packsoudc/pull/1872) [fe7226cc5](https://github.com/oZlUche/packsoudc/commit/fe7226cc5f62007b670f40ad42ba29f922e20c48) | test_mod_39 | 64 + 12 | 第二手概率、旧报价与重发 |
| [#1873](https://github.com/oZlUche/packsoudc/pull/1873) [c8e81f7d0](https://github.com/oZlUche/packsoudc/commit/c8e81f7d0760b30c3792cc041540a9644ba84174) | test_mod_40 | 57 + 12 | 换装实例、开场盾与直伤 |
| [#1874](https://github.com/oZlUche/packsoudc/pull/1874) [cfe03022c](https://github.com/oZlUche/packsoudc/commit/cfe03022c8dbe707f82be82d9235b69b303eb80f) | test_mod_41 | 31 + 12 | 首次命中和事件顺序 |

## 同版加载

| 起点 | 另取的代码与测试 | 过滤词（另加 test_layering） | 结果 |
|---|---|---|---|
| [#1872](https://github.com/oZlUche/packsoudc/pull/1872) [fe7226cc5](https://github.com/oZlUche/packsoudc/commit/fe7226cc5f62007b670f40ad42ba29f922e20c48) | [#1866](https://github.com/oZlUche/packsoudc/pull/1866) [db9e05648](https://github.com/oZlUche/packsoudc/commit/db9e056489175fbc2e6da038992da3ed732339ab) | test_mod_39 test_mod_28 | 64 + 55 + 12 = 131 |
| [#1873](https://github.com/oZlUche/packsoudc/pull/1873) [c8e81f7d0](https://github.com/oZlUche/packsoudc/commit/c8e81f7d0760b30c3792cc041540a9644ba84174) | [#1857](https://github.com/oZlUche/packsoudc/pull/1857) [71981b93b](https://github.com/oZlUche/packsoudc/commit/71981b93b908f9577a2b95fba72d9ba5dac30e40) | test_mod_40 test_mod_22 | 57 + 84 + 12 = 153 |
| [#1870](https://github.com/oZlUche/packsoudc/pull/1870) [cdf139fd3](https://github.com/oZlUche/packsoudc/commit/cdf139fd32e9d68f893ddb76be947d8ba07859b9) | [#1858](https://github.com/oZlUche/packsoudc/pull/1858) [2286f891e](https://github.com/oZlUche/packsoudc/commit/2286f891e9da77abf2ca394e71b2fe79528f35bc) | test_mod_37 test_mod_26 | 38 + 63 + 12 = 113 |
| [#1832](https://github.com/oZlUche/packsoudc/pull/1832) [35f80f4d5](https://github.com/oZlUche/packsoudc/commit/35f80f4d5b8a4791634f561e3f7f9f30b58762c0) | [#1868](https://github.com/oZlUche/packsoudc/pull/1868) [cf6611a32](https://github.com/oZlUche/packsoudc/commit/cf6611a322ae537166c3dd427116dab07dc822ea) | test_mod_21 test_mod_36 test_qa_gardener_taste | 78 + 72 + 19 + 12 = 181 |

Linux，Godot 4.7.1 stable a13da4feb。每行单独导出起点的 assets、core、data、project.godot、tools、tests、ui，复制导入缓存，隔离 HOME 与 XDG 目录。第二表另从指定提交取对应 `core/run/mod_NN/`、`tests/run/test_mod_NN_*.gd` 及 UID。末行用 #1832 的采集规则，另从 #1868 取 core/run/faith/ 下的 p07_trial_soup.gd、p07_trial_soup_drink.gd 与 UID 供旧测试加载。未覆盖原采集服务。各行依次运行下列命令，第二行按表替换过滤词。

```sh
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd -- test_mod_39 test_mod_28 test_layering
```

八组导入和测试退出码均为 0，跳过 0，套件未覆盖计数 0。未观察到新增玩法失败、工具错误或异常日志。过期拒绝、无资格、缺服务等为预期负例。未独立复跑全量快速层、图形界面、正式实局、真人和实机。不作为交叉交易、修复或阶段验收结论。
