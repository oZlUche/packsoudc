extends RefCounted
## MOD-135：拖拽合成悬停预览与放手确认（真背包、地面混合来源、同件两用、拖动中换件、产物放不回、关闭后普通移动、重入、读档）。

const M := preload("res://tests/run/test_mod_07_run.gd")


## 开局自带的真背包（war_pack）+ 配方
static func _bagged() -> RunState:
	var c := TestSupport.load_content("free_mode", ["buffs"])
	var s := RunState.start(c.chapter, 7, c.items, c.enemies, c.sets, [] as Array[StringName], c.buffs, [] as Array[StringName], null,
		[{"id": "war_pack", "origin": [0, 0], "rot": 0}])
	s.meta = MetaState.new()
	CraftingModule.of(s).recipes = RecipeDef.load_all()
	return s


## 开关开局（MOD-07 的开局）+ 配方
static func _switched(flags: Dictionary) -> RunState:
	var s := M._start(TestSupport.load_content("free_mode"), flags)
	if s != null and s.modules.get(CraftingModule.ID) is CraftingModule:
		(s.modules.get(CraftingModule.ID) as CraftingModule).recipes = RecipeDef.load_all()
	return s


static func _board(s: RunState, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(s.items.get_def(id))
	return inst if s.board.try_add(inst, true) else null


static func _ground(s: RunState, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(s.items.get_def(id))
	return inst if s.storage.admit(inst) else null


static func _fuse_case(t: TestCase, s: RunState, a: ItemInstance, b: ItemInstance, tag: String) -> Dictionary:
	var m := Mod135Run.attach(s)
	var n0 := ItemInstance._next_uid
	var lk := m.look(a.uid, b.uid)
	t.eq(ItemInstance._next_uid, n0, "%s：预览不分配真实 UID" % tag)
	t.eq(String(lk["why"]), "", "%s：能合" % tag)
	t.eq(String(lk["move"]), Mod135Fusion.MOVE_FUSE, "%s：放手 = 合成" % tag)
	var res := m.drop(tag, lk["ticket"])
	t.check(bool(res["ok"]), "%s：合了 %s" % [tag, str(res)])
	t.eq(int(res.get("events", 0)), 1, "%s：合成事件一次" % tag)
	t.check(not s.board.has_item(a.uid) and not s.storage.has_item(a.uid), "%s：手上那件没了" % tag)
	t.check(not s.board.has_item(b.uid) and not s.storage.has_item(b.uid), "%s：被压那件没了" % tag)
	return {"look": lk, "res": res, "run": m}


static func run_real_bag(t: TestCase) -> void:
	t.begin("MOD-135 · 真背包：预览落点 = 实际，合成事件一次、计数 +1；同号回放不再合")
	var s := _bagged()
	var k1 := _board(s, &"knife")
	var k2 := _board(s, &"knife")
	t.check(k1 != null and k2 != null, "两把刀进背包")
	var c0 := int(s.tally.get("crafts", 0))
	var got := _fuse_case(t, s, k1, k2, "bag")
	var lk: Dictionary = got["look"]
	var res: Dictionary = got["res"]
	t.eq(String((lk["a"] as Dictionary)["where"]), "board", "来源：棋盘")
	t.eq(String((lk["land"] as Dictionary)["where"]), "board", "落在棋盘")
	var p: Dictionary = res["product"]
	t.eq(p["at"], (lk["land"] as Dictionary)["at"], "落点 = 预览")
	t.eq(int(s.tally.get("crafts", 0)), c0 + 1, "合成计数 +1")
	t.check(s.knows_recipe(StringName(String(lk["recipe"]))), "学到配方")
	var m: Mod135Run = got["run"]
	var n0 := ItemInstance._next_uid
	var again := m.drop("bag", lk["ticket"])
	t.check(bool(again.get("replay", false)), "同号回放")
	t.eq(ItemInstance._next_uid, n0, "不再合")
	t.eq(int(s.tally.get("crafts", 0)), c0 + 1, "计数不变")
	t.eq(String(m.drop("bag2", lk["ticket"])["why"]), Mod135Fusion.WHY_STALE, "新号拿旧凭据 = stale")
	s.dispose()


static func run_mixed(t: TestCase) -> void:
	t.begin("MOD-135 · 地面与背包混合来源：地→盘、盘→地、地→地")
	for cs in [["ground_to_board", "storage", "board"], ["board_to_ground", "board", "storage"], ["ground_to_ground", "storage", "storage"]]:
		var s := _bagged()
		var a := _ground(s, &"knife") if cs[1] == "storage" else _board(s, &"knife")
		var b := _ground(s, &"whetstone") if cs[2] == "storage" else _board(s, &"whetstone")
		t.check(a != null and b != null, "%s：两件就位" % cs[0])
		var got := _fuse_case(t, s, a, b, cs[0])
		var lk: Dictionary = got["look"]
		t.eq(String((lk["a"] as Dictionary)["where"]), cs[1], "%s：手上那件来源" % cs[0])
		t.eq(String((lk["b"] as Dictionary)["where"]), cs[2], "%s：被压那件来源" % cs[0])
		t.eq(String(((got["res"] as Dictionary)["product"] as Dictionary)["where"]), cs[2], "%s：成品落在被压那件那边" % cs[0])
		s.dispose()


static func run_same_item(t: TestCase) -> void:
	t.begin("MOD-135 · 同件两用：自己压自己拒绝；一件同时给两处预览，先合的那处用掉后另一处 stale")
	var s := _bagged()
	var k1 := _board(s, &"knife")
	var k2 := _board(s, &"knife")
	var w := _board(s, &"whetstone")
	var m := Mod135Run.attach(s)
	var self_lk := m.look(k1.uid, k1.uid)
	t.eq(String(self_lk["why"]), Mod135Fusion.WHY_SAME, "自己压自己")
	t.eq(String(self_lk["move"]), Mod135Fusion.MOVE_NORMAL, "按普通摆放")
	var p1 := m.look(k1.uid, k2.uid)
	var p2 := m.look(k1.uid, w.uid)
	t.check(bool(m.drop("u1", p1["ticket"])["ok"]), "第一处合了")
	var r2 := m.drop("u2", p2["ticket"])
	t.eq(String(r2["why"]), Mod135Fusion.WHY_STALE, "第二处 stale")
	t.eq(String(r2["move"]), Mod135Fusion.MOVE_NORMAL, "交回普通摆放")
	t.check(s.board.has_item(w.uid), "磨刀石没被吞")
	s.dispose()


static func run_swap(t: TestCase) -> void:
	t.begin("MOD-135 · 拖动中换件：被压那件换成同名另一件 = stale，两件都在")
	var s := _bagged()
	var k1 := _board(s, &"knife")
	var k2 := _board(s, &"knife")
	var m := Mod135Run.attach(s)
	var lk := m.look(k1.uid, k2.uid)
	var at := k2.origin
	var rot := k2.rotation
	s.board.remove(k2.uid)
	var k3 := ItemInstance.create(s.items.get_def(&"knife"))
	t.check(s.board.place(k3, at, rot), "同名另一件放回原位")
	var res := m.drop("w1", lk["ticket"])
	t.eq(String(res["why"]), Mod135Fusion.WHY_STALE, "stale")
	t.check(s.board.has_item(k1.uid) and s.board.has_item(k3.uid), "两件都在")
	t.check(res.has("look") and String((res["look"] as Dictionary)["why"]) == Mod135Fusion.WHY_MISSING, "新预览：原被压那件不在了")
	var lk2 := m.look(k1.uid, k3.uid)
	t.check(bool(m.drop("w2", lk2["ticket"])["ok"]), "新预览可合")
	s.dispose()


static func run_no_room(t: TestCase) -> void:
	t.begin("MOD-135 · 产物放不回：预览 no_room、放手按普通摆放，拒绝不吞件")
	var s := _bagged()
	var k1 := _board(s, &"knife")
	var k2 := _board(s, &"knife")
	var m := Mod135Run.attach(s)
	var out_id := StringName(String(m.look(k1.uid, k2.uid)["output"]))
	var keep: ItemDef = s.items._defs[out_id]
	var big: ItemDef = keep.duplicate()
	var sh := ItemShape.new()
	var cells: Array[Vector2i] = []
	for x in 12:
		for y in 12:
			cells.append(Vector2i(x, y))
	sh.cells = cells
	big.shape = sh
	s.items._defs[out_id] = big
	var lk := m.look(k1.uid, k2.uid)
	t.eq(String(lk["why"]), Mod135Fusion.WHY_NO_ROOM, "预览：放不下")
	t.eq(String(lk["move"]), Mod135Fusion.MOVE_NORMAL, "按普通摆放")
	var c0 := int(s.tally.get("crafts", 0))
	var res := m.drop("n1", lk["ticket"])
	t.eq(String(res["why"]), Mod135Fusion.WHY_NO_ROOM, "确认拒绝")
	t.check(s.board.has_item(k1.uid) and s.board.has_item(k2.uid), "两件都在")
	t.eq(int(s.tally.get("crafts", 0)), c0, "没记合成")
	t.check(not m.book.has("n1"), "拒绝不记账")
	s.items._defs[out_id] = keep
	s.dispose()


static func run_off(t: TestCase) -> void:
	t.begin("MOD-135 · 关合成：开局关 / 中途停都按普通摆放，旧预览 stale 不合；重开后照合")
	var off := _switched({"crafting": false})
	if off != null:
		var a := _board(off, &"knife")
		var b := _board(off, &"knife")
		var lk := Mod135Fusion.look(off, a.uid, b.uid)
		t.eq(String(lk["why"]), Mod135Fusion.WHY_OFF, "开局关：预览说明")
		t.eq(String(lk["move"]), Mod135Fusion.MOVE_NORMAL, "开局关：普通摆放")
		t.eq(String(Mod135Fusion.drop(off, lk["ticket"])["why"]), Mod135Fusion.WHY_OFF, "开局关：拒绝")
		off.board.remove(a.uid)
		t.check(off.board.try_add(a, true), "普通移动照常")
		t.check(off.board.has_item(a.uid) and off.board.has_item(b.uid), "两件都在")
		off.dispose()
	var s := _bagged()
	var k1 := _board(s, &"knife")
	var k2 := _board(s, &"knife")
	var m := Mod135Run.attach(s)
	var lk1 := m.look(k1.uid, k2.uid)
	s.set_module_enabled(CraftingModule.ID, false)
	var res := m.drop("p1", lk1["ticket"])
	t.eq(String(res["why"]), Mod135Fusion.WHY_STALE, "中途停：旧预览 stale")
	t.eq(String(res["move"]), Mod135Fusion.MOVE_NORMAL, "交回普通摆放")
	t.eq(String(m.look(k1.uid, k2.uid)["why"]), Mod135Fusion.WHY_PAUSED, "停着：预览说明")
	s.board.remove(k1.uid)
	t.check(s.board.try_add(k1, true), "停着普通移动照常")
	t.check(s.board.has_item(k1.uid) and s.board.has_item(k2.uid), "两件都在")
	s.set_module_enabled(CraftingModule.ID, true)
	var lk2 := m.look(k1.uid, k2.uid)
	t.eq(String(lk2["why"]), "", "重开：能合")
	t.check(bool(m.drop("p2", lk2["ticket"])["ok"]), "重开后合了")
	s.dispose()


static func run_load(t: TestCase) -> void:
	t.begin("MOD-135 · 读档：回执随本层，读回后同号回放不再合；旧档 / 坏档不崩")
	var s := _bagged()
	var k1 := _board(s, &"knife")
	var k2 := _board(s, &"knife")
	var got := _fuse_case(t, s, k1, k2, "l1")
	var m: Mod135Run = got["run"]
	var m2 := Mod135Run.attach(s, JSON.parse_string(JSON.stringify(m.to_dict())))
	var n0 := ItemInstance._next_uid
	var again := m2.drop("l1", (got["look"] as Dictionary)["ticket"])
	t.check(bool(again.get("replay", false)), "读档后同号回放")
	t.eq(ItemInstance._next_uid, n0, "不再合")
	t.eq(int((again["product"] as Dictionary)["uid"]), int(((got["res"] as Dictionary)["product"] as Dictionary)["uid"]), "回执产物 UID 为整数且一致")
	t.check(Mod135Run.attach(s, {"book": [], "order": 1}).book.is_empty(), "坏档不崩")
	t.check(Mod135Run.attach(s, {}).book.is_empty(), "旧档 = 空账")
	s.dispose()
