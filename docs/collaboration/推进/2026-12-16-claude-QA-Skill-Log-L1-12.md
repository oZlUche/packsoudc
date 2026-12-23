# QA-Skill-Log L1-12 r1 · fix-04 · 让手战记同名两件

- 单：[QA-Skill-Log「L1-12 A2 新增证据」](../qa/未解决区/QA-Skill-Log.md#yield-live)；共用叙述器部分另在 main 的 PR #1692
- 分支：`fix/QA-Skill-Log-L1-12-r1`（基线 L1-12 `9ab5ec702`，认领 `8f20e23db`）→ PR 目标 `collab/p07-l1-12-skill-yield-run-r1`，**勿合并**

## 原因

让手战记只按 uid 取道具名，两把都是「匕首」时第 9 帧写成「匕首让出…」，分不出让出与接手；事件里也没有开战时的格位，回放只能读之后的背包。

## 改动

- 账目规则 `P07SkillYieldEffect` 新增 `yielder_at / receiver_at`，开 / 没开那一行带 `y_at / r_at`（开战时格位）；`P07SkillYield.attach` 与 `rule_for` 加可空参数，实战 `P07SkillYieldRun.attach_armed` 在开战编译时取两件当下的格位传入；演练与旧调用不带。
- `P07SkillYieldRunText.labels`：同名 → 有格位写「匕首（4, 0）」（与战前屏 at_name 同一写法），没格位或两格相同写「匕首（让出方）／匕首（接手方）」；异名照旧。新增 `n_at / n_yielder / n_receiver` 中英。
- 叙述器让手分支：开 / 没开那一行定下这一方两件的叫法，此后让出、接手、没接手各行沿用。只读这一场的记录，开战后挪背包不改回放。不显示 uid。
- 截图工具加 9b：滚到接手行（实付与剩余）。
- 支付、连击、发现、结算未动。

## 自测

- 新套件 `tests/ui/test_qa_skill_log_yield.gd` 25 项：中英同名格位三行、对手侧、旧记录角色、异名简写、坏记录退回角色、规则字段；正式路线（种子 38，A2 耐力 10）实开一场：开行格位等于开战时背包，三行带「匕首（x, y）」，挪动让出方后重算一字不变。
- `bash tools/test.sh skill_yield` 4 套件 236 项通过，非预期 ERROR 0。
- 变异 2/2 测出：[mutations.txt](../../reports/testing/evidence/2026-12-16-qa-skill-log-l1-12/mutations.txt)
- 中英大号取帧两档 exit 0，接手行可见：[shots.txt](../../reports/testing/evidence/2026-12-16-qa-skill-log-l1-12/shots.txt)（图在项目共享目录 qa-skill-log-l1-12/）。
- `bash tools/warnings.sh` 共 3 条，均非本改动文件。
- 未跑 `--full`：本候选未含 main 的 #1692，技巧连击的共用叙述在图形与实战里仍报格式错误（取帧各 149 条），合流 #1692 后消除。

## 留给 Codex

1. 战前屏「上一场」一句（`last_line`）仍按此刻背包的叫法（`rows` 的 label），与旧行为一致，未改；若要按那一场的格位写，请裁定。
2. 伤害统计面板同样把两把写成「匕首」，不在本单范围，未改。
