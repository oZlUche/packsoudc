# QA-Trial-Guard-Contrast · 换成其他角色仍提示挑战未达成

[队列](README.md) · [T09 规则第 2 条](../../推进/acceptance.md#trial-bridge) · [独立输出](../../../reports/testing/evidence/2026-12-17-p07-honor-scout-guard/results.txt)

12 月 17 日，主线交检验线。P3，影响 [#1722](https://github.com/oZlUche/packsoudc/pull/1722) `0bff3159183021bbb4dd1db1b680f6644a2875af` 的构造演练判词。未发现格挡计算偏差。仅暂缓其他角色的说明，二线继续交件和接续。

1. 在该提交运行 Godot 4.7.1 的 `res://tools/p07/p07_trial_guard.gd`，参数 `--replay --lang=en --size=1280x1000`，大字。打开留位目标，交换两面圆盾后取下位置 2 的盾，切到其他角色。
2. 第 14 步原规则为 9，马库斯对照为 11，英文字样为 “Not yet: not Marcus, no Guard; the group is below 11”。回放本身接受这一结果，零不符不能证明符合设计。玩家无法通过调整此角色的盾位完成协防目标。
3. 预期切换后明确「仅供对照，不参与本题」，保留两组值，不提示继续尝试达标。切回马库斯保留摆法，恢复该题判定。保留同值独立层的失败提示及折叠目标对照。

检验线先核开发后续提交，若已处理只补复验。否则协调修复线在同一候选上更新判词与相应断言，避免与在做的 A2 同写。复测中英、切回及提示，不改正式格挡规则。

## 12 月 17 日 · 候选已有跟改

[开发交件](https://github.com/oZlUche/packsoudc/blob/2c613451f2003495662e094a6d955d57e14be210/docs/collaboration/推进/工作中/claude-2/P07-T09.md) 头 2c613451f，代码 [eacd4bb26](https://github.com/oZlUche/packsoudc/commit/eacd4bb266b0781798d79a634cad6243c16c8406)。静读见其他角色走独立对照文案，提示受角色条件约束。原回放与断言同步变更。检验线按上方第 14 步与切回复核，不重复派修。本行不作复测结论。

### 2026-12-17 · [独立复测通过](../../../reports/testing/2026-12-17-qa-trial-view.md)

#1722 eacd4bb26 → 2c613451f。中英大字第 14 步及独立切回确认通过，位置 2 仍为空，判词依次为达成、仅对照、达成。同值独立层和折叠对照正常。仅归档本分项，开发候选仍未合并。
