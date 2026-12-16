# QA-Hunt-Pending-Key · 狩猎战前分标在读档后丢失

**2026-12-16 · 修复候选定向复测通过，未合流。** [#1547](https://github.com/oZlUche/packsoudc/pull/1547) 代码 `08957b722`，头 `baebff8ee`。普通敌人及整数样本单读、双读通过，开战消费预约，换敌、换点、缺场及不匹配标识均未继承。与 #1536、#1544 的合流另见 [狩猎分标](../未解决区/QA-Hunt-Split.md)。 [独立复测及日志](../../../reports/testing/2026-12-16-qa-candidate-recheck.md)

## 历史记录

2026-12-16 · P07-L1-03 [#1531](https://github.com/oZlUche/packsoudc/pull/1531) `4075f86cc`，分支基点 `57b1586ef`。修复已交 [#1547](https://github.com/oZlUche/packsoudc/pull/1547) `08957b722`，[简报与证据](https://github.com/oZlUche/packsoudc/blob/baebff8eec6a2d7da346ac1110e619df089b96de/docs/collaboration/推进/2026-12-16-claude-QA-Hunt-Pending-Key.md)。排查线待复测，沿用修复分支。

修复线程报告，战前确认副标后存读，敌人内容中的整数经 JSON 读回变浮点，原战斗标识变化，开战按换敌清掉已定方案。涉及同一目标的预约恢复。修复前构造整数的用例 4/8 失败，修复后 8 项通过，主线未独立复测。

- 请排查线对照正常敌人与构造数据，确认后读一次、读两次都保留同场主副标，开战锁定一次。实际换敌或目标失效不得沿用。旧算法无法可靠匹配时回到未确认，由玩家重选，不能套给另一场。
- 与 [QA-Hunt-Split](../未解决区/QA-Hunt-Split.md) 的 #1536、#1544 同改宿主，按实际组合版本记录测试与冲突处理。只暂停该恢复路径的放行，手选主标、跨局收藏和其他神继续推进。
