## MOD-87 卸货按实物身份绑定的对照表（只读，不存档、不碰真实一局）：
##     godot --headless --path . --script res://tools/mod_87_unload_identity.gd -- --out table.md
## 一件钢锭选定后：换位、另件移动、同名替换、卸下、同名捡回、重复 uid、换趟、旧档、关卸货 各自的开场复核与真打（a2_unload），
## 并列 MOD-78 货键版对同一操作的判断。退出码 0。
extends SceneTree

const P := preload("res://core/run/faith/p07_brutus_load_practice.gd")


static func _blocks(out: Dictionary) -> String:
	var rows: Array[String] = []
	for h in out["taken"]:
		rows.append("%.2f:%d" % [StatMath.to_float(int(h["t"])), int(StatMath.to_float(int(h["block"])))])
	return " ".join(rows.slice(0, 3))


static func _uid(bag: Mod87Bag, key: String) -> int:
	for r in bag.rows:
		if String(r["key"]) == key:
			return int(r["uid"])
	return -1


static func _spot(bag: Mod87Bag, uid: int) -> Vector2i:
	var inst := bag.grid.get_item(uid)
	for y in range(Mod87Bag.SIZE.y - 1, -1, -1):
		for x in Mod87Bag.SIZE.x:
			if Vector2i(x, y) != inst.origin and bag.grid.can_place_item(inst, Vector2i(x, y), 0):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var path := ""
	var i := args.find("--out")
	if i >= 0 and i + 1 < args.size():
		path = args[i + 1]
	var lines: Array[String] = ["# MOD-87 卸货按实物身份绑定", "", "选定钢锭（03S4）后做一步，再开 a2_unload（时间:格挡，前 3 下）。", "",
		"| 操作 | 实例复核 | 卸 uid | 占格 前→后 | 格挡 | MOD-78 货键版 |", "|---|---|---|---|---|---|"]
	for c in ["none", "move_same", "move_other", "replace", "drop", "pickback", "dup", "trip", "off"]:
		var p := P.open(["03S4"])
		var bag := Mod87Bag.open(p)
		var st := Mod87Unload.new_state()
		var st78 := Mod78Unload.new_state()
		var steel := _uid(bag, "steel")
		var cfg := Mod78Config.from({})
		Mod87Unload.choose(p, cfg, bag, st, steel)
		Mod78Unload.choose(p, cfg, st78, "steel")
		var before := bag.used_cells()
		match c:
			"move_same":
				bag.move(steel, _spot(bag, steel))
			"move_other":
				var ore := _uid(bag, "ore")
				bag.move(ore, _spot(bag, ore))
			"replace":
				bag.replace_same(steel)
			"drop":
				bag.drop(p, steel)
			"pickback":
				bag.drop(p, steel)
				bag.pick(p, "steel")
			"dup":
				var d := bag.to_dict()
				(d["rows"] as Array).append((d["rows"] as Array).filter(func(r: Dictionary) -> bool: return int(r["uid"]) == steel)[0])
				bag = Mod87Bag.from_dict(JSON.parse_string(JSON.stringify(d)))
			"trip":
				p.next_chapter()
			"off":
				cfg = Mod78Config.from({"guard.unload": false})
		var out := Mod87Unload.fight(p, cfg, bag, st, "a2_unload")
		var w78 := String(Mod78Unload.check(p, cfg, st78)["why"])
		lines.append("| %s | %s | %d | %d→%d | %s | %s |" % [c, String(out["m87"]["why"]) if String(out["m87"]["why"]) != "" else "ok",
			int(out["m87"]["uid"]), before, bag.used_cells(), _blocks(out), w78 if w78 != "" else "ok"])
	var p2 := P.open(["03S4"])
	var old := Mod87Run.restore(JSON.parse_string(JSON.stringify(Mod78Run.save(p2, Mod78Config.from({}), Mod78Unload.new_state()))))
	lines.append("| old_save | %s | -1 | — | — | no_pick |" % String(Mod87Unload.check(old[0], old[1], old[2], old[3])["why"]))
	var text := "\n".join(lines) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit(0)
