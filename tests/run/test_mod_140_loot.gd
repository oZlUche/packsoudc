extends RefCounted
## MOD-140：待拾取的单拿、全拿、搜索遇敌离屏落地与明确放弃（混放袋与物、满板、地面无位、换同名件、搜索中途战利品、重入与恢复、开关）。

const M := preload("res://tests/run/test_mod_07_run.gd")


static func _run(flags: Dictionary = {}) -> RunState:
	return M._start(TestSupport.load_content("free_mode"), flags)


static func _mk(s: RunState, id: StringName) -> ItemInstance:
	return ItemInstance.create(s.items.get_def(id))


## 一份尸体：一个带东西的药草囊（上面一份口粮）+ 一把短剑 + 一份口粮
static func _corpse(s: RunState) -> Dictionary:
	var box := GridInventory.new(Vector2i(6, 4), 0, true)
	box.loose_cells = true     # 尸体容器：包当背景、空格也能放
	var pouch := _mk(s, &"herb_pouch")
	box.place(pouch, Vector2i(0, 0))
	var inner := _mk(s, &"ration")
	box.place(inner, Vector2i(0, 0))
	var sword := _mk(s, &"shortsword")
	box.try_add(sword, true)
	var r := _mk(s, &"ration")
	box.try_add(r, true)
	s._offer_loot(box)
	return {"pouch": pouch, "inner": inner, "sword": sword, "ration": r}


## 棋盘塞满（一格的杂物）
static func _fill_board(s: RunState) -> void:
	var guard := 0
	var any := true
	while any and guard < 400:
		any = false
		for id in [&"ration", &"herb_pouch", &"shortsword"]:
			guard += 1
			var x := _mk(s, id)
			if s.board.try_add(x, true):
				any = true


static func _open_search(s: RunState) -> void:
	s.events.current_search = SearchSession.new(s.current_node(), s.node_rules.search, s.items, RandomNumberGenerator.new())


static func run_take_one(t: TestCase) -> void:
	t.begin("MOD-140 · 单拿：预览逐件去向，拿一件到地上，最后一件拿完才清空（清空事件一次）")
	var s := _run()
	t.not_null(s, "开局")
	if s == null:
		return
	var got := _corpse(s)
	t.check(s.pending_loot.is_bag_with_contents((got["pouch"] as ItemInstance).uid), "袋与物混放")
	var m := Mod140Run.attach(s)
	var n0 := ItemInstance._next_uid
	var lk := m.look()
	t.eq(ItemInstance._next_uid, n0, "预览不分配 UID")
	t.eq((lk["rows"] as Array).size(), 4, "四件（含袋上那份）")
	t.eq(String(((lk["rows"] as Array)[0] as Dictionary)["source"]), "loot", "来源 = 掉落")
	var sw: ItemInstance = got["sword"]
	var res := m.take("t1", sw.uid, lk["ticket"])
	t.check(bool(res["ok"]), "单拿：%s" % str(res))
	t.check(s.storage.has_item(sw.uid), "短剑在地上")
	t.eq(int(res["cleared"]), 0, "没拿完不清空")
	t.check(bool(m.take("t1", sw.uid, lk["ticket"]).get("replay", false)), "同号回放")
	t.eq(String(m.take("t2", (got["ration"] as ItemInstance).uid, lk["ticket"])["why"]), Mod140Loot.WHY_STALE, "旧凭据 stale")
	for uid in [(got["ration"] as ItemInstance).uid, (got["pouch"] as ItemInstance).uid]:
		var l2 := m.look()
		var r2 := m.take("t-%d" % uid, uid, l2["ticket"])
		t.check(bool(r2["ok"]), "再拿 %d：%s" % [uid, str(r2)])
	t.check(s.pending_loot == null, "拿空了")
	t.check(s.storage.has_item((got["inner"] as ItemInstance).uid), "袋上那份跟着袋到地上")
	t.eq(String(m.look()["why"]), Mod140Loot.WHY_NONE, "没有待拾取")
	s.dispose()


