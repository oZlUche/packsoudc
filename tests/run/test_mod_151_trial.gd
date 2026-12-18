extends RefCounted
## MOD-151：背包试摆到真实摆放的一次确认（背包与地面互换、同名换件、包内多件、锁定物、撤销、商店打开、演示布局、途中关项、读档后旧请求、连续确认）。


static func _run() -> RunState:
	var c := TestSupport.load_content("free_mode")
	for seed_ in range(5, 65):
		var s := RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets, [&"bag_leather"] as Array[StringName], {},
			[] as Array[StringName], null, [], null, {}, &"", {RunState.SWITCH_INPUT: {}})
		if s != null:
			s.pick_spawn(s.map.entry_ids[0])
			return s
	return null


static func _put(s: RunState, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(s.items.get_def(id))
	return inst if s.board.try_add(inst, true) else null


static func _real(s: RunState) -> String:
	return JSON.stringify([s.board.to_dict(), s.storage.to_dict()])


## 草稿里另一个放得下的空位（同朝向，不挤别人）
static func _spot(m: Mod151Trial, inst: ItemInstance, avoid: Array = []) -> Vector2i:
	var b: GridInventory = m.trial.board
	for y in b.size.y:
		for x in b.size.x:
			var at := Vector2i(x, y)
			if at == inst.origin or avoid.has(at):
				continue
			if b.can_place_def(inst.def, at, inst.rotation, inst.uid) and bool(m.preview(inst.uid, at, inst.rotation)["ok"]):
				return at
	return Vector2i(-1, -1)


static func _row(lk: Dictionary, uid: int) -> Array:
	for r in lk["rows"]:
		if int(r[0]) == uid:
			return r
	return []


static func run_swap_twins(t: TestCase) -> void:
	t.begin("MOD-151 · 背包与地面互换 + 同名换件：草稿里地上那件口粮顶掉包里同名那件，确认一次交回；UID 集合不变、格位朝向 = 草稿、重编译 = 最后试算")
	var s := _run()
	t.not_null(s, "开局")
	if s == null:
		return
	var a := _put(s, &"ration")
	var b := ItemInstance.create(s.items.get_def(&"ration"))
	t.check(a != null and s.storage.admit(b), "包里一件、地上一件同名口粮")
	var r := Mod151Run.attach(s)
	t.check(bool(r.open()["ok"]), "开台")
	var m := r.session
	var real0 := _real(s)
	var mv := m.move(b.uid, a.origin, a.rotation)
	t.check(bool(mv["ok"]), "地上那件放到包里那件的格上：%s" % str(mv))
	t.eq(_real(s), real0, "试摆不写实物")
	var lk := m.look()
	t.eq(lk["leaving"], [a.uid], "同名旧件将离开（按 UID）")
	t.eq(_row(lk, b.uid).slice(2, 5), [a.origin.x, a.origin.y, a.rotation], "新件格位朝向")
	var res := r.confirm("c1", lk["ticket"])
	t.check(bool(res["ok"]), "确认：%s" % str(res))
	t.check(s.board.get_item(b.uid) == b, "原实例进包")
	t.check(s.storage.get_item(a.uid) == a, "原实例到地上")
	t.eq(Mod151Trial.uids_of(s), m.uids0, "UID 集合不变")
	t.eq(JSON.stringify(preload("res://core/run/layout_trial.gd").new(s).measure()), JSON.stringify(m.last), "重编译 = 最后一次试算")
	t.check(bool(r.confirm("c1", lk["ticket"]).get("replay", false)), "同号回放")
	var again := r.confirm("c2", lk["ticket"])
	t.eq(String(again["why"]), Mod151Trial.WHY_STALE, "连续确认：同一台子只成一次")
	t.eq(Mod151Trial.uids_of(s), m.uids0, "没再动")
	s.dispose()


static func run_bag_many(t: TestCase) -> void:
	t.begin("MOD-151 · 包内多件：挪两件后确认，逐件格位朝向 = 草稿；撤销一步后试算跟着回")
	var s := _run()
	if s == null:
		t.check(false, "开局")
		return
	var items: Array = []
	for i in 3:
		var it := _put(s, &"ration")
		if it != null:
			items.append(it)
	t.eq(items.size(), 3, "包里三件")
	var r := Mod151Run.attach(s)
	r.open()
	var m := r.session
	var used: Array = []
	for it in items.slice(0, 2):
		var at := _spot(m, it, used)
		t.check(at.x >= 0, "找到空位")
		used.append(at)
		t.check(bool(m.move((it as ItemInstance).uid, at, 0)["ok"]), "挪 %d" % (it as ItemInstance).uid)
	var mid: Dictionary = m.last
	var at3 := _spot(m, items[2], used)
	if at3.x >= 0:
		m.move((items[2] as ItemInstance).uid, at3, 0)
		t.check(m.undo(), "撤销第三件")
		t.eq(JSON.stringify(m.last), JSON.stringify(mid), "撤销后试算回到上一步")
	var lk := m.look()
	var res := r.confirm("m1", lk["ticket"])
	t.check(bool(res["ok"]), "确认：%s" % str(res))
	for i in 2:
		var it := items[i] as ItemInstance
		t.eq([it.origin, it.rotation], [used[i], 0], "第 %d 件格位朝向" % (i + 1))
	t.check(s.board.has_item((items[2] as ItemInstance).uid), "第三件留在原地")
	s.dispose()


static func run_undo_all(t: TestCase) -> void:
	t.begin("MOD-151 · 全部撤销后确认：布局没变，原 confirm 照样成功、不动实物")
	var s := _run()
	if s == null:
		t.check(false, "开局")
		return
	var a := _put(s, &"ration")
	var r := Mod151Run.attach(s)
	r.open()
	var m := r.session
	var at := _spot(m, a)
	m.move(a.uid, at, 0)
	t.check(m.undo(), "撤销")
	var real0 := _real(s)
	var res := r.confirm("u1", m.look()["ticket"])
	t.check(bool(res["ok"]), "确认")
	t.eq(_real(s), real0, "实物逐字没动")
	s.dispose()


static func run_locked(t: TestCase) -> void:
	t.begin("MOD-151 · 锁定物：草稿里挪不动（trial.locked），实物不动")
	var s := _run()
	if s == null:
		t.check(false, "开局")
		return
	var a := _put(s, &"ration")
	s.board.lock_all = true
	var r := Mod151Run.attach(s)
	r.open()
	var m := r.session
	var real0 := _real(s)
	var mv := m.move(a.uid, Vector2i(0, 0) if a.origin != Vector2i(0, 0) else Vector2i(1, 0), 0)
	t.eq([mv["ok"], mv["why"]], [false, "trial.locked"], "拒绝有原因")
	t.eq(_real(s), real0, "实物不动")
	s.board.lock_all = false
	s.dispose()


static func run_shop_demo_off(t: TestCase) -> void:
	t.begin("MOD-151 · 商店打开 / 演示布局 / 途中关项：都拒绝旧提交、一件不交；关了实物照常能动")
	var s := _run()
	if s == null:
		t.check(false, "开局")
		return
	var a := _put(s, &"ration")
	var r := Mod151Run.attach(s)
	# 商店打开
	r.open()
	var at := _spot(r.session, a)
	r.session.move(a.uid, at, 0)
	var tk: Dictionary = r.session.look()["ticket"]
	s.events._open_shop(s.current_node())
	var real0 := _real(s)
	t.not_null(s.events.current_shop, "开了店")
	t.eq(String(r.confirm("s1", tk)["why"]), Mod151Trial.WHY_SHOP, "商店开着 = 拒绝")
	t.eq(_real(s), real0, "一件不交")
	t.check(not r.book.has("s1"), "拒绝不记账")
	if s.events.current_shop != null:
		s.events.current_shop.leave()
	# 演示布局
	var demo := r.open(true)
	t.check(bool(demo["ok"]), "演示台")
	r.session.move(a.uid, _spot(r.session, a), 0)
	var real1 := _real(s)
	var dres := r.confirm("d1", r.session.look()["ticket"])
	t.eq([dres["why"], dres["reason"]], [Mod151Trial.WHY_DEMO, "trial.demo_refuse"], "演示布局一律拒绝")
	t.eq(_real(s), real1, "演示不交")
	# 途中关项
	r.open()
	r.session.move(a.uid, _spot(r.session, a), 0)
	var tk2: Dictionary = r.session.look()["ticket"]
	r.set_config({"assist.trial": false})
	var off := r.confirm("o1", tk2)
	t.eq([off["why"], off["reason"]], [Mod151Trial.WHY_DISABLED, "disabled"], "途中关项：旧提交拒绝")
	t.eq(_real(s), real1, "一件不交")
	var to := Vector2i(-1, -1)
	for y in s.board.size.y:
		for x in s.board.size.x:
			if to.x < 0 and Vector2i(x, y) != a.origin and s.board.can_place_def(a.def, Vector2i(x, y), 0, a.uid):
				to = Vector2i(x, y)
	s.board.remove(a.uid)
	t.check(s.board.place(a, to, 0), "关了照常直接摆真背包")
	t.eq(String(r.open()["why"]), Mod151Trial.WHY_DISABLED, "关着不给试算台")
	var inv := Mod09Config.from({"assist.trial": "x"})
	t.eq(String(inv.reasons[Mod09Keys.TRIAL]), "invalid", "非布尔记 invalid")
	t.check(Mod151Trial.open(s, inv) is Mod151Trial, "照 MOD-09 原规则沿用基线（开），本层不另改")
	s.dispose()


static func run_stale_and_reload(t: TestCase) -> void:
	t.begin("MOD-151 · 开台后原局变了 = stale 一件不交；读档后旧台作废：旧请求号回放、新号旧凭据 stale")
	var s := _run()
	if s == null:
		t.check(false, "开局")
		return
	var a := _put(s, &"ration")
	var r := Mod151Run.attach(s)
	r.open()
	r.session.move(a.uid, _spot(r.session, a), 0)
	var tk: Dictionary = r.session.look()["ticket"]
	s.wallet.earn(1, &"test")
	var real0 := _real(s)
	var st := r.confirm("x1", tk)
	t.eq([st["why"], st.get("reason", "")], [Mod151Trial.WHY_STALE, "archive"], "档案变了 = stale")
	t.eq(_real(s), real0, "一件不交")
	r.open()
	r.session.move(a.uid, _spot(r.session, a), 0)
	var tk2: Dictionary = r.session.look()["ticket"]
	t.eq(String(r.confirm("x2", {"stamp": "nope"})["why"]), Mod151Trial.WHY_STALE, "草稿对不上 = stale")
	var ok := r.confirm("x3", tk2)
	t.check(bool(ok["ok"]), "确认：%s" % str(ok))
	var c := TestSupport.load_content("free_mode")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(r.to_dict()))
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), c.chapter, c.items, c.enemies, c.sets)
	t.not_null(back, "读回")
	if back == null:
		return
	var r2 := Mod151Run.attach(back, saved.get("cfg", {}), saved)
	t.check(bool(r2.confirm("x3", {}).get("replay", false)), "读档后旧请求号回放")
	t.eq(String(r2.confirm("x4", tk2)["why"]), Mod151Trial.WHY_STALE, "读档后新号旧凭据 = stale（台子没存）")
	r2.session = r.session     # 宿主误把旧台接到新局
	t.eq(String(r2.confirm("x5", tk2)["why"]), Mod151Trial.WHY_STALE, "旧台对新局 = stale")
	t.eq(back.board.get_item(a.uid).origin, a.origin, "读回的格位 = 确认后")
	s.dispose()
	back.dispose()
