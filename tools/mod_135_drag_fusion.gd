## MOD-135：拖拽合成悬停预览与放手确认对照（真实 free_mode 开局 + 真背包；原入口 = CraftingModule.fuse）。
##
##     godot --headless --path . --script res://tools/mod_135_drag_fusion.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_135_fusion.gd")


func _land(d: Dictionary) -> String:
	if d.is_empty():
		return "放不下"
	if String(d["where"]) == "storage":
		return "地上第 %d 位" % int(d["index"])
	return "棋盘 %s 朝向 %d（%s）" % [str(d["at"]), int(d["rot"]), String(d.get("how", ""))]


func _state(s: RunState) -> Array:
	var out: Array = []
	for it in s.board.items():
		var inst := it as ItemInstance
		out.append(["b", String(inst.def.id), inst.origin.x, inst.origin.y, inst.rotation])
	for it in s.storage.items():
		out.append(["g", String((it as ItemInstance).def.id), s.storage.index_of((it as ItemInstance).uid)])
	out.sort()
	return out


func _init() -> void:
	var out: Array[String] = ["# MOD-135 拖拽合成悬停预览与放手确认（free_mode + war_pack；本层预览 → 确认 vs 原入口直接合）", "", "## 调用点", ""]
	for k in Mod135Run.HOST_POINTS:
		out.append("- %s：%s" % [k, Mod135Run.HOST_POINTS[k]])
	out.append_array(["", "## 预览、确认与原入口", "", "| 来源（手上 → 被压） | 成品 | 预计落点（UID 计数前后） | 确认回执 | 原入口合后状态一致 |", "|---|---|---|---|---|"])
	for cs in [["盘 → 盘", "board", "board", &"knife", &"knife"], ["地 → 盘", "storage", "board", &"knife", &"whetstone"],
			["盘 → 地", "board", "storage", &"knife", &"whetstone"], ["地 → 地", "storage", "storage", &"knife", &"whetstone"]]:
		var a := T._bagged()
		var b := T._bagged()
		var ia := T._ground(a, cs[3]) if cs[1] == "storage" else T._board(a, cs[3])
		var ja := T._ground(a, cs[4]) if cs[2] == "storage" else T._board(a, cs[4])
		var ib := T._ground(b, cs[3]) if cs[1] == "storage" else T._board(b, cs[3])
		var jb := T._ground(b, cs[4]) if cs[2] == "storage" else T._board(b, cs[4])
		var n0 := ItemInstance._next_uid
		var lk := Mod135Fusion.look(a, ia.uid, ja.uid)
		var n1 := ItemInstance._next_uid
		var res := Mod135Fusion.drop(a, lk["ticket"])
		CraftingModule.of(b).fuse(ib.uid, jb.uid)
		out.append("| %s | %s | %s（%d → %d） | %s | %s |" % [cs[0], String(lk.get("output", "")), _land(lk.get("land", {})), n0, n1,
			"合了（事件 %d 次）" % int(res["events"]) if bool(res["ok"]) else String(res["why"]), "是" if _state(a) == _state(b) else "否"])
		a.dispose()
		b.dispose()
	out.append_array(["", "## 其余情形", "", "| 情形 | 结果 |", "|---|---|"])
	var s := T._bagged()
	var k1 := T._board(s, &"knife")
	var k2 := T._board(s, &"knife")
	var w := T._board(s, &"whetstone")
	var m := Mod135Run.attach(s)
	var sl := m.look(k1.uid, k1.uid)
	out.append("| 自己压自己 | %s，放手 = %s |" % [String(sl["why"]), String(sl["move"])])
	var p1 := m.look(k1.uid, k2.uid)
	var p2 := m.look(k1.uid, w.uid)
	m.drop("u1", p1["ticket"])
	var r2 := m.drop("u2", p2["ticket"])
	out.append("| 同一把刀同时预览两处，先合一处 | 另一处 %s、放手 = %s；磨刀石 %s |" % [String(r2["why"]), String(r2["move"]), "还在" if s.board.has_item(w.uid) else "没了"])
	var k3 := T._board(s, &"knife")
	var k4 := T._board(s, &"knife")
	var lk3 := m.look(k3.uid, k4.uid)
	var at := k4.origin
	var rot := k4.rotation
	s.board.remove(k4.uid)
	var k5 := ItemInstance.create(s.items.get_def(&"knife"))
	s.board.place(k5, at, rot)
	out.append("| 拖动中被压那件换成同名另一件 | %s；两件 %s |" % [String(m.drop("w", lk3["ticket"])["why"]), "都在" if s.board.has_item(k3.uid) and s.board.has_item(k5.uid) else "少了"])
	var s2 := T._bagged()
	var q1 := T._board(s2, &"knife")
	var q2 := T._board(s2, &"knife")
	var m2 := Mod135Run.attach(s2)
	var lk4 := m2.look(q1.uid, q2.uid)
	var f1 := m2.drop("r", lk4["ticket"])
	var f2 := m2.drop("r", lk4["ticket"])
	s2.dispose()
	out.append("| 同号放手两次 | 第一次 %s，第二次 %s |" % ["合了" if bool(f1["ok"]) else String(f1["why"]), "回放" if bool(f2.get("replay", false)) else "又合"])
	s.dispose()
	var off := T._switched({"crafting": false})
	var o1 := T._board(off, &"knife")
	var o2 := T._board(off, &"knife")
	var ol := Mod135Fusion.look(off, o1.uid, o2.uid)
	off.board.remove(o1.uid)
	out.append("| 开局关合成 | 预览 %s，放手 = %s；普通移动 %s |" % [String(ol["why"]), String(ol["move"]), "照常" if off.board.try_add(o1, true) else "失败"])
	off.dispose()
	var text := "\n".join(out) + "\n"
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		var fa := FileAccess.open(args[1], FileAccess.WRITE)
		fa.store_string(text)
		fa.close()
	print(text)
	quit(0)
