extends RefCounted
## MOD-133：背包口粮的资格预览、一次食用与已生效条目（口粮、水果、包倍率、移包、同名换件、到期、读档、同号重放、开关）。

const M := preload("res://tests/run/test_mod_07_run.gd")


static func _run(flags: Dictionary = {}) -> RunState:
	var c := TestSupport.load_content("free_mode")
	return M._start(c, flags)


static func _put(s: RunState, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(s.items.get_def(id))
	return inst if s.board.try_add(inst, true) else null


## 在药草囊里放一件 [param id]
static func _in_pouch(s: RunState, pouch: ItemInstance, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(s.items.get_def(id))
	for cell in pouch.def.cells_rotated(pouch.rotation):
		if s.board.place(inst, pouch.origin + cell) and s.board.bag_of(inst.uid) == pouch.uid:
			return inst
		s.board.remove(inst.uid)
	return null


static func run_ration(t: TestCase) -> void:
	t.begin("MOD-133 · 口粮：预览不推进序号，吃一次核消耗、步数、负重；同号回放不再吃")
	var s := _run()
	t.not_null(s, "开局")
	if s == null:
		return
	var fm := FoodModule.of(s)
	var r := _put(s, &"ration")
	t.not_null(r, "口粮上棋盘")
	var m := Mod133Run.attach(s)
	var n0 := fm.eaten_total
	var lk := m.look(r.uid)
	var lk2 := m.look(r.uid)
	t.eq(fm.eaten_total, n0, "预览不推进食用序号")
	t.eq(String(lk["why"]), "", "能吃")
	t.eq(int(lk["seq"]), n0 + 1, "预计第几次")
	t.eq(int(lk["steps"]), int(lk2["steps"]), "两次预览步数一样")
	t.eq(int(lk["steps"]), FoodModule.roll_steps(r.def, hash("%d:food:%d" % [s.run_seed, n0 + 1])), "步数照原种子")
	t.check(not (lk["stats"] as Dictionary).is_empty(), "预计属性")
	t.eq(float(lk["mult"]), 1.0, "不在对口包里 = 1")
	var res := m.eat("e1", lk["ticket"])
	t.check(bool(res["ok"]), "吃了：%s" % str(res))
	t.check(not s.board.has_item(r.uid), "这件离开棋盘")
	t.eq(fm.eaten_total, n0 + 1, "序号 +1")
	t.eq(int(fm.entries[fm.entries.size() - 1]["steps"]), int(lk["steps"]), "步数 = 预览")
	t.eq(s.carry_weight(), int(lk["weight_after"]), "负重 = 预览")
	var again := m.eat("e1", lk["ticket"])
	t.check(bool(again.get("replay", false)), "同号回放")
	t.eq(fm.eaten_total, n0 + 1, "回放不再吃")
	t.eq(fm.entries.size(), 1, "仍是一份")
	t.eq(String(m.eat("e2", lk["ticket"])["why"]), Mod133Ration.WHY_STALE, "新号拿旧凭据 = stale")
	var act := m.active()
	t.eq((act["entries"] as Array).size(), 1, "生效一份")
	var e0: Dictionary = (act["entries"] as Array)[0]
	t.eq(int(e0["left"]), int(lk["steps"]), "剩余步数")
	t.eq(e0["stats"], lk["stats"], "生效属性 = 预计")
	for k in e0["stats"]:
		t.check(is_equal_approx(float((act["compiled"]["mods"] as Dictionary).get(k, 0.0)), float(e0["stats"][k])), "编译效果 %s" % k)
	s.dispose()


static func run_fruit(t: TestCase) -> void:
	t.begin("MOD-133 · 水果：生吃给回血、不给属性，计时同样")
	var s := _run()
	if s == null:
		t.check(false, "开局")
		return
	var b := _put(s, &"wild_berry")
	var m := Mod133Run.attach(s)
	var lk := m.look(b.uid)
	t.check(bool(lk["fruit"]), "是水果")
	t.check((lk["stats"] as Dictionary).is_empty(), "不给属性")
	t.check(float(lk["regen"][0]) > 0.0 or float(lk["regen"][1]) > 0.0, "给回血")
	t.eq(int(lk["steps"]), FoodModule.roll_steps(b.def, hash("%d:food:%d" % [s.run_seed, int(lk["seq"])])), "步数基数 = 水果")
	t.check(bool(m.eat("f1", lk["ticket"])["ok"]), "吃了")
	var e0: Dictionary = (m.active()["entries"] as Array)[0]
	t.check(bool(e0["fruit"]) and e0["regen"] == lk["regen"], "生效回血 = 预计")
	s.dispose()


static func run_bag(t: TestCase) -> void:
	t.begin("MOD-133 · 包倍率与移包：预览后挪进药草囊 = stale，新预览按 1.25 吃")
	var s := _run()
	if s == null:
		t.check(false, "开局")
		return
	var pouch := _put(s, &"herb_pouch")
	t.not_null(pouch, "药草囊上棋盘")
	var r := _put(s, &"ration")
	var m := Mod133Run.attach(s)
	var lk := m.look(r.uid)
	var loose: Dictionary = lk["stats"]
	s.board.remove(r.uid)
	var moved := false
	if pouch != null:
		for cell in pouch.def.cells_rotated(pouch.rotation):
			if s.board.place(r, pouch.origin + cell) and s.board.bag_of(r.uid) == pouch.uid:
				moved = true
				break
			s.board.remove(r.uid)
	t.check(moved, "口粮挪进药草囊")
	if not moved:
		s.dispose()
		return
	t.eq(String(m.eat("b1", lk["ticket"])["why"]), Mod133Ration.WHY_STALE, "移包后旧凭据 stale")
	t.check(s.board.has_item(r.uid), "没吃")
	var lk2 := m.look(r.uid)
	t.eq(String(lk2["bag_def"]), "herb_pouch", "所在包")
	t.check(is_equal_approx(float(lk2["mult"]), 1.25), "倍率 1.25")
	for k in loose:
		t.check(is_equal_approx(float(lk2["stats"][k]), float(loose[k]) * 1.25), "%s ×1.25" % k)
	var res := m.eat("b2", lk2["ticket"])
	t.check(bool(res["ok"]) and is_equal_approx(float(res["mult"]), 1.25), "按包倍率吃：%s" % str(res))
	s.dispose()


static func run_swap(t: TestCase) -> void:
	t.begin("MOD-133 · 同名换件 / 别处先吃：凭据 stale，一件不吃")
	var s := _run()
	if s == null:
		t.check(false, "开局")
		return
	var fm := FoodModule.of(s)
	var a := _put(s, &"ration")
	var m := Mod133Run.attach(s)
	var lk := m.look(a.uid)
	var at := a.origin
	s.board.remove(a.uid)
	var b := ItemInstance.create(s.items.get_def(&"ration"))
	t.check(s.board.place(b, at), "同名另一件放回原位")
	var res := m.eat("w1", lk["ticket"])
	t.eq(String(res["why"]), Mod133Ration.WHY_STALE, "换件 = stale（原 UID 不在了）")
	t.eq(fm.eaten_total, 0, "没吃")
	var lk2 := m.look(b.uid)
	var other := _put(s, &"ration")
	fm.eat(other)
	t.eq(String(m.eat("w2", lk2["ticket"])["why"]), Mod133Ration.WHY_STALE, "别处先吃了一件（序号变了）= stale")
	t.check(s.board.has_item(b.uid), "这件还在")
	var lk3 := m.look(b.uid)
	t.eq(int(lk3["seq"]), 2, "新预览接着数")
	t.check(bool(m.eat("w3", lk3["ticket"])["ok"]), "新预览可吃")
	var lk4 := m.look(999999)
	t.eq(String(lk4["why"]), Mod133Ration.WHY_NOT_ON_BOARD, "不在棋盘")
	var junk := _put(s, &"herb_pouch")
	if junk != null:
		t.eq(String(m.look(junk.uid)["why"]), Mod133Ration.WHY_NOT_EDIBLE, "不能吃")
	s.dispose()


static func run_expire(t: TestCase) -> void:
	t.begin("MOD-133 · 到期：每步少一步，到 0 没了，编译效果跟着清空；读取不走时")
	var s := _run()
	if s == null:
		t.check(false, "开局")
		return
	var fm := FoodModule.of(s)
	var r := _put(s, &"ration")
	var m := Mod133Run.attach(s)
	var lk := m.look(r.uid)
	m.eat("x1", lk["ticket"])
	var steps := int(lk["steps"])
	m.active()
	m.active()
	t.eq(int((m.active()["entries"] as Array)[0]["left"]), steps, "读取不走时")
	fm.tick()
	t.eq(int((m.active()["entries"] as Array)[0]["left"]), steps - 1, "走一步少一步")
	for i in steps - 1:
		fm.tick()
	var act := m.active()
	t.eq((act["entries"] as Array).size(), 0, "到期没了")
	t.check((act["compiled"]["mods"] as Dictionary).is_empty(), "编译效果清空")
	s.dispose()


static func run_load(t: TestCase) -> void:
	t.begin("MOD-133 · 读档：饱食与序号随原存档，回执随本层；读回后同号回放、下一次接着数")
	var s := _run()
	if s == null:
		t.check(false, "开局")
		return
	var fm := FoodModule.of(s)
	var r := _put(s, &"ration")
	var m := Mod133Run.attach(s)
	var lk := m.look(r.uid)
	var res := m.eat("l1", lk["ticket"])
	var before: Dictionary = m.active()
	fm.restore(JSON.parse_string(JSON.stringify(fm.to_dict())))
	var m2 := Mod133Run.attach(s, JSON.parse_string(JSON.stringify(m.to_dict())))
	t.eq(m2.active()["entries"], before["entries"], "生效条目一致")
	var again := m2.eat("l1", lk["ticket"])
	t.check(bool(again.get("replay", false)), "读档后同号回放")
	t.eq(int(again["steps"]), int(res["steps"]), "回执步数为整数且一致")
	t.eq(fm.eaten_total, 1, "不再吃")
	var r2 := _put(s, &"ration")
	t.eq(int(m2.look(r2.uid)["seq"]), 2, "下一次接着数")
	var bad := Mod133Run.attach(s, {"book": 1, "order": {}})
	t.check(bad.book.is_empty() and bad.order.is_empty(), "坏档不崩")
	t.check(Mod133Run.attach(s, {}).book.is_empty(), "旧档 = 空账")
	s.dispose()


static func run_switches(t: TestCase) -> void:
	t.begin("MOD-133 · 单停营地餐食口粮可吃；关进食不消物；中途停进食只读")
	var s := _run({"meal": false})
	if s == null:
		t.check(false, "开局")
		return
	t.check(MealModule.of(s) == null, "营地餐食关")
	var r := _put(s, &"ration")
	var m := Mod133Run.attach(s)
	var lk := m.look(r.uid)
	t.eq(String(lk["why"]), "", "口粮可吃")
	t.check(bool(m.eat("s1", lk["ticket"])["ok"]), "吃了")
	s.dispose()
	var off := _run({"food": false})
	if off != null:
		var r2 := _put(off, &"ration")
		var m2 := Mod133Run.attach(off)
		var lk2 := m2.look(r2.uid)
		t.eq(String(lk2["why"]), Mod133Ration.WHY_NO_FOOD, "关进食：预览说明")
		t.eq(String(m2.eat("o1", lk2["ticket"])["why"]), Mod133Ration.WHY_NO_FOOD, "关进食：拒绝")
		t.check(off.board.has_item(r2.uid), "不消物")
		t.eq((m2.active()["entries"] as Array).size(), 0, "无生效")
		off.dispose()
	var mid := _run()
	if mid != null:
		var r3 := _put(mid, &"ration")
		var m3 := Mod133Run.attach(mid)
		var lk3 := m3.look(r3.uid)
		m3.eat("p0", lk3["ticket"])
		var r4 := _put(mid, &"ration")
		var lk4 := m3.look(r4.uid)
		mid.set_module_enabled(FoodModule.ID, false)
		var lk5 := m3.look(r4.uid)
		t.eq(String(lk5["why"]), Mod133Ration.WHY_PAUSED, "中途停：预览说明")
		t.eq(String(m3.eat("p1", lk4["ticket"])["why"]), Mod133Ration.WHY_STALE, "停前的凭据 stale")
		t.eq(String(m3.eat("p2", lk5["ticket"])["why"]), Mod133Ration.WHY_PAUSED, "停着拒绝")
		t.check(mid.board.has_item(r4.uid), "不消物")
		t.eq(String(m3.active()["why"]), Mod133Ration.WHY_PAUSED, "生效条目照读、标明停着")
		t.eq((m3.active()["entries"] as Array).size(), 1, "已生效的那份还在")
		mid.set_module_enabled(FoodModule.ID, true)
		t.check(bool(m3.eat("p3", m3.look(r4.uid)["ticket"])["ok"]), "恢复后可吃")
		mid.dispose()
