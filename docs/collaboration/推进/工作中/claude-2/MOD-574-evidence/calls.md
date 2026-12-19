# MOD-574 调用链（只读）

| 环节 | 位置 | 做什么 |
|---|---|---|
| 走一步 | `RunState.step_to` → `MapTravel.apply(MoveIntent)` | 账单 `actions = 边的 action_cost × action_cost_mult`，熟门熟路的免费步为 0；`clock.spend(last_cost)` 一笔扣完（时钟只发一次 `advanced`），之后宿主发一次 `stepped(id, "step")` |
| 原地等待 | 休息点 / 搜索点事件的选项后果 `PassTime(actions)` → `NodeEvents` 里 `travel.wait(n, "event")` + `waited` → 宿主 `stepped(…, "wait")` | 休息点小歇 1 点、整休 2 点；同样一笔扣、一次 `stepped` |
| 剩余 | `CountdownModule.left() = limit − spent()`，`spent = floor(module_actions(累计行动点) ×(100 + countdown_percent)/100)` | 停用期间的行动点不计（`RunState.module_actions`） |
| 关门判定 | `CountdownModule._on_stepped`：`left() == closes_at` 时发 `notice`；`left() <= 0` 时 `fail("time_out")` | **只认相等**：一下跨过线（多点账单、多扣取整跳 2）不发；剩余没变的一步（零耗）在线上会再发 |
| 关没关 | `CountdownModule.extract_closed(node)`：`left() <= closes_at`（停用时一律不算关） | 地图与撤离按它判，和提示分开 |
| 关门线 | `PaidExtracts.mark_closing(graph, step_limit)`：离出生点最近的免费撤离点，`closes_at = step_limit / 2` | 章节 `closing_extract` 关掉的不标 |
| 停用 / 恢复 | `RunState.set_module_enabled(CountdownModule.ID, on)` | 模块 `paused` 时 `_on_stepped` 直接返回 |
| 提示上屏 | `ui/game/map_screen.gd`：`countdown.notice` → 战报 `_note` + `_hud_host.notice(text, true)` | 文字 `UiText.t("hud.notice_extract_closed")` = 「有一个撤离点关闭了」 |
| 本卡 | `core/run/mod_574/`：`Mod574ClosingWalk`（接上 `notice` / `stepped` / `advanced`，每个动作记一行并独立判越线）、`Mod574Survey`（10 个情形各开一局实走；原配置倒计时 × 进阶多扣比例表） | 不改模块与行走入口，不调回调、不拨时钟 |