static func run_take_all(t: TestCase) -> void:
	t.begin("MOD-140 · 全拿：先上板、放不下到地上；逐件去向 = 预演；清空一次")
	var s := _run()
	if s == null:
		t.check(false, "开局")
		return
	var got := _corpse(s)
	var m := Mod140Run.attach(s)
	var lk := m.look()
	var plan: Dictionary = (lk["take_all"] as Dictionary)["plan"]
	t.eq(int((lk["take_all"] as Dictionary)["left"]), 0, "全部有去处")
	var res := m.take_all("a1", lk["ticket"])
	t.check(bool(res["ok"]), "全拿：%s" % str(res))
	t.eq(res["moved"], plan, "去向 = 预演")
	t.eq(int(res["cleared"]), 1, "清空一次")
	for k in plan:
		t.check(String(plan[k]) == "board" or String(plan[k]) == "storage", "%s 有去处" % k)
	t.check(s.board.has_item((got["sword"] as ItemInstance).uid) or s.storage.has_item((got["sword"] as ItemInstance).uid), "短剑在")
	s.dispose()


static func run_full(t: TestCase) -> void:
	t.begin("MOD-140 · 满板与地面无位：全拿 / 单拿 / 离屏放不下 = 拒绝，整份保留，不静默丢")
	var s := _run()
	if s == null:
		t.check(false, "开局")
		return
	_fill_board(s)
	var got := _corpse(s)
	var m := Mod140Run.attach(s)
	var lk := m.look()
	t.eq(int((lk["take_all"] as Dictionary)["board"]), 0, "满板：一件也上不了板")
	t.eq(int((lk["take_all"] as Dictionary)["left"]), 0, "地面不限：都到地上")
	s.storage.capacity = s.storage.item_count() + 1
	var lk2 := m.look()
	t.check(int((lk2["take_all"] as Dictionary)["left"]) > 0, "地面只剩一格：全拿有件没去处")
	var n0 := s.pending_loot.item_count()
	var res := m.take_all("f1", lk2["ticket"])
	t.eq(String(res["why"]), Mod140Loot.WHY_NO_ROOM, "全拿拒绝")
	t.eq(s.pending_loot.item_count(), n0, "整份保留")
	t.check(not m.book.has("f1"), "拒绝不记账")
	var sw: ItemInstance = got["sword"]
	t.check(bool(m.take("f2", sw.uid, lk2["ticket"])["ok"]), "单拿一件占掉最后一格")
	var lk3 := m.look()
	var r := got["ration"] as ItemInstance
	var row: Dictionary = {}
	for x in lk3["rows"]:
		if int((x as Dictionary)["uid"]) == r.uid:
			row = x
	t.eq(String(row["take"]), Mod140Loot.WHERE_LEFT, "地面满：单拿预演留下")
	t.eq(String(row.get("why", "")), Mod140Loot.WHY_NO_ROOM, "原因 = 没位")
	t.eq(String(m.take("f3", r.uid, lk3["ticket"])["why"]), Mod140Loot.WHY_NO_ROOM, "单拿拒绝")
	t.check(s.pending_loot.has_item(r.uid), "还在待拾取")
	_open_search(s)
	var lk4 := m.look()
	t.check(int((lk4["drop"] as Dictionary)["left"]) > 0, "离屏落地预演：有件落不下")
	t.eq(String(m.drop("f4", lk4["ticket"])["why"]), Mod140Loot.WHY_NO_ROOM, "离屏拒绝（原规则会丢）")
	t.check(s.pending_loot != null and s.pending_loot.has_item(r.uid), "整份保留待处理")
	s.dispose()


static func run_swap(t: TestCase) -> void:
	t.begin("MOD-140 · 换同名件：预览后待拾取里换成同名另一件 = stale，两边都不丢")
	var s := _run()
	if s == null:
		t.check(false, "开局")
		return
	var got := _corpse(s)
	var m := Mod140Run.attach(s)
	var lk := m.look()
	var r := got["ration"] as ItemInstance
	var at := r.origin
	s.pending_loot.remove(r.uid)
	var r2 := _mk(s, &"ration")
	s.pending_loot.place(r2, at)
	t.eq(String(m.take("w1", r.uid, lk["ticket"])["why"]), Mod140Loot.WHY_STALE, "单拿 stale")
	t.eq(String(m.take_all("w2", lk["ticket"])["why"]), Mod140Loot.WHY_STALE, "全拿 stale")
	t.check(s.pending_loot.has_item(r2.uid), "换上的那件还在")
	var lk2 := m.look()
	t.eq(String(m.take("w3", r.uid, lk2["ticket"])["why"]), Mod140Loot.WHY_NOT_IN_LOOT, "原那件不在待拾取")
	t.check(bool(m.take("w4", r2.uid, lk2["ticket"])["ok"]), "新预览拿换上的那件")
	s.dispose()


