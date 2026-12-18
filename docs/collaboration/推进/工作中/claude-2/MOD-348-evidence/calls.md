# MOD-348 接口

`const Q := preload("res://core/run/mod_348/mod348_scenario_audit.gd")`（class_name `Mod348ScenarioAudit`）

| 调用 | 返回 | 说明 |
|---|---|---|
| `Q.rebuild(dummy, items)` | `{shape_ok, rows: [{i, raw, id, put, cells, bag, on_bag}], board}` | 新棋盘上逐件重摆，不停在第一件；`put` = ok / unknown / bad_entry / out_of_board / overlap / no_bag / refused；编号流复原 |
| `Q.core_gap(dummy, rows)` | `[{id, want, placed, listed, short}]` | core 优先、否则 picked；按声明顺序；只算摆上了的件（`listed` 另记列了几件） |
| `Q.budget(dummy, items, built = {})` | 原七项 + `bag_cells, on_bag, unknown, unplaced, placed_cells, placed_weight, placed_value, same` | 七项照原口径（认得就算），`same` = 与原 budget_of 一致 |
| `Q.problems(dummy, items, cap = 0, built = {})` | `{rows: [{code, detail, text, entry, in_original}], original, extra, missing}` | 问题列全；`text` 用原写法，`extra` / `missing` 对照原 problems |
| `Q.blocking(probs, allow_dropped)` | `{rows（加 waived, blocks）, blocking, original, same}` | 豁免原因 dropped / dropped_core；`blocking` 中 illegal_layout 去重同原 |
| `Q.batch(dummies, items, cap = 0, allow_dropped = false)` | `{rows, legal, blocked, passed, waived, original, unchanged}` | `legal` 同原口径；`passed` = 不挡的份数；`unchanged` = 输入逐字不变 |

不调整预算，不写任何文件。正式宿主（tools/check_balance_scenarios.gd 等）改不改接、界面与双语归一线。
