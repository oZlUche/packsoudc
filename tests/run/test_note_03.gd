## NOTE-03 猎盟、使团的七张联合委托（设计稿 docs/plans/2026-12-15-joint-rewards.md 第二节）：
## 七张各从接下、做、撤离、点【完成】走一遍，少一样不成；办不成的图能换；读档进度还在；没登场时告示栏逐种子不变
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const J := preload("res://tests/run/test_joint_01.gd")
const Comm := preload("res://tests/run/test_comm_01.gd")
const Bench := preload("res://core/run/array_bench.gd")
const BenchTest := preload("res://tests/run/test_array_bench.gd")
const NEW: Array[String] = ["same_make", "ask_twice", "beast_paths", "split_vials", "field_prints", "seeds_along", "catch_caravan"]


## 八方都在、常规委托都开着
static func _open_all(m: MetaState, rep: int) -> void:
	J._open_all(m, rep)
	m.core_clears.append_array([&"thunder_ridge", &"clockwork_hourglass"])
	for fid in ["hunters", "envoy"]:
		m.commissions.rep[fid] = rep
		m.commissions.arrived[fid] = 0


static func _camp(id: String) -> GameFlow:
	var f := J._camp(id)
	_open_all(f.meta, 50)
	return f


static func _shops(r: RunState) -> Array:
	return J._nodes(r, "shop")


static func _beast_sides(r: RunState) -> Array:
	return r.map.node_ids().filter(func(id: int) -> bool: return not JointTrip.beasts_beside(r, id).is_empty() and not JointTrip.is_beast(r, id))


## 开一局：两家店、野兽旁边走得到两种地点
static func _run(f: GameFlow) -> RunState:
	for seed_ in range(1, 30):
		var r := Comm._run(f, &"free_mode", seed_)
		if r != null and _shops(r).size() >= 2 and _pair(r).size() == 2:
			r.travel.arrivals.clear()
			return r
	return null


## 同一头野兽旁边两处种类不同的地点
static func _pair(r: RunState) -> Array:
	for id in r.map.node_ids():
		if JointTrip.is_beast(r, id):
			var seen := {}
			for at in r.map.neighbors(id):
				seen[NodeEvents.effective_type(r.map.get_node(at))] = at
			if seen.size() >= 2:
				return seen.values().slice(0, 2)
	return []


## 真开一家店
static func _open(r: RunState, id: int) -> ShopSession:
	r.travel.start_at(id)
	r.events.current_shop = null
	r.events._open_shop(r.map.get_node(id))
	return r.events.current_shop


