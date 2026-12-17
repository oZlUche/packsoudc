# 2026-12-17 · 协防、拾荒与鉴宝换装

主线独立定向复跑，四套共 200 项断言通过，MOD-17 两版退出有异常。[开发答复与下一步](../../collaboration/推进/acceptance.md#marcus-return-gear) · [退出清理交接](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#marcus-49)

## 环境与复现

Linux，Godot 4.7.1.stable.official.a13da4feb，medium。按下表分别导出 core、ui、project.godot、data、assets、tools、tests，复用导入缓存，隔离 HOME 和 XDG_DATA_HOME。各副本执行 `godot --headless --import` 后执行 `godot --headless --script res://tests/run_tests.gd -- <过滤词>`。四次导入均退出 0，无警告或错误。各套件自报跳过 0、未覆盖 0，仅指过滤范围。

| 任务 | 实测版本 | 过滤词 | 断言 | 退出码 |
|---|---|---|---:|---:|
| [MOD-17 协防 #1827](https://github.com/oZlUche/packsoudc/pull/1827) | [bb0e1c237](https://github.com/oZlUche/packsoudc/commit/bb0e1c2379b840579c9d3d629a70abc98734325e)，代码 d70319b1c | test_mod_17 | 66 | 0 |
| MOD-17 换位 | [4f1d4568b](https://github.com/oZlUche/packsoudc/commit/4f1d4568bf312d1d2a7e99d9871a2ded363b68f7) 加下述最小文件 | test_mod_17 | 24 | 0 |
| [MOD-19 #1829](https://github.com/oZlUche/packsoudc/pull/1829) | [78b6aeba6](https://github.com/oZlUche/packsoudc/commit/78b6aeba666299dde1a7bff5374d22f68d443492)，代码 9c4d835e2 | test_mod_19 | 52 | 0 |
| [P07-T32 A1 #1830](https://github.com/oZlUche/packsoudc/pull/1830) | [53aaeba61](https://github.com/oZlUche/packsoudc/commit/53aaeba61d22481e4eda3d2db1b53814c2887170) | test_p07_trial_checkedgear | 58 | 0 |

## 亲测结果

**MOD-17**　L1-20 运行实际协防，核同盾组、独立格挡、40% 边界和缺席条件。L1-21 在独立副本仅加 bb0e1c237 的 core/run/mod_17/，将[原探针](https://github.com/oZlUche/packsoudc/blob/bb0e1c2379b840579c9d3d629a70abc98734325e/docs/collaboration/推进/工作中/claude-3/MOD-17-evidence/test_mod_17_l121_probe.gd.txt)放到 tests/run/test_mod_17_l121_probe.gd，核军功牌拖动、预览关闭、非法落点与重拿。两版各自可用，四种开关组合的路由含替身，缺同局两项真服务证据。

**MOD-19**　另跑 `godot --headless --script res://tools/mod_19_return.gd`，退出 0。种子 3、loop、07P3/07P4，1 → 4 → 0 → 4 拾取 → 1 拾取 → 2 战斗。各组耗时 6、回访点 2。

| 情况 | 成功 / 入包 | 重量 | 原演练盾 / 适配层盾 |
|---|---|---:|---|
| 全开、单关预备或单关再试 | 2 / 2 | 3 | 4 / 4 |
| 关发现 | 0 / 0 | 0 | 4 / 4 |
| 关减重 | 2 / 2 | 5 | 4 / 4 |
| 关返程盾 | 2 / 2 | 3 | 4 / 0 |
| 全关 | 0 / 0 | 0 | 4 / 0 |

[适配实现](https://github.com/oZlUche/packsoudc/blob/78b6aeba666299dde1a7bff5374d22f68d443492/core/run/mod_19/mod19_return.gd)的 `_step_unjudged` 借满次数跳判再还原并改写记录。上述结果只支持演练，正式接线须以判定前的接口和实际战斗读取值复核。

**T32**　另跑 `godot --headless --script res://tools/p07/p07_trial_checkedgear.gd -- --table`，退出 0。加工前、A 加工、未查 C 替 A、C 预查后上场的盾与直伤依次为 9/6%、9/4%、6/4%、9/6%。加工后 A 仅留 08P1，换未查 C 后两表只剩 B 与甲，最后 C（8 → 1812000012）同时进入 08P1、08P3。该结论限 A1，未覆盖后续窗口变更。

## 异常与范围

- MOD-17 两版退出均有 ObjectDB 泄漏警告和资源在用错误。L1-20 分别为 67962、4375，L1-21 为 11255、5539，另有 PagedAllocator 和 RID（Shader 1、Texture 143、ShapedTextData 90、Font 7）。归因待检验线核对。非法落点、旧请求等预期拒绝与这些退出错误分开记录。
- 引用 [T30](https://github.com/oZlUche/packsoudc/pull/1820) 与 [T39](https://github.com/oZlUche/packsoudc/pull/1822) 的开发快速档，分别 63015、63144 项断言过，均退出 1，报告记录 5 条独占子窗错误与 3 条 bake 警告。沿用[检验线记录](https://github.com/oZlUche/packsoudc/pull/1826)，未算入本次亲测。
- 未跑阶段全量、自动图形、正式合流、真人或实机。下一步由一线接真实宿主后复核开场与拖动，二线交 T32 窗口回放。无阶段放行结论。
