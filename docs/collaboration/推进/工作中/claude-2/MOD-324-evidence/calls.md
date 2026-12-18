# MOD-324 调用说明

- `Mod324Flags.plan(outcomes, flags, has_meta := true)`：照 `SetFlag.apply` 逐条推演（覆盖 / 增减 / 清除，同一选项按顺序叠；空键、没有局外都不写；加到 0 = 拔掉），`flags` 不动；返回 `{flags, rows}`，每行 `at, op（set / add / clear / skip_empty_key / skip_no_meta / other）, flag, value, before, after`。
- `options_view(def, flags, with_meta := true)`：照 `HasFlag.check` 逐项重查旗标条件：`{at, flag_conds, flag_ok, other_conds}`；别的条件（物品、配方等）只计条数，本卡不判。
- `make(flow).choose(i, req := "")`：真流程 `GameFlow.choose_event(i)`；之前快照、推演、之后内存值、局外存档文件读回（`disk`）、`persisted`（盘上 = 内存）、`next`（新值下的条件）。条件没过 → `refused`（原流程什么都不写）；写不进盘 → `not_persisted`（原流程照样返回选上了）。选上了就留回执，同一请求号再交照回执（`replayed`），不再写第二次。
- `disk_flags()`：读 `flow.meta_path` 的局外存档里的旗标；没有文件 = null。
- 开关键名 `event.meta_flags`（常量，供一线接线；本卡不读不写配置）。