static func _found(r: RunState, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(r.items.get_def(id))
	r.board.try_add(inst, true)
	r.record_source(inst, "search")
	return inst


static func _sell(s: ShopSession, r: RunState, inst: ItemInstance) -> bool:
	s.home_board = r.board
	r.board.remove(inst.uid)
	s.board.grow_rows(3)
	return s.board.try_add(inst, true) and s.deal()


## 店里买一件铜矿：摆一件他的货到自己包里再付钱
static func _buy(s: ShopSession, r: RunState) -> ItemInstance:
	var inst := ItemInstance.create(r.items.get_def(&"copper_ore"))
	s.board.grow_rows(3)
	s.board.try_add(inst, true)
	s._owned[inst.uid] = [inst.origin, inst.rotation, inst.def, s.board]
	s.board.remove(inst.uid)
	r.board.try_add(inst, true)
	s.sync()
	r.wallet.earn(500, &"test")
	s.my_coins = s.left_total()
	return inst if s.deal() else null


## 每张怎么做；[param full] = false 时少做一样
static func _do(t: TestCase, r: RunState, id: String, full: bool) -> void:
	var shops := _shops(r)
	match id:
		"same_make":
			Comm._give(r, &"knife" if full else &"round_shield")
			J._visit(r, J._nodes(r, "battle")[0])
		"ask_twice":
			Comm._give(r, &"fire_crystal_low")
			_open(r, shops[0]).leave()
			_open(r, shops[1] if full else shops[0]).leave()
		"beast_paths":
			var two := _pair(r)
			J._visit(r, two[0])
			if full:
				J._visit(r, two[1])
		"split_vials":
			Comm._give(r, &"frost_gland" if full else &"beast_hide")
		"field_prints":
			if full:
				Comm._give(r, &"turnip")
			for at in _beast_sides(r).slice(0, 2):
				J._visit(r, at)
		"seeds_along":
			var s := _open(r, shops[0])
			t.check(_sell(s, r, _found(r, &"turnip")), "卖出芜菁")
			s.leave()
			Comm._give(r, &"cabbage" if full else &"turnip")
		"catch_caravan":
			var s := _open(r, shops[0])
			t.not_null(_buy(s, r), "买下铜矿")
			s.leave()
			_open(r, shops[1] if full else shops[0]).leave()


static func run_table(t: TestCase) -> void:
	t.begin("NOTE-03 · 七张读得成委托：两方、各 2 点、中英文、图和道具和敌人都有；十二张权重一共 100")
	var total := 0
	for id: String in JointNotes.ROWS:
		total += int(JointNotes.ROWS[id]["weight"])
	t.eq(total, 100, "权重")
	var f := J._camp("split_vials")
	for id in NEW:
		var row: Dictionary = JointNotes.ROWS[id]
		var d := NoticeBoard.def_of("note_9", JointNotes.note_of(id))
		t.eq([String(d.faction), String(d.partner)], row["factions"], "%s 两方" % id)
		t.eq([Commissions.reputation_of(d), d.stages[0].where, d.stages[0].count], [2, CommissionStage.CARRY, (row["parts"] as Array).size()], "%s 各 2 点、撤离才算" % id)
		t.check(String(row["texts"]["en"]) != "" and d.funds > 0, "%s 有英文、酬金" % id)
		for m: String in row["maps"]:
			t.not_null(f.chapter_of(StringName(m)), "%s：有这张图 %s" % [id, m])
	var vial: Dictionary = JointNotes.ROWS["split_vials"]["parts"][0]
	for i: String in vial["carry"]["ids"]:
		t.not_null(f.items.get_def(StringName(i)), "有 %s" % i)
	for e: String in vial["from"]:
		t.not_null(f.enemies.enemy(StringName(e)), "有 %s" % e)
	S.cleanup(J.SLOT)


static func run_each(t: TestCase) -> void:
	t.begin("NOTE-03 · 七张各走一遍：少一样不成 → 战败不记 → 做齐撤离 → 【完成】；两方各 +2、一份酬金")
	for id in NEW:
		var f := _camp(id)
		var book := f.meta.commissions
		var sides: Array = JointNotes.ROWS[id]["factions"]
		t.eq(f.take_commission(&"note_1"), "", "%s 接下" % id)
		if id == "same_make":
			book.notes["note_1"]["params"]["tried"] = ["knife"]
		var r := _run(f)
		t.not_null(r, "%s 开局" % id)
		if r == null:
			continue
		_do(t, r, id, false)
		t.check(Comm._leave(f), "%s 撤离" % id)
		t.eq(Comm._state(f, &"note_1"), [CommissionBook.TAKEN, 0], "%s 少一样：不成，下一局从头" % id)
		t.check(not JointNotes.can_swap(book, &"note_1"), "%s 图上做得了：不给换" % id)
		r = _run(f)
		_do(t, r, id, true)
		r.fail(&"time_out")
		f._settle_run()
		t.eq(Comm._state(f, &"note_1"), [CommissionBook.TAKEN, 0], "%s 战败不记" % id)
		r = _run(f)
		_do(t, r, id, true)
		t.check(Comm._leave(f), "%s 撤离" % id)
		t.eq(book.state_of(&"note_1"), CommissionBook.READY, "%s 做齐：可以交" % id)
		var before := [book.rep_of(StringName(sides[0])), book.rep_of(StringName(sides[1])), f.meta.funds]
		f.claim_commission(&"note_1")
		f.claim_commission(&"note_1")
		t.eq([book.rep_of(StringName(sides[0])) - before[0], book.rep_of(StringName(sides[1])) - before[1], f.meta.funds - before[2]],
			[2, 2, int(JointNotes.ROWS[id]["funds"])], "%s 两方各 2 点、一份酬金" % id)
	S.cleanup(J.SLOT)


static func run_strict(t: TestCase) -> void:
	t.begin("NOTE-03 · 不算的几种：换了一枚晶石问第二家、卖带进来的菜、带回同一种菜、丢了买的料、没带菜走过；野兽材料带出来也算画出兽径")
	var f := _camp("ask_twice")
	f.take_commission(&"note_1")
	var r := _run(f)
	var cm := CommissionModule.of(r)
	var shops := _shops(r)
	Comm._give(r, &"fire_crystal_low")
	_open(r, shops[0]).leave()
	for it: ItemInstance in r.board.items().duplicate():
		if it.def.id == &"fire_crystal_low":
			r.board.remove(it.uid)
	Comm._give(r, &"fire_crystal_low")
	_open(r, shops[1]).leave()
	t.eq(cm.progress(&"note_1", 0), 1, "同名的另一枚不算")
	_open(r, shops[0]).leave()
	t.eq(cm.progress(&"note_1", 0), 2, "带着新的这枚回头再问，算")

	f = _camp("seeds_along")
	f.take_commission(&"note_1")
	r = _run(f)
	cm = CommissionModule.of(r)
	var s := _open(r, shops[0] if r.map.has_node(shops[0]) else _shops(r)[0])
	var mine := ItemInstance.create(r.items.get_def(&"turnip"))
	r.board.try_add(mine, true)
	r.record_source(mine, "departure")
	t.check(_sell(s, r, mine), "卖出带进来的")
	t.eq(cm.progress(&"note_1", 0), 0, "带进来的不算")
	t.check(_sell(s, r, _found(r, &"turnip")), "卖出这一局得到的")
	t.eq(cm.progress(&"note_1", 0), 1, "成交当场就记")

	f = _camp("catch_caravan")
	f.take_commission(&"note_1")
	r = _run(f)
	cm = CommissionModule.of(r)
	shops = _shops(r)
	var got := _buy(_open(r, shops[0]), r)
	t.eq(cm.progress(&"note_1", 0), 1, "买了就记")
	r.board.remove(got.uid)
	Comm._give(r, &"copper_ore")
	_open(r, shops[1])
	t.eq(cm.progress(&"note_1", 0), 1, "换一件同样的不算")

	f = _camp("beast_paths")
	f.take_commission(&"note_1")
	r = _run(f)
	Comm._give(r, &"beast_hide")
	t.check(Comm._leave(f), "撤离")
	t.eq(f.meta.commissions.state_of(&"note_1"), CommissionBook.READY, "带出野兽材料也算")
	S.cleanup(J.SLOT)


static func run_midrun_save(t: TestCase) -> void:
	t.begin("NOTE-03 · 局内存档读回：问过哪家、走过哪处、买卖都还在，接着做得完；没接这几张时不多写")
	for id in ["ask_twice", "field_prints", "catch_caravan"]:
		var f := _camp(id)
		f.take_commission(&"note_1")
		var r := _run(f)
		var shops := _shops(r)
		var sides := _beast_sides(r)
		match id:
			"ask_twice":
				Comm._give(r, &"fire_crystal_low")
				_open(r, shops[0]).leave()
			"field_prints":
				Comm._give(r, &"turnip")
				J._visit(r, sides[0])
			"catch_caravan":
				var s := _open(r, shops[0])
				_buy(s, r)
				s.leave()
		t.eq(CommissionModule.of(r).progress(&"note_1", 0), 1, "%s 做了一半" % id)
		var back := RunState.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())), r.chapter, r.items, r.enemies, r.sets)
		if id == "field_prints":
			J._visit(back, sides[0])
			t.eq(CommissionModule.of(back).progress(&"note_1", 0), 1, "同一处不重复")
			J._visit(back, sides[1])
		else:
			back.events.economy = r.events.economy
			_open(back, shops[1])
		t.eq(CommissionModule.of(back).progress(&"note_1", 0), 2, "%s 读回接着做完" % id)
	var g := J._camp("lit_way_home")
	g.take_commission(&"note_1")
	var r2 := _run(g)
	Comm._give(r2, &"turnip")
	Comm._give(r2, &"fire_crystal_low")
	J._visit(r2, _beast_sides(r2)[0])
	t.check(CommissionModule.of(r2).to_dict().has("trip"), "带着联合委托时记着")
	S.cleanup(J.SLOT)


