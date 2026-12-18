## MOD-140：待拾取单拿 / 全拿 / 离屏落地 / 放弃对照（真实 free_mode 开局；原入口 = RunState.take_loot / take_all_loot / drop_encounter_loot / discard_loot）。
##
##     godot --headless --path . --script res://tools/mod_140_loot_receipt.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_140_loot.gd")


func _state(s: RunState) -> Array:
	var out: Array = []
	for it in s.board.items():
		var inst := it as ItemInstance
		out.append(["b", String(inst.def.id), inst.origin.x, inst.origin.y])
	for it in s.storage.items():
		out.append(["g", String((it as ItemInstance).def.id)])
	if s.pending_loot != null:
		for it in s.pending_loot.items():
			out.append(["p", String((it as ItemInstance).def.id)])
	out.sort()
	return out


func _plan(d: Dictionary) -> String:
	var b := 0
	var g := 0
	var l := 0
	for k in d:
		match String(d[k]):
			"board": b += 1
			"storage": g += 1
			_: l += 1
	return "上板 %d / 落地 %d / 留下 %d" % [b, g, l]


func _init() -> void:
	var out: Array[String] = ["# MOD-140 待拾取的单拿、全拿、离屏与放弃（free_mode；本层预演 → 确认 vs 原入口直接调）", "", "## 调用点", ""]
	for k in Mod140Run.HOST_POINTS:
		out.append("- %s：%s" % [k, Mod140Run.HOST_POINTS[k]])
	out.append_array(["", "## 全拿", "", "| 情形 | 预演 | 本层 | 原入口 | 原入口后待拾取 / 丢掉 | 本层后待拾取 |", "|---|---|---|---|---|---|"])
	for cs in [["空板", false, 0], ["满板（地面不限）", true, 0], ["满板 + 地面只剩一格", true, 1]]:
		var a := T._run()
		var b := T._run()
		if bool(cs[1]):
			T._fill_board(a)
			T._fill_board(b)
		T._corpse(a)
		T._corpse(b)
		if int(cs[2]) > 0:
			a.storage.capacity = a.storage.item_count() + int(cs[2])
			b.storage.capacity = b.storage.item_count() + int(cs[2])
		var lk := Mod140Loot.look(a)
		var res := Mod140Loot.take_all(a, lk["ticket"])
		var n_b := b.pending_loot.item_count()
		var g0 := b.storage.item_count()
		var bd0 := b.board.item_count()
		var got := b.take_all_loot()
		var lost := n_b - got
		out.append("| %s | %s | %s | 拿了 %d（上板 %d、落地 %d） | %s / 丢 %d 件 | %s |" % [cs[0], _plan((lk["take_all"] as Dictionary)["plan"]),
			"成" if bool(res["ok"]) else String(res["why"]), got, b.board.item_count() - bd0, b.storage.item_count() - g0,
			"无" if b.pending_loot == null else str(b.pending_loot.item_count()), lost, "无" if a.pending_loot == null else "保留 %d 件" % a.pending_loot.item_count()])
		a.dispose()
		b.dispose()
	out.append_array(["", "## 其余情形", "", "| 情形 | 结果 |", "|---|---|"])
	var s := T._run()
	var got2 := T._corpse(s)
	var m := Mod140Run.attach(s)
	var lk1 := m.look()
	var pouch := got2["pouch"] as ItemInstance
	var row: Dictionary = {}
	for x in lk1["rows"]:
		if int((x as Dictionary)["uid"]) == pouch.uid:
			row = x
	var r1 := m.take("p", pouch.uid, lk1["ticket"])
	out.append("| 单拿带东西的药草囊 | 预演带走 %s；回执 %s；清空 %d 次 |" % [str(row["with"]), str(r1["moved"]), int(r1["cleared"])])
	var lk2 := m.look()
	var r := got2["ration"] as ItemInstance
	var at := r.origin
	s.pending_loot.remove(r.uid)
	var r2 := T._mk(s, &"ration")
	s.pending_loot.place(r2, at)
	out.append("| 预览后待拾取里换同名件 | 单拿 %s；换上的 %s |" % [String(m.take("w", r.uid, lk2["ticket"])["why"]), "还在" if s.pending_loot.has_item(r2.uid) else "没了"])
	var lk3 := m.look()
	out.append("| 没开搜索就离屏落地 | %s |" % String(m.drop("d0", lk3["ticket"])["why"]))
	T._open_search(s)
	var lk4 := m.look()
	var d1 := m.drop("d", lk4["ticket"])
	var d2 := m.drop("d", lk4["ticket"])
	out.append("| 搜索中途关战利品屏 | %s：%s；同号再来 %s |" % ["成" if bool(d1["ok"]) else String(d1["why"]), str(d1.get("moved", {})), "回放" if bool(d2.get("replay", false)) else "又落"])
	s.dispose()
	var x := T._run()
	T._corpse(x)
	var mx := Mod140Run.attach(x, {"loot.take_all": false, "loot.gift": false})
	var lkx := mx.look()
	out.append("| 关全拿 + 关赠礼 | 全拿 %s；单拿 %s；赠礼 %s |" % [String(mx.take_all("a", lkx["ticket"])["why"]),
		"成" if bool(mx.take("t", int(((lkx["rows"] as Array)[0] as Dictionary)["uid"]), lkx["ticket"])["ok"]) else "拒", "停" if not Mod140Loot.gift_ok(mx.cfg) else "发"])
	var lky := mx.look()
	var dx := mx.discard("x", lky["ticket"])
	out.append("| 明确放弃 | 放弃 UID %s；清空 %d 次 |" % [str(dx["discarded"]), int(dx["cleared"])])
	x.dispose()
	var text := "\n".join(out) + "\n"
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		var fa := FileAccess.open(args[1], FileAccess.WRITE)
		fa.store_string(text)
		fa.close()
	print(text)
	quit(0)
