extends SceneTree
## MOD-299 核对表：自由模式几张开局图上全部敌人，按条目分列缺定义 / 照写落位 / 自己找位 / 另找空位 / 没放下，
## 重摆与 board_of 预览是否一样、原 unplaced_items 是否对得上、预览与实战（隔离）编译输入差在哪、正式编号动没动。只读。
##     godot --headless --path . --script res://tools/mod_299_board_table.gd -- <out.md> [seed_from] [maps]
const M := preload("res://core/run/mod_299/mod299_enemy_board.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else ""
	var seed_from := int(args[1]) if args.size() > 1 else 1
	var maps := int(args[2]) if args.size() > 2 else 3
	var c := TestSupport.content()
	var chapter: ChapterDef = load(ContentPaths.asset_file("chapters", "free_mode"))
	var lines: Array[String] = ["# MOD-299 核对表", "",
		"| 种子 | 点 | 敌人 | 条目 | 缺定义 | 照写 | 自找 | 另找 | 没放下 | 照写时没放下 | 编译件数 | 装载件 | 生命 | 重摆一样 | unplaced 对上 | 编号差异 | 真实差异 |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
	var bad := 0
	var before := ItemInstance._next_uid
	var s := seed_from
	var done := 0
	while done < maps and s < seed_from + 200:
		var run := RunState.start(chapter, s, c["items"], c["enemies"], c["sets"])
		s += 1
		if run == null:
			continue
		done += 1
		for id in run.map.node_ids():
			var n := run.map.get_node(id)
			if not EnemyKit.has_enemy(n.content):
				continue
			var r := M.check(n.content, run.enemies, run.pool, run.items)
			var L: Dictionary = r["lists"]
			var loaded := 0
			for row in (r["preview"].get("rows", {}) as Dictionary).values():
				loaded += 1 if int(row["loaded"]) > 0 else 0
			var same: bool = (r["drift"] as Dictionary).is_empty() and (r["strict_drift"] as Dictionary).is_empty()
			var ok: bool = same and r["unplaced_ok"] and (r["real_diff"] as Dictionary).is_empty()
			bad += 0 if ok else 1
			var uid_keys := {}
			for u in r["uid_diff"]:
				uid_keys[String(u[1])] = true
			lines.append("| %d | %d | %s | %d | %d | %d | %d | %d | %d | %d | %d | %d | %d | %s | %s | %s | %s |" % [s - 1, id, n.content.get("enemy"),
				r["rows"].size(), L[M.MISSING].size(), L[M.PLACED].size(), L[M.FOUND].size(), L[M.MOVED].size(), L[M.UNPLACED].size(),
				r["strict_lists"][M.UNPLACED].size(), int(r["preview"].get("items", 0)), loaded, int(r["preview"].get("hp", 0)),
				"是" if same else "否", "是" if r["unplaced_ok"] else "否", ",".join(uid_keys.keys()), JSON.stringify(r["real_diff"]) if not (r["real_diff"] as Dictionary).is_empty() else "无"])
		run.dispose()
	lines.append("")
	lines.append("正式物品编号：核对前 %d，核对后 %d（%s）。不一致 %d 行。" % [before, ItemInstance._next_uid, "没动" if before == ItemInstance._next_uid else "动了", bad])
	var text := "\n".join(lines) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(1 if bad > 0 or before != ItemInstance._next_uid else 0)
