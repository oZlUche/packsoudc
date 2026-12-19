## MOD-367：留白词条与孤王行囊逐件核对表（[Mod367RoomCheck]）。只读，不改 BuildLayers。
## 把词条清单里每一件（两个朝向）单独放进孤王行囊、带一条留白，从占格重建预期，对照正式编译拆出的实际加成；
## 再把每一件单独放进皮包核留白。
##
##     godot --headless --path . --script res://tools/mod_367_room_table.gd -- [--out=路径.md]
extends CliTool


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var items := ItemDatabase.new()
	items.load_dir()
	var r := ItemAffixes.rules()
	var ids: Array = (r.get("items", {}) as Dictionary).keys()
	ids.sort()
	var lines: Array[String] = ["## MOD-367 留白 / 孤王逐件核对", "",
		"词条清单 %d 件；每件两个朝向，单独放进孤王行囊（3×2）和皮包（3×3）左上角，带一条留白（值取规则里该属性的数）。留白要空 %d 格。" % [
			ids.size(), Mod367RoomCheck.min_free()], "",
		"| 道具 | 属性 | 包 | 朝向 | 占格 | 空格 | 留白 预期 / 实际 | 孤王 预期 / 实际 | 孤王没给的原因 | 重建和棋盘一致 | 对上 |",
		"|---|---|---|---|---|---|---|---|---|---|---|"]
	var n := 0
	var bad := 0
	var skipped: Array[String] = []
	var room_vals: Dictionary = ((r.get("candidates", {}) as Dictionary).get("room", {}) as Dictionary).get("values", {})
	for id in ids:
		var def := items.get_def(StringName(id))
		if def == null:
			skipped.append(String(id))
			continue
		var stat := String(r["items"][id])
		for bag_id in [&"lone_king_pack", &"bag_leather"]:
			for rot in [0, 1]:
				var board := GridInventory.new(Vector2i(6, 4), 1, true)
				board.place(ItemInstance.create(items.get_def(bag_id)), Vector2i.ZERO)
				var inst := ItemInstance.create(def, rot)
				if not board.place(inst, Vector2i.ZERO, rot):
					continue
				inst.state[ItemAffixes.KEY] = {"v": 1, "src": "mod367", "slots": 1, "rolls": [{"id": "room", "value": int(room_vals.get(stat, 2))}]}
				var c := Mod367RoomCheck.check(board)
				if c["rows"].is_empty():
					continue
				var row: Dictionary = c["rows"][0]
				n += 1
				bad += 0 if bool(c["ok"]) else 1
				lines.append("| %s | %s | %s | %d | %d | %d | %s / %s | %s / %s | %s | %s | %s |" % [id, stat, bag_id, rot, inst.cells().size(), row["free"],
					_n(row["room_expect"]), _n(row["room_actual"]), _n(row["solo_expect"]), _n(row["solo_actual"]), row["solo_why"] if row["solo_why"] != "" else "—",
					"是" if (c["board_bad"] as Array).is_empty() else "否", "是" if bool(c["ok"]) else "否"])
	lines.insert(4, "共 %d 行，对不上 %d 行；放不进左上角的朝向跳过；没有定义的 %s。" % [n, bad, "无" if skipped.is_empty() else ", ".join(skipped)])
	lines.insert(5, "")
	var md := "\n".join(lines) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 %s（%d 行，对不上 %d）" % [out, n, bad])
	else:
		print(md)
	finish(0)


static func _n(v: Variant) -> String:
	return "%.1f" % StatMath.to_float(int(v))
