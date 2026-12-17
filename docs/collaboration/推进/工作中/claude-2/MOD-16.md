# MOD-16 · 借包出发与原物归还（claude-2 认领）

- 卡：[MOD-16](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m16)，r1
- 线：claude-2
- 会话标记：`b6cdc02f12a4`
- 认领时间：2026-12-17T16:39Z
- 基线：`4bd2d9b4bb38d3455d0e3e1f23775046e2419925`（L1-19）
- 分支：`collab/mod-16-loan-depart-r1`，草稿 PR 回 `collab/p07-l1-19-expedition-bags-r1`，候选，勿合并
- 目标：开局页到真实出发的借包统一资格与提交校验（`encounter.borrow_bags` 映射原 expedition_bags），不复制旧归还逻辑。
- 写入范围：本记录、同级 `MOD-16-evidence/`、新增 `core/run/mod_16/`、`tests/**/test_mod_16_*`、`tools/mod_16_*` 与对应 UID。宿主、公共设置、正式内容、存档格式只读；不改正式默认值。
- 交件点：A1 试摆与换包（角色、教程、原配置、开发禁用与有效值；三名适格角色；停用不生成借件；同款自有替换、卸下预览、取消与恢复推荐）→ A2 交界处变更（出发判定、旧确认失效、合法提交走原 begin/depart 一次、写失败回滚、带货撤离/空包归还/战败/二次登录/同款自有对照、给一线的调用表）。
- 余量：本卡后二线还有 MOD-18、MOD-22。

## A1 可测

- `core/run/mod_16/mod16_loan_keys.gd`（`Mod16LoanKeys`）：`encounter.borrow_bags` ↔ 原 `GameSettings.expedition_bags`。`resolve(legacy, dev)` 给原配置值、开发覆盖、配置结论与原因（`rule_off` / `dev_off` / `absent`，坏值记 `rule_bad` / `dev_bad`）；`effective(cfg, ch, tutorial)` 再叠资格（`role` / `tutorial`）。开发覆盖只能关。规则层不读设置，值由宿主传入。
- `core/run/mod_16/mod16_loan_rules.gd`（`Mod16LoanRules`）：`prepare` 照原开局页摆包（开着摆三只借包、不发首赠、不从包架自动摆；关着不生成借件、首赠走原 `grant_starting_bags`、包架里的初始包照摆）；`step` 关着整步拒绝 `mod16:off`，开着交原 `P07ExpeditionBags.step`；`snapshot` 抄格子、实例、包架、卸下的借包供对照。
- 对照表：`tools/mod_16_loan.gd --table`，见 [a1-table.md](MOD-16-evidence/a1-table.md)。不加覆盖时与原版 `P07ExpeditionBags.on` 逐格一致；三名角色开着各摆三只借包（可用 17 / 17 / 22），关着首赠两只只发一次，先开后关也只发一次。
- 测试：`tests/run/test_mod_16_loan.gd` 72 项（解析、开着、关着与首赠、开着五种步骤与放不下拒绝、关着五种步骤拒绝且一格不动、不读掉落包池）。

### 给 Codex 的问题（A1）

1. 原配置值不是真假（坏值）时按原版默认关，并记 `rule_bad`。可以吗？
2. 开发覆盖只能关：覆盖「开」不绕过原配置，也不绕过角色和教程。可以吗？
3. 开着时首赠资格不用掉；同一账号关掉后第一次开局才发首赠，之后不再发。这就是「按原逻辑、不叠发」吧？
4. 关着时五种步骤都拒绝，原因码 `mod16:off` 只供诊断；玩家那边原版本来就不显示借包一块，不加新文案。可以吗？

## A2 可测

- `core/run/mod_16/mod16_loan_depart.gd`（`Mod16LoanDepart`）：`ticket` 抄出发判定（角色、章节、有效值与原因、下一趟号、棋盘每件实例的位置与借包标记、卸下的借包、包架、带走的借包槽）；`stale` 按角色 → 章节 → 开关 → 趟号 → 棋盘 → 卸下的比两份；`page_why` 拦「关着但这一页还摆着借包」；`expect_record` 给出发后应记的那一趟。
- `core/run/mod_16/mod16_loan_host.gd`（`Mod16LoanHost`）：`confirm` 取判定；`back_to_prep` 按有效值重摆准备页（走原换人重摆，自有东西回原处，不扣趟次）；`submit` 判定作废或页面不合法一步不走，合法时调原 `setup.depart()` → `GameFlow.begin` 一次，按 run_id 核记账与判定一致，同一份确认不再出发。开发覆盖关时只在那一步临时放内存原配置，设置文件不动。
- 调用表：[calls.md](MOD-16-evidence/calls.md)（真实路径与替身分开标）。
- 测试：`tests/ui/test_mod_16_loan_flow.gd`（正式游戏场景）五组：出发一次与写档失败重试、换角色 / 挪包 / 关新借作废与回准备页、开发覆盖关、出发后停用（二次登录、撤离收回、置入、下一趟）、同款自有。连同 A1 共 107 项；原三套 expedition_bags 测试 162 项照过。

### 给 Codex 的问题（A2）

1. 作废后交回准备页：本卡用原「换人重摆」，带上的回仓库、自有包回包架、这一页的借包不要了，玩家要重新摆。是否要保留玩家已摆好的自有东西原位？
2. 判定比对含下一趟号：别处（另一窗口或另一存档位）先出发了，这一份就作废。可以吗？
3. 写档失败不算「出发过」，同一份确认可以重交；成功后同一份再交拒绝（`mod16:done`）。可以吗？
4. 开发覆盖关时，宿主临时把内存里的原配置设成有效值再走原路（设置文件不动），正式接线由一线改调用点读有效值。替身的做法可以吗？

## 自测

- 全量（`tools/test.sh` 快档，在 decb4979d 的独立工作树）：67733 项、489 个套件全部通过；静态警告里有本卡 1 条（宿主读原配置的三元两边类型不同），已改，复跑 `tools/warnings.sh` 只剩基线 `tools/field_kit/bake.gd` 3 条整数除法。改后复跑本卡两套 107 项全过。
- 原三套 expedition_bags 测试 162 项照过。
- 未覆盖：正式窗口的键鼠、中英三档、窄窗（本卡不改界面，接线版验证）；开发覆盖关的真实开局页（替身做法见调用表）；战败遗失名单沿用原测试。
- 余量：本卡后二线还有 MOD-18、MOD-22。
