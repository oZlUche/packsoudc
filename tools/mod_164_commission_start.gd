## MOD-164：出征委托快照与任务物品发放对照（真实 GameFlow + begin_direct；原入口 commission_snapshot / _issue_commission_items）。
##
##     godot --headless --path . --script res://tools/mod_164_commission_start.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_164_start.gd")


func _rows(out: Array[String], name: String, p: Dictionary, r: Dictionary) -> void:
	for row in p.get("rows", []):
		out.append("| %s | %s | %d | %s | %s | %s | %s | %d | %d |" % [name, row["id"], int(row["stage"]), row.get("item", ""), row["at"], row["why"] if String(row["why"]) != "" else "—",
			"通过" if bool(r.get("ok", false)) else String(r.get("why", "")), int(r.get("issued", 0)), int(r.get("notes", 0))])
	if (p.get("rows", []) as Array).is_empty():
		out.append("| %s | — | — | — | — | %s | %s | %d | %d |" % [name, p.get("why", ""), "通过" if bool(r.get("ok", false)) else String(r.get("why", "")), int(r.get("issued", 0)), int(r.get("notes", 0))])


func _init() -> void:
	var out: Array[String] = ["# MOD-164 出征委托快照与任务物品发放（free_mode；原入口 GameFlow.commission_snapshot / _issue_commission_items）", "", "## 调用点", ""]
	for k in Mod164Run.HOST_POINTS:
		out.append("- %s：%s" % [k, Mod164Run.HOST_POINTS[k]])
	out.append_array(["", "## 情形", "", "| 情形 | 委托 | 步 | 物品 | 落点 | 原因 | 核对 | 发出 | 提示 |", "|---|---|---|---|---|---|---|---|---|"])
	var c := TestSupport.load_content("free_mode")
	var f := T._flow(c)
	f.take_commission(T.W1.LETTER)
	var s := T._start_bare(f, c)
	var p := Mod164Start.plan(f, s)
	_rows(out, "正常", p, Mod164Start.issue(f, s, p["ticket"]))
	var mod := CommissionModule.of(s)
	var one: Dictionary = mod.tracked[0].duplicate()
	var s2 := T._start_bare(f, c)
	CommissionModule.of(s2).tracked = [one, one.duplicate(), {"id": "mod164_no_such", "stage": 0}, {"id": String(T.W1.LETTER), "stage": 99}] as Array[Dictionary]
	var p2 := Mod164Start.plan(f, s2)
	_rows(out, "同名两份 + 缺定义 + 越界", p2, Mod164Start.issue(f, s2, p2["ticket"]))
	var s3 := T._start_bare(f, c)
	T._fill_board(s3, c)
	var p3 := Mod164Start.plan(f, s3)
	_rows(out, "背包满", p3, Mod164Start.issue(f, s3, p3["ticket"]))
	var s4 := T._start_bare(f, c)
	T._fill_board(s4, c)
	s4.storage.capacity = maxi(1, s4.storage.items().size())
	while not s4.storage.is_full():
		s4.storage.admit(ItemInstance.create(c.items.get_def(&"ration"), 0))
	var p4 := Mod164Start.plan(f, s4)
	_rows(out, "两处都满", p4, Mod164Start.issue(f, s4, p4["ticket"]))
	var s5 := T._start_bare(f, c)
	var p5 := Mod164Start.plan(f, s5)
	s5.storage.admit(ItemInstance.create(c.items.get_def(&"ration"), 0))
	_rows(out, "预演后背包变了", p5, Mod164Start.issue(f, s5, p5["ticket"]))
	var m := Mod164Run.attach()
	var s6 := T._start_bare(f, c)
	m.issue(f, s6)
	var again := m.issue(f, s6)
	out.append("| 同一局再进来 | — | — | — | — | — | %s | %d | — |" % ["回放" if bool(again.get("replay", false)) else "重发", T._letters(s6).size()])
	var g := T._flow(c, {"commission": false})
	g.take_commission(T.W1.LETTER)
	var s7 := g.begin_direct(c.chapter, 23)
	_rows(out, "关委托模块", Mod164Start.plan(g, s7), {})
	T.Support.cleanup(T.PREFIX)
	var path := ""
	var args := OS.get_cmdline_user_args()
	var i := args.find("--out")
	if i >= 0 and i + 1 < args.size():
		path = args[i + 1]
	var text := "\n".join(out) + "\n"
	if path != "":
		var fh := FileAccess.open(path, FileAccess.WRITE)
		fh.store_string(text)
	else:
		print(text)
	quit()
