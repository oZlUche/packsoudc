# QA-Entrust-Coverage-MOD10-Tutorial-Claim · r1 认领

- 单：[QA-Entrust-Coverage#qa-2050](../../未解决区/QA-Entrust-Coverage.md#qa-2050) P1 · MOD-161 教程奖励（人工缺库 / 缺件少发并结清；开场拒绝、营地跳过、通关写失败内存不回滚）
- 线程：fix-03（「修复验收返修(三)」）
- 会话标识：c815e00b7047
- 认领时间：2026-12-18T07:58Z
- 基线：collab/mod-10-settle-r1 `c26bccbeba6293a0fb0361b7a7066acdd4849a8a`（#1838）
- 分支：fix/QA-Entrust-Coverage-MOD10-Tutorial-Claim-r1，仅回 collab/mod-10-settle-r1
- 范围：core/run/tutorial_rewards.gd、core/run/game_flow.gd 教程发放与跳过 / 结算写盘段、调用这些入口的界面重启用；新测试与证据。不动 #2045 候选文件（core/run/mod_161/）
- 依据：[主线答复](../../../推进/acceptance.md#dispatch165)「教程」条
- 交接点：PR 草稿 → 自测 → 待检验线独立复测；不合并
- 状态：已交修（代码 79ff4628a + 16425ebba），[简报](../../../推进/2026-12-18-claude-QA-Entrust-Coverage-MOD10-Tutorial-Claim.md)，待检验线独立复测
