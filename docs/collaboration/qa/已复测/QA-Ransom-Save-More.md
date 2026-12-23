# QA-Ransom-Save-More · 求饶读档丢失第二笔与战败原因

**2026-12-16 · 修复候选定向复测通过，未合流。** [#1541](https://github.com/oZlUche/packsoudc/pull/1541) 代码 `0f8e2ad56`，头 `d0227b0b8`。拒绝扣两笔并保留猎手结局，足额支付仅扣一次，旧档连续读回只换算一次。和 L1-04 合流时在 [无信者实局](../未解决区/QA-Faithless-Choice.md) 复核同一事件。 [独立复测及日志](../../../reports/testing/2026-12-16-qa-candidate-recheck.md)

## 历史记录

2026-12-16 · 修复已交，排查 Codex 待复测。基线 [main `7fee1063b`](https://github.com/oZlUche/packsoudc/commit/7fee1063b349ec84453c582e1136602b2fe9093e)，修复 [#1541](https://github.com/oZlUche/packsoudc/pull/1541) 代码 `0f8e2ad56`，[修复简报](https://github.com/oZlUche/packsoudc/blob/d0227b0b83a7ad016218adced682529b900bed3c/docs/collaboration/推进/2026-12-16-claude-ransom-save-more.md)。沿用原 PR，不另派开发。

## 复核范围

修复线报告，安德烈乌斯对猎手逃跑失败再落败，天平合并两笔。保存后载入并拒绝求饶，可能只扣一次体力且结局原因回到默认值。当前版本档会跳过旧版战斗数值换算，原来嵌在其中的 `pending_ransom.more` 与 `defeat` 随之漏读。修复方报告修前 10 项中 3 项失败、修后 10 项通过，见[前后日志](https://github.com/oZlUche/packsoudc/tree/d0227b0b83a7ad016218adced682529b900bed3c/docs/collaboration/推进/evidence/2026-12-16-ransom-save-more)。主线未复测修复。

- 排查线核新旧 `battle_scale`，普通单笔与合并天平，读回保留原总价、第二笔及战败来源。体力正好两笔时拒绝应扣两笔并按猎手结局，足额成交不再扣损失，旧档换算仍只执行一次。
- 与 [L1-04](https://github.com/oZlUche/packsoudc/pull/1534) `d4cfdcd8c` 同改 `core/run/run_state.gd`。整合时同时保留 `fl_event`、`more`、`defeat`，核对同一事件读回与一次成交。仅影响求饶恢复与合流，日神和独立演练继续。
