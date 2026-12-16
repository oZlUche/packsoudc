# QA-Action-Ledger · 空池落盘与同号不同选择

2026-12-16 · [队列](README.md) · [规则](../../推进/acceptance.md#action-a2) · [主线报告](../../../reports/testing/2026-12-16-p07-encounter-ledger-board.md)

**静读待核。** 涉及 [#1647](https://github.com/oZlUche/packsoudc/pull/1647) `c5d618bd2` 与 [#1642](https://github.com/oZlUche/packsoudc/pull/1642) `cc1de5f5b` 隔离样例。尚未实测下列组合，未证实正式游戏扣费或存档异常。A2 `086f5c2b3` 在上述次数账文件只增地图与信仰状态，两个分支仍在。先看在途修复，避免同改。只影响对应状态提交和重复回复接入。

1. [空池分支](https://github.com/oZlUche/packsoudc/blob/c5d618bd2/core/run/faith/p07_action_ledger.gd#L306-L314) 复制状态后改已知无货、版本、历史，返回 ok=false。[attempt](https://github.com/oZlUche/packsoudc/blob/c5d618bd2/core/run/faith/p07_action_ledger.gd#L168-L172) 在 ok=false 时直接交回这份结果。对照[现有分开用例](https://github.com/oZlUche/packsoudc/blob/c5d618bd2/tests/run/test_p07_action_ledger.gd#L86-L105)，把首次查空的结果交给 attempt，分别模拟写成功与失败。失败应明确告知未写入，返回原状态，不能提前灰显、记历史或推进版本。允许原请求重试。成功才记空一次，均不计手、不扣、不掷。
2. [次数账](https://github.com/oZlUche/packsoudc/blob/c5d618bd2/core/run/faith/p07_action_ledger.gd#L288-L299) 与[选择](https://github.com/oZlUche/packsoudc/blob/cc1de5f5b/core/run/faith/p07_action_choice_practice.gd#L162-L181)、[观察](https://github.com/oZlUche/packsoudc/blob/cc1de5f5b/core/run/faith/p07_action_choice_practice.gd#L368-L376) 命中请求号时先回旧结果。核同一接敌内原请求重发、换动作、改观察点数、换手、换目标及存读后的区分。原样重发只返回第一次回执，不重做。换选择不能把旧成功当成新成功，也不能扣次。只改模拟掷出结果仍以首次为准，保留原负例。

3. 同一规则也适用于 [A2 升级选择](https://github.com/oZlUche/packsoudc/blob/086f5c2b3/core/run/faith/p07_action_ledger_cards.gd#L166-L180)。已选后同升级、同号却换牌时只查请求号。核不同选择不会收到原选牌的成功确认，不会多发奖励。

检验线核对实际调用方是否接纳错误返回，区分纯模块和可达界面。按需派修，沿单补复现、受影响版本、修订 PR、独立复测与退出码。与 [01S4 焦点](QA-Action-Feint.md) 分开。

## 12 月 16 日 · 定向复现，待修复线接回

P2，限演练结果与后续接入。[脚本、步骤、证据与退出码](../../../reports/testing/2026-12-16-qa-action-receipt.md)。#1647 086f5c2b3 首次查空写失败返回新态，演练内部仍保留旧态。#1642 cc1de5f5b 与 #1647 同号换动作、点数、手序或升级牌会回旧成功，未见重复扣次或发牌。换敌拒绝正确。建议按状态变化处理写失败，绑定首次请求的选择和原版本，排除模拟随机结果。请先核后续开发差异，仅补缺口。修复分支、PR、SHA 与独立复测待填。
