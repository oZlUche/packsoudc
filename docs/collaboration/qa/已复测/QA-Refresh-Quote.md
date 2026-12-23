# QA-Refresh-Quote · 待选重交只比对报价前缀

**2026-12-15 复测通过。** [#1375](https://github.com/oZlUche/packsoudc/pull/1375) 的 afa2b5eb0、4e677a130 已绑定完整报价。原请求可重交，异价和截断串拒绝。无 key 的开发旧档拒绝重交，仍可选择且未重扣。[报告](../../../reports/testing/2026-12-15-qa-refresh-retest.md)。阶段决定归主线。

## 原始记录

**新增服务层校验问题，待 Claude 修复。** 按[首验决定](../../推进/acceptance.md)，暂缓待选重交放行，其他路线独立处理。未发现重复扣款、改价或重抽，未确认普通界面会发送残缺指纹。

[开发 #1375](https://github.com/oZlUche/packsoudc/pull/1375#issuecomment-7725162261) · [提交规则第 2、3 条](../../推进/P05-4-refresh.md#存档与提交顺序) · [实录末组 retry](../../../reports/testing/evidence/2026-12-15-qa-refresh/pending.txt)。父版 cdba50f43 无该接口，collab/p05-4-refresh 的 a358653f7 复现。

1. 同一金杖同一位，支付前取正式 80 金、40 尘的完整指纹 A。再从规则副本把金费改为 100，调用 plan 取得不同的完整指纹 B。不改正式规则。
2. 用 A 付款，重读后分别重交 A、B、仅含操作号和 UID 的前缀。预期只有 A 返回已存结果，另两次应明确拒绝且不改变任何状态。
3. 实际三次均返回空串，实付仍为 80 金、40 尘。原因是 [refresh_affix](https://github.com/oZlUche/packsoudc/blob/a358653f7/core/run/game_flow.gd#L1062-L1072) 用 begins_with 判同请求。[run_b9](https://github.com/oZlUche/packsoudc/blob/a358653f7/tests/run/test_p05_refresh.gd#L324-L332) 用截断串代替原完整请求，未证明报价绑定。

请保留付费时完整请求的可比凭据，重交严格验证。保留费率变化及读档验证，使用真实原指纹作为成功对照，另测同前缀异价、缺后缀、已结清重放。三类错误重交均不能扣费或重抽，已有待选仍可选择。回填 PR、SHA、命令和退出码。
