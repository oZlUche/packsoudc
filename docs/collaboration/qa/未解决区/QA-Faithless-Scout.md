# QA-Faithless-Scout · 探头没有计入藏身

2026-12-16 · 待修订与补验。P07-1V [#1527](https://github.com/oZlUche/packsoudc/pull/1527) `2a4d9c97ea6bd89cf6e0cc1963006c0b5b061662` · [交件](https://github.com/oZlUche/packsoudc/blob/8aa83e4742b1c908f8568e23c178ed91a8d84ddf/docs/collaboration/推进/工作中/claude-2/P07-1V.md) · [独立复跑](../../../reports/testing/2026-12-16-scout-and-block.md) · [规则裁定](../../推进/acceptance.md#scout-block)

## 已观察到的差异

种子 7，安德烈乌斯明确无信演练，保留左包 2×3 空位，6 级藏身、12 级探头，选神射手。复跑 [09 探头](https://github.com/oZlUche/packsoudc/blob/8aa83e4742b1c908f8568e23c178ed91a8d84ddf/docs/collaboration/推进/工作中/claude-2/P07-1V-evidence/p07_1v_zh_medium_09_peek.jpg) 后不改摆法接 [10 开战](https://github.com/oZlUche/packsoudc/blob/8aa83e4742b1c908f8568e23c178ed91a8d84ddf/docs/collaboration/推进/工作中/claude-2/P07-1V-evidence/p07_1v_zh_medium_10_fight.jpg)。探头报 1.0 秒首次掉血，同一窗口开战却显示首击 8 全挡，2.0 秒才掉血。背包留空的作用在战前提示中消失。只影响候选估算和复用方，未确认正式游戏损失。

[探头读基础结果，开战另计藏身](https://github.com/oZlUche/packsoudc/blob/2a4d9c97ea6bd89cf6e0cc1963006c0b5b061662/core/run/faith/p07_faithless_scout.gd#L395-L446)。[界面用例](https://github.com/oZlUche/packsoudc/blob/2a4d9c97ea6bd89cf6e0cc1963006c0b5b061662/tests/ui/test_p07_faithless_scout.gd#L90-L111) 和[重放](https://github.com/oZlUche/packsoudc/blob/8aa83e4742b1c908f8568e23c178ed91a8d84ddf/docs/collaboration/推进/工作中/claude-2/P07-1V-evidence/replay.md)分别接受了不一致的预期。请修复线程交独立候选，由排查 Codex 复测。

1. 同一公开摆法、同一生效能力、同一确定命中序列，探头应给 4 秒内经藏身后的首次实际掉血。样例应为 2.0 秒。用新副本在首次付款前填一格使空位失效，或只拿探头，应为 1.0 秒。不要用付费后换装去测新估算，重访和读回必须保留首次结果，注明变化且不再花时间。
2. 保留基础未抵消的 1.0 秒对照。用独立的手算命中序列校验估算和开战，不靠两端调用同一个函数相互证明。并核 18 / 19、毒蛇同刻两段（仍是 1.6 秒）、持续伤害先到、全挡到窗口末、早停与未知。同步修订 UI、核心、工具和表格预期，保留负例，证明移除藏身修正会失败。
3. 补核缺对手配置、随机目标选择、隐藏阶段对三行信息各自的影响，不确定的行标未知。验证只看公开信息、同章同点只计一次、猎手实际移动和体力耗尽的结算优先级。关注中英大号选中战点的深色文字。未来真实战斗接入另核，不要求本修复改公共战斗代码。