static func run_lacking(t: TestCase) -> void:
	t.begin("NOTE-03 · 去了办不成的图：能免费换一张普通纸条，没有奖励")
	for pair in [["ask_twice", &"thunder_ridge"], ["catch_caravan", &"thunder_ridge"], ["beast_paths", &"clockwork_hourglass"], ["field_prints", &"clockwork_hourglass"], ["split_vials", &"clockwork_hourglass"]]:
		var f := _camp(pair[0])
		f.meta.grant_unlock(&"main:thunder_ridge")
		f.meta.grant_unlock(&"main:clockwork_hourglass")
		var book := f.meta.commissions
		f.take_commission(&"note_1")
		t.not_null(Comm._run(f, pair[1], 5), "%s 开局" % pair[1])
		t.check(Comm._leave(f), "%s 撤离" % pair[1])
		t.check(JointNotes.can_swap(book, &"note_1"), "%s 在 %s 办不成：能换" % pair)
		var was := [f.meta.funds, book.rep.duplicate()]
		t.check(f.swap_commission(&"note_1"), "%s 换" % pair[0])
		t.eq([f.meta.funds, book.rep], was, "%s 换了不收钱、不给声望" % pair[0])
	S.cleanup(J.SLOT)


static func run_gate(t: TestCase) -> void:
	t.begin("NOTE-03 · 猎盟、使团没登场或声望不到：它们的几张不抽，告示栏逐种子和只有原来五张时一样；登场后十二张都能抽")
	var m := J._meta(1, 60)
	m.commissions.rep["society"] = 49     # 试阵台没开
	for id in JointNotes.eligible(m):
		t.check(not NEW.has(id), "没登场：%s 不抽" % id)
	m = J._meta(1, 60)
	_open_all(m, 60)
	t.eq(JointNotes.eligible(m).size(), 12, "都登场：十二张")
	m.commissions.rep["society"] = 49
	t.check(not JointNotes.eligible(m).has("same_make"), "试阵台没开：照着样子来不抽")
	m.commissions.rep["society"] = 60
	m.commissions.rep["envoy"] = 49
	var left := JointNotes.eligible(m)
	t.check(not left.has("ask_twice") and not left.has("seeds_along") and not left.has("catch_caravan") and left.has("beast_paths"), "使团差一点：它的三张不抽")
	var by := {}
	for seed_ in 700:
		var b := J._meta(9000 + seed_, 60)
		_open_all(b, 60)
		NoticeBoard.first_fill(b)
		b.runs += 1
		NoticeBoard.refresh(b)
		for n in J._joints(b.commissions):
			by[b.commissions.notes[n]["joint"]] = int(by.get(b.commissions.notes[n]["joint"], 0)) + 1
	t.eq(by.size(), 12, "十二张都会贴出来：%s" % by)


