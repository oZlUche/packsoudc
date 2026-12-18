# MOD-317 调用说明

- `Mod317FaithFilter.strip(rolled, items, faith_enabled)`：照 `NodeEvents._strip_faith` 过滤 `dropped / treasure / bounty` 三处（没有的项不新加），输入不动；返回 `{rolled, rows, removed, missing}`。每行 `key, at, id, found, faith, blessed, tag, fate（kept / kept_missing / removed / faith_on）, to（留下后的落位，-1 = 拿掉）`。
- `chest(prize, bonus, items, faith_enabled)`：照 `_faith_ok` 说明精英宝箱必出与多给的两件，归神的换成空、不补抽；返回 `{prize, bonus, rows}`。
- `corpse_ids(events, node, content, rolled, core := false)`：过滤后照原路装包、摆尸体（包的随机数用这个点自己的那条），返回尸体里的物品 id，看直接掉落的实际去向。
- `check_strip(events, rolled)` / `check_chest(events, prize, bonus)`：同输入交原函数对照。
- 输入固定在赐福替换之后（`_bless_rolled` 之后），不改 MOD-294 的变体选择，也不改 MOD-189 的额外奖励资格。
- 开关键名 `loot.faith_filter`（常量，供一线接线；本卡不读不写配置）。
