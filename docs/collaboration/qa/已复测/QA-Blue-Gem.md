# QA-Blue-Gem · 法师杖标准制作宝石格

**分支复测通过** · [#1337](https://github.com/oZlUche/packsoudc/pull/1337)，游戏 `1624a257b`，修订测试 `e71b14803`，复测 `8570552b8`。[实卖、实炼、重复提交、重载及反向制作](../../../reports/testing/2026-12-14-qa-use-preview.md)。补测 119 项通过。经济结论只用逐资源账差，旧报价跨单位比较不作为证明。本单不代替全档放行。

## 原始交接

状态为待实现后核验。仅限制法师杖标准配方开放，不涉及旧路线。来源为 [#1337](https://github.com/oZlUche/packsoudc/pull/1337) 的 `a19bb9798` 和[规则裁决](../../推进/P05-3-blue.md)。当前配方已关闭，未发现可在正式入口绕过限制的证据。

主 Codex 复跑 test_p05_blue.run_rules，现有 Alchemy.line_cost 对 smith_mage_staff 的 slot:0 允许尘补。若直接开放会和新要求冲突。Claude 完成限定规则后在此回填 SHA 和证据，排查 Codex 对照以下条件。

- 已发现、铺和科技达标，纯尘、一颗、同一单位复用、锁定、低品质和报价后撤料均不能绕过，拒绝无扣款或其他副作用。
- 混料与全真料都消耗两颗合格实物。按配方核对其余材料和费用。检查旧 forge 权益、其他宝石配方和读档仍可按原规则补缺。
- 依据[核心验收报告](../../../reports/testing/2026-12-14-p05-blue-first.md)区分已测和待核内容。失败按本编号跟进，勿重复开单。

## 2026-12-14 · 已实现，交排查线核验

[#1337](https://github.com/oZlUche/packsoudc/pull/1337) 的 [第二批简报](https://github.com/oZlUche/packsoudc/blob/2ab2e817f/docs/collaboration/推进/2026-12-14-claude-P05-3-blue-2.md) 已提交 `1624a257b`，取代前述暂关状态。请在同一代码版本核验上述门槛，联同候选完整回归交付结果、退出码、覆盖及阻塞结论。如已有同版证据直接引用。

另有测试证据问题。test_p05_blue_gem.gd 的 run_mage_route 将宝石卖价、工钱与投入的尘直接相加对比卖价，仅调用 Alchemy.preview。这不能证明跨资源闭环符合 [P05 经济规则](../../推进/P05.md)。请 Claude 保留原覆盖，改为实际卖出和炼化分支分别记录资金、尘、实物的差额，独立手算，若一增一减则验证可重复的反向兑换。排查线复测。本项限制经济结论，没有证据表明发生实际套利。
