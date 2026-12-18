## MOD-123：普通与精英宝箱开箱交接对照（真实 free_mode 开局经 MOD-06；宝箱表取本章原表）。
##
##     godot --headless --path . --script res://tools/mod_123_chest_open.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_123_chest.gd")


func _init() -> void:
	var c := T._content()
	var out: Array[String] = ["# MOD-123 普通与精英宝箱的开箱交接（free_mode 种子 %d；普通箱 = 改两个普通搜索点，精英箱 = 原 place_elite 档 3、必出 knife、多给 cleaver）" % T.SEED, "",
		"## 调用点", ""]
	for k in Mod123Run.HOST_POINTS:
		out.append("- %s：%s" % [k, Mod123Run.HOST_POINTS[k]])
	out.append_array(["", "## 各开关下开箱", "", "| 开关 | 箱 | 预查 | 档（预报 / 实际） | 件数（范围） | 必出 | 收获 | UID |", "|---|---|---|---|---|---|---|---|"])
	var scenes := [["全开", {}, true], ["map.chest=false", {"map.chest": false}, true], ["map.chest=false 且没给原表", {"map.chest": false}, false],
		["map.elite_chest=false", {"map.elite_chest": false}, true], ["map.search=false", {"map.search": false}, true], ["map.chest=\"yes\"", {"map.chest": "yes"}, true]]
	for sc in scenes:
		for which in ["普通 A", "普通 B", "精英"]:
			var m := T._start(c, sc[1], sc[2])
			var node := T._chest(m, 0) if which == "普通 A" else (T._chest(m, 1) if which == "普通 B" else T._elite(m, 0, &"knife", &"cleaver"))
			var lk := m.look(node)
			var why := String(lk["why"])
			if why != "":
				out.append("| %s | %s | 拒：%s | %d / — | — | — | — | — |" % [sc[0], which, why, int(lk["rarity"])])
				continue
			var r := m.open("o", node, lk["ticket"])
			out.append("| %s | %s | 能开 | %d / %d | %d（%s） | %s | %s | %s |" % [sc[0], which, int(lk["rarity"]), int(r.get("rarity", -1)), int(r.get("n", 0)),
				str(lk["range"]), str(r.get("fixed", [])), ", ".join(PackedStringArray(r.get("found", []))), str(r.get("uids", []))])
	out.append_array(["", "## 其余情形", "", "| 情形 | 结果 |", "|---|---|"])
	var m1 := T._start(c)
	var a := T._chest(m1, 0)
	var b := T._chest(m1, 1)
	var ra := T._open(m1, "a", a)
	m1.close("ca")
	var rb := T._open(m1, "b", b)
	var m2 := T._start(c)
	var a2 := T._chest(m2, 0)
	var b2 := T._chest(m2, 1)
	var rb2 := T._open(m2, "b", b2)
	m2.close("cb")
	var ra2 := T._open(m2, "a", a2)
	out.append("| 同图双箱：先 A 后 B 与先 B 后 A | A %s、B %s |" % ["同" if ra["found"] == ra2["found"] else "不同", "同" if rb["found"] == rb2["found"] else "不同"])
	var m3 := T._start(c)
	var n3 := T._chest(m3, 0)
	var tk: Dictionary = m3.look(n3)["ticket"]
	var o1 := m3.open("o", n3, tk)
	var o2 := m3.open("o", n3, tk)
	out.append("| 开箱同号两次 | 第二次%s，UID %s |" % ["回放" if bool(o2.get("replay", false)) else "又开", "同" if o1["uids"] == o2["uids"] else "不同"])
	out.append("| 换号再开 | %s |" % String(m3.open("o2", n3, tk).get("why", "")))
	var back := T._reload(T._reload(m3, c), c)
	var sb := back.run.events.current_search
	out.append("| 开箱后两轮存读 | %s；UID %s；能再搜：%s；再开：%s |" % ["接回" if bool(back.restored.get("ok", false)) else String(back.restored.get("why", "")),
		"原样" if sb != null and Mod123Chest.uids_of(sb.haul()) == o1["uids"] else "不同", str(sb.can_search()) if sb != null else "—", String(back.look(back.run.map.get_node(n3.id))["why"])])
	var plain := RunState.from_dict(JSON.parse_string(JSON.stringify(m3.run.to_dict())), c["ch"], c["items"], c["enemies"], c["sets"])
	out.append("| 原流程开箱后存读 | 会话%s，待拾取 %d 件 |" % ["没了" if plain.events.current_search == null else "在", plain.pending_loot.item_count() if plain.pending_loot != null else 0])
	var m4 := T._start(c)
	var n4 := T._chest(m4, 0)
	var s4 := T._chest(m4, 1)
	s4.type = &"search"
	m4.run.events.handle(s4)
	m4.run.events.choose(0)
	out.append("| 开着普通搜索时开箱 | %s |" % String(m4.look(n4)["why"]))
	var text := "\n".join(out) + "\n"
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		var fa := FileAccess.open(args[1], FileAccess.WRITE)
		fa.store_string(text)
		fa.close()
	print(text)
	quit(0)