static func run_search_drop(t: TestCase) -> void:
	t.begin("MOD-140 · 搜索中途战利品：没拿完就关 = 全落地（包最后），清空一次；没开搜索 = 不落")
	var s := _run()
	if s == null:
		t.check(false, "开局")
		return
	var got := _corpse(s)
	var m := Mod140Run.attach(s)
	var lk := m.look()
	t.eq(String(m.drop("d0", lk["ticket"])["why"]), Mod140Loot.WHY_NO_SEARCH, "没开搜索：不落")
	_open_search(s)
	var lk2 := m.look()
	t.check(bool(lk2["search"]), "搜索开着")
	var res := m.drop("d1", lk2["ticket"])
	t.check(bool(res["ok"]), "离屏落地：%s" % str(res))
	for k in ["pouch", "inner", "sword", "ration"]:
		t.check(s.storage.has_item((got[k] as ItemInstance).uid), "%s 在地上" % k)
	t.eq(int(res["cleared"]), 1, "清空一次")
	t.check(bool(m.drop("d1", lk2["ticket"]).get("replay", false)), "同号回放")
	s.dispose()


static func run_discard(t: TestCase) -> void:
	t.begin("MOD-140 · 明确放弃：回执列出放弃的 UID；重入回放；恢复（读档）后回执还在")
	var s := _run()
	if s == null:
		t.check(false, "开局")
		return
	var got := _corpse(s)
	var m := Mod140Run.attach(s)
	var lk := m.look()
	var res := m.discard("x1", lk["ticket"])
	t.check(bool(res["ok"]), "放弃")
	t.eq((res["discarded"] as Array).size(), 4, "四件 UID 都在回执里")
	t.check((res["discarded"] as Array).has((got["sword"] as ItemInstance).uid), "短剑在放弃单里")
	var m2 := Mod140Run.attach(s, {}, JSON.parse_string(JSON.stringify(m.to_dict())))
	var again := m2.discard("x1", lk["ticket"])
	t.check(bool(again.get("replay", false)), "读档后同号回放")
	t.eq(int((again["discarded"] as Array)[0]), int((res["discarded"] as Array)[0]), "回执 UID 为整数")
	t.eq(String(m2.take("x1", 1, lk["ticket"])["why"]), Mod140Loot.WHY_BAD, "同号换操作 = 坏请求")
	t.check(Mod140Run.attach(s, {}, {"book": [], "order": 2}).book.is_empty(), "坏档不崩")
	s.dispose()


static func run_restore(t: TestCase) -> void:
	t.begin("MOD-140 · 恢复：待拾取随原存档，读回后预览一致、照样能拿")
	var s := _run()
	if s == null:
		t.check(false, "开局")
		return
	_corpse(s)
	var lk := Mod140Loot.look(s)
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var s2 := RunState.from_dict(d, s.chapter, s.items, s.enemies, s.sets)
	t.not_null(s2, "读档")
	if s2 != null:
		var lk2 := Mod140Loot.look(s2)
		t.eq((lk2["rows"] as Array).size(), (lk["rows"] as Array).size(), "待拾取件数一致")
		t.eq((lk2["take_all"] as Dictionary)["left"], (lk["take_all"] as Dictionary)["left"], "全拿预演一致")
		t.check(bool(Mod140Loot.take_all(s2, lk2["ticket"])["ok"]), "读回后全拿")
		s2.dispose()
	s.dispose()


static func run_switches(t: TestCase) -> void:
	t.begin("MOD-140 · 停自动全拿仍能单拿；停事件赠礼不误停普通掉落；非布尔只停这一项")
	var s := _run()
	if s == null:
		t.check(false, "开局")
		return
	var got := _corpse(s)
	var m := Mod140Run.attach(s, {"loot.take_all": false})
	var lk := m.look()
	t.eq(String(m.take_all("o1", lk["ticket"])["why"]), Mod140Loot.WHY_OFF, "全拿关")
	t.check(bool(m.take("o2", (got["sword"] as ItemInstance).uid, lk["ticket"])["ok"]), "单拿照常")
	var g := Mod140Run.attach(s, {"loot.gift": false})
	t.check(not Mod140Loot.gift_ok(g.cfg), "赠礼关")
	var lk2 := g.look()
	t.check(bool(g.take_all("o3", lk2["ticket"])["ok"]), "普通掉落全拿照常")
	var bad := Mod140Config.from({"loot.take_all": "yes"})
	t.check(not bad.on(Mod140Keys.TAKE_ALL) and bad.reason(Mod140Keys.TAKE_ALL) == "invalid", "非布尔 = invalid，停这项")
	t.check(bad.on(Mod140Keys.GIFT), "另一项照开")
	s.dispose()
