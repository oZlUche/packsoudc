# MOD-162 调用

- `Mod162ResumeConfig.resume(d, chapter, items, enemies, sets, current) -> {ok, why, state, mode, settings, paused_before}`：正式续玩，调原 `RunState.from_dict(..., current_switches = 当前设置副本)`。
  - `current` 必须是字典，空表表示全按默认。未传（null）回 `mod162:no_settings`，不会偷偷退回原快照。
  - 局档读不回回 `mod162:bad_save`。
- `replay(d, chapter, items, enemies, sets)`：历史回放，调原 `from_dict(..., current_switches = null)`，按局档原快照还原。不收设置。
- 两者都先复制局档和设置，不回写调用方的字典；回放的配置不进当前设置。
- `rows(r) -> [{key, group, value, source}]`：物品键（`Mod08ItemKeys.keys()`）、进度键（`Mod09Keys.ORDER`）、模块开关（设置里的、局档停着的），逐项给出有效值与来源。
  - 续玩的来源前缀是 `current:`，回放是 `snapshot:`。
  - 前缀后面是原服务记下的细分：物品键为 `cfg` / `legacy` / `default`；进度键为 `key` / `legacy:<旧键>` / `invalid` / `default`；模块为 `key` / `paused` / `default`。
- `resuming(r, d) -> {items, progress, modules}`：只用于续玩，列出这次重新打开的项。
  - 物品键取原 `mod08_resuming`。
  - 进度键与模块取局档里关着、现在开着的。
  - 停用期间不补算，由原服务负责（`mod08_resuming`、`_resuming` → `pause_changed`、`module_skipped`）。
- 事件账 `mod09_ledger` 两种方式都原样带回，已记的事件不再计。
