# MOD-200 调用

- `Mod200MenuLibrary.new(flow)`：对象记着请求号 → 成功结果（失败的不记，同号可以重试）。
- `list() -> {open, edit, ver, menus: [{i, name, sig, ref}]}`：只读，编辑关了也照读。`sig` = 摆法摘要；`ref` = `{slot, i, name, sig}`；`ver` = 档位 + 全部名字与摆法的摘要。
- `save(name, req) -> {ok, why, i, ref, replayed}`：把锅里这一锅收成一份。上限 8 份、名字去首尾空白最多 10 字、空名用原默认名、可以重名，都照原 `Canteen`。
- `rename(ref, name, req)` / `delete(ref, req)`：先 `locate(ref)` 找对象。同档，序号上名字和摆法都对就是它；否则按名字 + 摆法找唯一的一份。找不到 `mod200:missing`，不止一份 `mod200:ambiguous`，别的档 `mod200:other_slot`。
- 拒绝：编辑关 `mod200:edit_off`（原 `canteen_open` 这时也关，先报开关）、食堂没开 `mod200:closed`、只读位 `mod200:read_only`、已满 `mod200:full`、锅空 `mod200:empty_pot`、空名改名 `mod200:bad_name`。
- 写局外失败：菜单列表和「锅照的哪份」都退回原样，`mod200:write_failed`。
- 不碰：锅、食材仓库、已吃、上一顿、出发那一锅；不重做 MOD-117 的套用与配料预览。
