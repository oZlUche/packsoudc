# QA-Entrust-Coverage · MOD-05 到来动作诊断 r1 · fix-05 认领记录

- 任务与轮次：[QA-Entrust-Coverage#mod10-a2](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Entrust-Coverage.md#mod10-a2) 第 3 条（`mod05_camp_rules.gd` 把 commission.arrive 列为 OFF_SKIP，与 MOD-10 必需表、GameFlow 到来路径不一致），关联 #qa-1839；复现 reports/testing/2026-12-17-mod10-a2.md。r1，协调 17:56 UTC 分派
- 线程与会话：fix-05（「修复验收返修(五)」）· 会话 session_011mv65cFJFBmfKzLksshiPu
- 认领时间：2026-12-17T18:05Z
- 基线：`collab/mod-10-settle-r1` `a2cd95658`（#1838 头）→ 分支 `fix/QA-Entrust-Coverage-mod05-arrive-r1` → PR 目标 `collab/mod-10-settle-r1`（勿合并）
- 写入范围：`core/meta/mod_05/mod05_camp_rules.gd` 动作表与结算诊断、`tests/run/test_mod_05_camp.gd`、到来相关用例（正式局、非正式局、关后重开、重复吸收）；不改 GameFlow 到来路径与玩法。证据、本记录、简报。MOD-05 原候选 #1797 同一行另核。
- 下次交接点：交 PR 给检验线。
- 状态：已交件 —— 代码与用例 `c2e93318b`，简报 `docs/collaboration/推进/2026-12-17-claude-QA-Entrust-Coverage-mod05-arrive.md`，全量 62182 / 455 EXIT 0。
