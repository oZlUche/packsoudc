# MOD-16 · 交一线的调用表（基线 L1-19 `4bd2d9b4b`）

「真实」= 本卡测试里走的是原文件的这条路；「替身」= 本卡用临时做法顶上，正式接线时要一线改调用点。

| 宿主文件 | 调用点（基线行号） | 现在读的 | 接线后应读 | 本卡测试 |
|---|---|---|---|---|
| `ui/game/setup_screen.gd` | `loans_on`（1840） | `flow.settings.expedition_bags` + 角色 + 教程（`P07ExpeditionBags.on`） | `Mod16LoanKeys.effective(resolve(原配置, 开发覆盖), 角色, 教程)["on"]` | 替身：`Mod16LoanHost.back_to_prep` 在重摆那一步临时把内存里的原配置设成有效值、做完放回 |
| `ui/game/setup_screen.gd` | `_rebuild_board`（2706～2719，首赠与摆包） | `loans_on` | 同上；摆包逻辑可换成 `Mod16LoanRules.prepare`（与原段等价） | 真实：经 `choose_character` 走原段 |
| `ui/game/setup_screen.gd` | `_go_now` → `flow.begin`（2505） | — | 确认时取 `Mod16LoanHost.confirm`，提交时 `submit(setup, 判定)`；作废原因 `mod16:*` 只供诊断，界面回到准备页 | 真实：`submit` 调原 `setup.depart()`（测试经 `FlowSupport.depart` 关出征简报） |
| `ui/game/p07_expedition_bags_box.gd` | `swap / preview / unload / put_back / restore` | `P07ExpeditionBags.step` | `Mod16LoanRules.step(有效值, …)`（关着整步拒绝） | 真实：同一服务；关着的拒绝只在规则层测 |
| `core/run/game_flow.gd` | `begin` 1749～1750 | `settings.expedition_bags` | 有效值 | 替身：`submit` 在出发那一步临时设内存原配置、做完放回；设置文件 md5 不变（测试核） |
| `core/run/game_flow.gd` | `_checkpoint_departure` / 写档失败退回 | — | 不变 | 真实：挡住局外写入，整份退回，重试只记一趟 |
| `core/meta/meta_state.gd` | `put_bag`、`absorb`、`store_all`、`sweep` 等凭 `LOAN_KEY` 的判断 | 实例标记 | 不变，**不要挂到开关下** | 真实：开关关着二次登录后撤离，空包收回、垫货的留着、不进包架仓库 |
| `core/meta/meta_state.gd` | `grant_starting_bags`（首赠） | — | 不变（开着不调） | 真实 + 规则层：开着不用掉资格，关了第一次发、之后不发 |
| 禁卖、禁拆、加工、交货、事件拿走 | `shop_session` / `alchemy` / `smithy` / `faithless_choice` / `event_context` | 实例标记 | 不变 | 原三套 expedition_bags 测试照过（162 项） |

战败遗失名单（`owned_only`）、托付不收包沿用原 `test_p07_expedition_bags_trip.gd` 的对照，本卡没另写。14 的 L1-22 没有借包，没跨版接。
