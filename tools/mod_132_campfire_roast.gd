## MOD-132：篝火烤肉预览与确认对照（真实 free_mode 开局；原入口 = Roast.roast_on_board / roast_all_on_board）。
##
##     godot --headless --path . --script res://tools/mod_132_campfire_roast.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_132_roast.gd")


func _rows(lk: Dictionary) -> String:
	var parts: Array[String] = []
	for r in lk["rows"]:
		var d: Dictionary = r
		parts.append("%d %s → %s（%s）" % [int(d["uid"]), String(d["def"]), String(d["product"]), String(d["land"])])
	for r in lk["skipped"]:
		var d: Dictionary = r
		parts.append("%d 跳过：%s" % [int(d["uid"]), String(d["why"])])
	return "；".join(PackedStringArray(parts)) if not parts.is_empty() else "—"


func _done(res: Dictionary) -> String:
	if bool(res.get("replay", false)):
		return "回放"
	if not bool(res.get("ok", false)):
		return String(res.get("why", ""))
	var parts: Array[String] = []
	for r in res["done"]:
		var d: Dictionary = r
		parts.append("%d → %d %s（%s）" % [int(d["uid"]), int(d["product_uid"]), String(d["product"]), String(d["land"])])
	return "；".join(PackedStringArray(parts))


func _init() -> void:
	var c := TestSupport.load_content("free_mode")
	var raws := T._raws(c)
	var out: Array[String] = ["# MOD-132 篝火烤肉预览与确认（free_mode；本层预览 → 确认 vs 原入口直接烤）", "", "## 调用点", ""]
	for k in Mod132Run.HOST_POINTS:
		out.append("- %s：%s" % [k, Mod132Run.HOST_POINTS[k]])
	out.append_array(["", "## 预览、确认与原入口", "", "| 情形 | 预览（UID 计数前后） | 确认回执 | 原入口烤后棋盘一致 |", "|---|---|---|---|"])
	for cs in [["单件", 1, false], ["三件整包 + 一件杂物", 3, true]]:
		var a := T._at_fire(c, {})
		var b := T._at_fire(c, {})
		var ua: Array = []
		var ub: Array = []
		for i in int(cs[1]):
			ua.append(T._put(a, raws[i % raws.size()]))
			ub.append(T._put(b, raws[i % raws.size()]))
		if bool(cs[2]):
			T._put(a, T._filler(c))
			T._put(b, T._filler(c))
		var r := Mod132Run.attach(a)
		var n0 := ItemInstance._next_uid
		var lk := r.look([] if int(cs[1]) > 1 else [(ua[0] as ItemInstance).uid])
		var n1 := ItemInstance._next_uid
		var res := r.roast("x", lk["ticket"])
		if int(cs[1]) > 1:
			Roast.roast_all_on_board(b)
		else:
			Roast.roast_on_board(b, ub[0])
		out.append("| %s | %s（%d → %d） | %s | %s |" % [cs[0], _rows(lk), n0, n1, _done(res), "是" if _lay(a) == _lay(b) else "否"])
		a.dispose()
		b.dispose()
	out.append_array(["", "## 其余情形", "", "| 情形 | 结果 |", "|---|---|"])
	var s := T._at_fire(c, {})
	var m := Mod132Run.attach(s)
	var x := T._put(s, raws[0])
	var lk1 := m.look([x.uid])
	var at := x.origin
	s.board.remove(x.uid)
	var y := ItemInstance.create(raws[0])
	s.board.place(y, at)
	out.append("| 同名替换后确认 | %s；换上的 %d %s |" % [String(m.roast("s", lk1["ticket"])["why"]), y.uid, "还在" if s.board.get_item(y.uid) != null else "没了"])
	var lk2 := m.look([y.uid])
	var first := m.roast("r", lk2["ticket"])
	out.append("| 同号确认两次 | 第一次 %s，第二次 %s |" % [_done(first), _done(m.roast("r", lk2["ticket"]))])
	var z := T._put(s, raws[0])
	var lk3 := m.look([z.uid])
	var fire := s.travel.current_id
	s.travel.current_id = T._not_fire(s)
	out.append("| 离开篝火 | 预览 %s；旧凭据 %s |" % [String(m.look([z.uid])["why"]), String(m.roast("l", lk3["ticket"])["why"])])
	s.travel.current_id = fire
	s.storage.capacity = s.storage.item_count()
	var pid := Roast.roast_id(raws[0])
	var keep: ItemDef = s.items._defs[pid]
	s.items._defs.erase(pid)
	out.append("| 缺产物定义 | %s |" % _rows(m.look([z.uid])))
	s.items._defs[pid] = keep
	s.dispose()
	var off := T._at_fire(c, {"run.roast": false})
	var o := T._put(off, raws[0])
	var on := T._at_fire(c, {})
	var o2 := T._put(on, raws[0])
	out.append("| 关烤制 | 预览 %s；生肉能吃 %s（开着 %s） |" % [String(Mod132Roast.look(off, [o.uid])["why"]), str(FoodModule.can_eat(off, o)), str(FoodModule.can_eat(on, o2))])
	off.mod07 = Mod07Config.from({})
	out.append("| 再重开 | 预览 %s |" % (String(Mod132Roast.look(off, [o.uid])["why"]) if String(Mod132Roast.look(off, [o.uid])["why"]) != "" else "可烤"))
	var nf := T._at_fire(c, {"food": false})
	var f := T._put(nf, raws[0])
	var lkf := Mod132Roast.look(nf, [f.uid])
	out.append("| 关进食 | 进食模块 %s；烤 %s |" % ["无" if FoodModule.of(nf) == null else "有", _done(Mod132Roast.roast(nf, lkf["ticket"]))])
	off.dispose()
	on.dispose()
	nf.dispose()
	var text := "\n".join(out) + "\n"
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		var fa := FileAccess.open(args[1], FileAccess.WRITE)
		fa.store_string(text)
		fa.close()
	print(text)
	quit(0)


func _lay(s: RunState) -> Array:
	var out: Array = []
	for it in s.board.items():
		var inst := it as ItemInstance
		out.append([String(inst.def.id), inst.origin.x, inst.origin.y, inst.rotation])
	out.sort()
	return out
