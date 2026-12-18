# MOD-200 对照表

`godot --headless --path . --script res://tools/mod_200_menu_library.gd -- --table`（真食堂；先收 A、B、C 三份，手里拿着三份当时的引用；「盘上」= 重新读局外档的菜单名）

| 情形 | 走法 | 回答 | 内存 | 盘上 |
|---|---|---|---|---|
| 删 A | MOD-200 | 成 | B C | B C |
| 重复删 A | MOD-200 | 成（重放） | B C | B C |
| 拿旧序号改 B | MOD-200 | 成 | B2 C | B2 C |
| 写不进：改 C | MOD-200 | mod200:write_failed | B2 C | B2 C |
| 重试改 C | MOD-200 | 成 | B2 C2 | B2 C2 |
| 编辑关：删 C | MOD-200 | mod200:edit_off | B2 C2 | B2 C2 |
| 删 0 号（A） | 原入口 | 成 | B C | B C |
| 拿旧序号 1 改 B | 原入口 | 成 | B B2 | B B2 |
| 写不进：改 0 号 | 原入口 | 成 | X B2 | B B2 |
