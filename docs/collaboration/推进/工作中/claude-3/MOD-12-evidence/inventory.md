# MOD-12 · 交 MOD-14 的分版本清单与实测差异

基线 L1-22 `636ad7e95`。「在本版」按文件实查（`Mod12Keys.inventory()` 的 listed 与 found 逐项相等，测试里断言）。

| 键 | 卡 | 出处 | 本版 | 负责服务 | 存档 | 共享次数 | 关了实测 |
|---|---|---|---|---|---|---|---|
| encounter.escape | L1-16 | 本版祖先 | 在 | `P07EncounterActions.escape_view / escape / rechallenge` | `run.encounter_actions` | 仅偷后脱身（1） | 不给逃跑、硬按拒绝、再入关；本趟记录与次数一字不差；偷取照常、只扣真实一次 |
| encounter.theft | L1-17 | 本版祖先 | 在 | `P07TheftSettlement.view / steal / pick / won_corpse` | `run.theft_settlement` | 每次真偷（1） | 不给偷取、硬按拒绝；不锁、不掷、`loot_commits` 不动、次数不扣；打赢的战利品 = 同种子开着没偷；逃跑照常且为白逃（0） |
| encounter.four_second | L1-22 | 本版祖先 | 在 | `P07FourSecond.shown / of_run`（只读） | 无 | 无 | 只回 shown / why，不读敌人；开着算多少次本趟存档一字不差；看与不看两局逃跑结果一样 |
| encounter.wealth_preview | L1-14 | `77c255f0d` `core/run/p07/p07_enemy_wealth.gd` | 不在 | — | — | — | 本版无可关；查询关、原因 absent |
| encounter.battle_receipt | L1-15 | `c70b2a1c2` `core/run/p07/p07_battle_receipt.gd`（并改 game_flow / node_events / run_state） | 不在 | — | — | — | 同上 |
| encounter.borrow_bags | L1-19 | `4bd2d9b4b` `core/run/p07/p07_expedition_bags.gd`（宿主开关 `GameSettings.expedition_bags`） | 不在 | — | `meta.expedition_bags` | — | 本版无可关；在 L1-19 副本单独对照（下表） |

## L1-19 借包单独对照（只跑探针，不搬代码）

探针原文 [l1-19-probe.gd.txt](l1-19-probe.gd.txt)，复制进 `4bd2d9b4b` 的临时 worktree 跑：12 项断言通过，退出码 0；探针删掉，L1-19 副本无改动。

| 问 | 实测 |
|---|---|
| 关停后还借不借 | `P07ExpeditionBags.on(false, …)` 为假：开局页不摆、出发不记趟（开关只在 `GameFlow.begin`、开局页、设置页三处读） |
| 旧档里已借的包，第二次登录（开关已关）还得回去吗 | 照还：结算时借包不进包架；空借包当场收回，垫着货的留着；一键置入后借包不进仓库、包架，货照常进仓库 |
| 借包「回包架」 | 关停后照样 = 还回去，包架件数不变 |
| 旧的借包记账 | 第二次登录仍在（下一趟号 2），不清、不补 |
| 借包本体的禁卖禁拆 | 关停后照样拒绝 |

归还、禁卖、禁拆全凭实例上的借包标记认，不读开关（静态查：`settings.expedition_bags` 只出现在上面三处）。所以 L1-19 要关停时不必另加「保留归还」的代码；接线时别把这些凭标记的判断挂到开关下面。
