## MOD-232：一石多杖的候选、实际归属与同种子实战首轮伤害类型对照（真实物品库、原编译、原战斗）。
##
##     godot --headless --path . --script res://tools/mod_232_crystal_load.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_232_load.gd")


func _line(name: String, s: Dictionary, prep: Callable) -> String:
	var g: GridInventory = s["board"]
	prep.call(s)
	var tab := T._tab(g)
	var row := T._row(tab, (s["c"] as ItemInstance).uid)
	var a: int = (s["a"] as ItemInstance).uid
	var b: int = (s["b"] as ItemInstance).uid
	var ft := T._first_types(g, [a, b])
	var who := "—"
	if int(row["staff"]) == a:
		who = "左杖"
	elif int(row["staff"]) == b:
		who = "右杖"
	var ui := int((tab["ui_map"] as Dictionary).get((s["c"] as ItemInstance).uid, -1))
	var ui_who := "左杖" if ui == a else ("右杖" if ui == b else "—")
	return "| %s | %d | %s | %s | %s / %s | %s | %s / %s |" % [name, (row["claimants"] as Array).size(), who,
		String(row["why"]) if String(row["why"]) != "" else "—", _p(row, a), _p(row, b), ui_who,
		ft[a] if String(ft[a]) != "" else "不出手", ft[b] if String(ft[b]) != "" else "不出手"]


func _p(row: Dictionary, uid: int) -> String:
	var w := T._pair(row, uid)
	return "不压" if w == "?" else w


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var db := T._db()
	var earth_c := db.get_def(&"fire_crystal").duplicate(true) as ItemDef
	earth_c.id = &"probe_earth_crystal"
	earth_c.tags.append(&"faith:earth")
	var earth_s := db.get_def(&"magic_staff").duplicate(true) as ItemDef
	earth_s.id = &"probe_earth_staff"
	earth_s.tags.append(&"faith:earth")
	var rod := db.get_def(&"magic_staff").duplicate(true) as ItemDef
	rod.id = &"probe_rod"
	rod.tags = [&"weapon", &"melee", &"magic"] as Array[StringName]
	var out: Array[String] = ["# MOD-232 一石双杖：候选、实际归属与实战首轮", "",
		"两把魔法杖竖放在第 0、3 列，火焰晶石横放在 (1, 0)，压着两把的装载槽；右杖后放。实际归属取原编译 spec.loads；界面列 = 不带参战集合的原 load_assignments(board)。实战：同种子 7，各杖第一下伤害类型。", "",
		"| 情形 | 候选 | 实际给 | 没装原因 | 逐对（左 / 右） | 界面答 | 实战首下（左 / 右） |", "|---|---|---|---|---|---|---|"]
	var none := func(_s: Dictionary) -> void: pass
	out.append(_line("一石双杖", T._two(db), none))
	out.append(_line("左杖重新落下", T._two(db), func(s: Dictionary) -> void: (s["board"] as GridInventory).reseat((s["a"] as ItemInstance).uid)))
	out.append(_line("同序（placed_seq 都 5）", T._two(db), func(s: Dictionary) -> void:
		(s["a"] as ItemInstance).placed_seq = 5
		(s["b"] as ItemInstance).placed_seq = 5))
	out.append(_line("晶石竖放（转向）", T._two(db), func(s: Dictionary) -> void:
		var g: GridInventory = s["board"]
		g.remove((s["c"] as ItemInstance).uid)
		g.place(s["c"], Vector2i(1, 0), 1)))
	out.append(_line("晶石用坏", T._two(db), func(s: Dictionary) -> void: (s["c"] as ItemInstance).state[WearProfile.CHARGES_KEY] = 0))
	out.append(_line("右杖不参战", T._two(db), func(s: Dictionary) -> void: (s["b"] as ItemInstance).set_benched(true)))
	out.append(_line("晶石不参战", T._two(db), func(s: Dictionary) -> void: (s["c"] as ItemInstance).set_benched(true)))
	out.append(_line("大地晶石 · 不奉神", T._two(db, earth_c), func(s: Dictionary) -> void: (s["board"] as GridInventory).select_faith(&"")))
	out.append(_line("大地晶石 · 奉大地", T._two(db, earth_c), func(s: Dictionary) -> void: (s["board"] as GridInventory).select_faith(&"faith:earth")))
	out.append(_line("右杖奉大地 · 不奉神（休眠）", T._two(db, null, null, earth_s), func(s: Dictionary) -> void: (s["board"] as GridInventory).select_faith(&"")))
	out.append(_line("右边是非法杖的棍", T._two(db, null, null, rod), none))
	out.append("")
	out.append("每行实战只有拿到晶石的那把打火焰，另一把物理或不出手，不双供。界面与实际不一致的有两行：「右杖不参战」与「右杖休眠」—— 界面路径不带参战集合，也不看法杖自己休眠，仍答右杖；实际（编译的 social 集合）归左杖。")
	var text := "\n".join(out) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit(0)