static func run_sample(t: TestCase) -> void:
	t.begin("NOTE-03 · 照着样子来：手头有这张，试阵台打赢就记下用的武器、盾、护甲；没接、打输都不记；纸条上写着试过哪几件")
	var f := BenchTest._flow()
	_open_all(f.meta, 50)
	var book := f.meta.commissions
	book.board_init = true
	book.pins = ["note_1", "", "", "", "", ""]
	book.note_seq = 1
	book.notes["note_1"] = JointNotes.note_of("same_make")
	var own := BenchTest._own(t, f, [&"steel_broadsword", &"whetstone", &"war_pack"])
	var b := Bench.open(f, BenchTest._who(f, &"brutus"))
	b.foe = &"raider"
	for i in [2, 0, 1]:
		BenchTest._put(t, b, 0, own[i])
	t.check(bool(b.fight(0).get("won", false)), "打赢")
	t.check(not book.notes["note_1"]["params"].has("tried"), "没接：不记")
	t.eq(f.take_commission(&"note_1"), "", "接下")
	b.fight(0)
	t.eq(book.notes["note_1"]["params"].get("tried", []), ["steel_broadsword"], "记下大剑，磨刀石和包不算")
	t.check(Commissions.def(&"note_1").stages[0].text.contains(Names.of(f.items.get_def(&"steel_broadsword"))), "纸条上写着")
	t.check(not JointNotes.tried_text({"tried": ["steel_broadsword", "round_shield"]}).contains("2") and JointNotes.tried_text({"tried": ["steel_broadsword", "round_shield", "leather_armor"]}).contains("3"), "试得多了只写最近两件和件数")
	var back := CommissionBook.from_dict(JSON.parse_string(JSON.stringify(book.to_dict())))
	t.eq(back.notes["note_1"]["params"]["tried"], ["steel_broadsword"], "读档还在")
	b.reset(1)
	t.check(not bool(b.fight(1).get("won", false)) and (book.notes["note_1"]["params"]["tried"] as Array).size() == 1, "空手输了：不记")
	S.cleanup(BenchTest.PREFIX)
