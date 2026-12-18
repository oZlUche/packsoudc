# MOD-184 调用

- `Mod184QuitSave.table(f) -> {open, mine, theirs, coins}`：只读。`mine` = 自己摆上桌的编号；`theirs` = 商人的、现在在自己棋盘或地上、没付钱的编号。
- `save(f, notice = true) -> {ok, why, returned, wrote, say}`：存一次，不切屏。
  - 先照原样 `cancel_table()`（没付钱的货回商人、自己摆的回自己），`returned` 交出退回的编号。这条原约束不变。
  - 只读位 `mod184:read_only`、盘上局档版本比现在新 `mod184:newer_save`、写错 `mod184:write_failed`：不写，盘上最后有效局档原样。
  - `say` 是给提示用的结果码（saved / failed），`notice` 关了为空；`ok` 和 `why` 不受影响，失败不会被吞掉。
- `save_and_quit(f, notice = true)`：在 `save` 结果上加 `left`。候选做法是写成才 `to_main_menu()`，没写成留在原处，可以再调一次重试。原 `save_and_quit` 不管成没成都回菜单，正式入口不在本卡改。
- `disk_version(path)`：盘上局档版本号。
- 不改：撤桌规则、商店库存与钱包结算、局档格式、`GameFlow.save` / `save_and_quit` 本身。
