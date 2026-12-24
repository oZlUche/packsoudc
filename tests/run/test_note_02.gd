## NOTE-02 六种新纸条（设计稿 docs/plans/2026-12-15-faction-rewards.md 第三节右列）：
## 六张各从接下、做到、点【完成】走一遍；货捆丢了不罚钱、纸条作废；「换季」同种作物不算；办不成时免费换回原条；
## 声望只加一次；没抽到新条时告示逐种子不变。局内用固定地图 rest_two_exits：出生点 1 挨着休息点 2、5，2 通两处免费撤离点 3、4
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const Elite := preload("res://tests/enemies/test_elite_01.gd")
const Comm := preload("res://tests/run/test_comm_01.gd")
const J := preload("res://tests/run/test_joint_01.gd")
const Result := preload("res://ui/game/result_screen.gd")
const SLOT := "note_02"
const N := &"note_1"


## 营地里手头接着 [param fid] 的那条，被它替下的是这一方的左列新条
static func _camp(fid: String, map_name := "rest_two_exits") -> GameFlow:
	S.cleanup(SLOT)
	var f := Elite._flow(Base._content(), &"free_mode", SLOT)
	J._open_all(f.meta, 60)
	for i in f.chapters.size():
		if f.chapters[i].id == &"free_mode":
			f.chapters[i] = TestSupport.on_map(f.chapters[i], map_name)
	var book := f.meta.commissions
	for g in ["alchemy", "canteen", "smithy"]:
		book.grants[g] = true
	f.smith_recipes = SmithRecipeDef.load_all()
	f.tech_defs = GameFlow.load_techs()
	f.meta.tech_levels = {"smithy": 3}
	f.derive_techs()
	f.meta.facility_levels[&"smithy"] = 3
	book.board_init = true
	book.pins = ["note_1", "", "", "", "", ""]
	book.note_seq = 1
	book.notes["note_1"] = SecondNotes.note_of(fid, _orig(fid))
	return f


static func _orig(fid: String) -> Dictionary:
	var tpl: Dictionary = Commissions.faction(StringName(fid)).regular.filter(func(x: Dictionary) -> bool: return bool(x.get("fresh", false)))[0]
	return {"faction": fid, "goal": tpl["goal"], "params": (tpl.get("params", {}) as Dictionary).duplicate(true), "count": 2, "band": 1, "left": 2,
		"name": tpl["name"], "text": tpl["text"], "names": tpl["names"], "texts": tpl["texts"], "funds": 21}


static func _run(f: GameFlow) -> RunState:
	var r := Comm._run(f, &"free_mode", 3)
	r.wallet.earn(500, &"test")     # 固定图上深处那个撤离点要收费
	return r


static func _own(r: RunState, id: StringName, source := "warehouse") -> ItemInstance:
	if r.board.items().filter(func(x: ItemInstance) -> bool: return x.def.is_bag).is_empty():
		Comm._give(r, &"bag_leather")
	var it := ItemInstance.create(r.items.get_def(id))
	r.board.try_add(it, true)
	r.record_source(it, source)
	return it


## 站到 [param at] 撤离
static func _leave_at(f: GameFlow, at: int) -> bool:
	if at != f.run.travel.current_id:
		f.run.travel.start_at(at)
	if not f.extract():
		return false
	S.settle(f)
	f.meta.store_all()
	return f.result != null and f.result.is_extracted()


## 真走过去，路上弹的事件结掉
static func _walk(t: TestCase, f: GameFlow, id: int) -> void:
	S.settle(f)
	t.check(f.run.travel.step_to(id), "走到 %d" % id)
	S.settle(f)


static func _leave_any(f: GameFlow) -> bool:
	return _leave_at(f, J._nodes(f.run, "extract")[0])


static func _state(f: GameFlow) -> String:
	return f.meta.commissions.state_of(N)


## 点【完成】两回：3 点声望、一份酬金，只加一次
static func _claim(t: TestCase, f: GameFlow, fid: String) -> void:
	var book := f.meta.commissions
	t.eq(_state(f), CommissionBook.READY, "%s 做到了：可以交" % fid)
	var before := [book.rep_of(StringName(fid)), f.meta.funds]
	f.claim_commission(N)
	f.claim_commission(N)
	t.eq([book.rep_of(StringName(fid)) - before[0], f.meta.funds - before[1]], [3, int(SecondNotes.ROWS[fid]["funds"])], "%s 声望 3 点、一份酬金，只加一次" % fid)


static func run_table(t: TestCase) -> void:
	t.begin("NOTE-02 · 六张都读得成委托：3 点声望、中英文、酬金；存盘再读还认得原条")
	for fid: String in SecondNotes.ROWS:
		var f := _camp(fid)
		t.eq(f.take_commission(N), "", "%s 接下" % fid)
		var back := CommissionBook.from_dict(JSON.parse_string(JSON.stringify(f.meta.commissions.to_dict())))
		var d := NoticeBoard.def_of("note_1", back.notes["note_1"])
		t.eq([String(d.faction), Commissions.reputation_of(d), d.stages[0].count], [fid, 3, 1], "%s 一步、3 点" % fid)
		t.check(d.display_name != "" and d.stages[0].text != "" and d.funds > 0 and not d.stages[0].text.contains("{"), "%s 有名字、说明、酬金" % fid)
		t.eq(int(back.notes["note_1"]["orig"]["count"]), 2, "%s 原条还在" % fid)
		t.eq(NoticeBoard.def_of("note_1", back.notes["note_1"]).stages[0].where, (Commissions.GOALS[StringName(SecondNotes.ROWS[fid]["goal"])] as Array)[0], "%s 在哪办" % fid)
	Commissions.active = null
	S.cleanup(SLOT)


static func run_parcel(t: TestCase) -> void:
	t.begin("NOTE-02 · 原封送达：没带不算；带出去带回来才成；丢在地上、战败都作废，不罚钱")
	var f := _camp("legion")
	f.take_commission(N)
	var r := _run(f)
	t.check(_leave_at(f, 3), "没带货捆，撤离")
	t.eq(_state(f), CommissionBook.TAKEN, "没带：不算，也不作废")
	r = _run(f)
	var box := LoanCase.make(f.items.get_def(SecondNotes.PARCEL))
	t.check(r.board.try_add(box, true), "货捆放得下")
	r.record_source(box, "loan")
	t.check(not EventContext.takeable(box), "事件拿不走")
	t.check(_leave_at(f, 3), "带着撤离")
	t.eq(f.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == SecondNotes.PARCEL).size(), 0, "货捆交回，不进仓库")
	t.eq((f.last_commissions["void"] as Array).size(), 0, "没有作废的")
	_claim(t, f, "legion")
	for how in ["ground", "fail"]:
		f = _camp("legion")
		f.take_commission(N)
		r = _run(f)
		box = LoanCase.make(f.items.get_def(SecondNotes.PARCEL))
		r.board.try_add(box, true)
		r.record_source(box, "loan")
		var funds := f.meta.funds
		var rep := f.meta.commissions.rep_of(&"legion")
		if how == "ground":
			r.board.remove(box.uid)
			r.storage.admit(box)
			t.check(_leave_at(f, 3), "货捆丢在地上撤离")
		else:
			r.fail(&"time_out")
			f._settle_run()
		t.eq(_state(f), "", "%s：纸条作废" % how)
		t.check(not f.meta.commissions.in_hand().has(N), "%s：不占手头" % how)
		t.eq(f.meta.commissions.rep_of(&"legion"), rep, "%s：不扣声望" % how)
		t.check(f.meta.funds >= funds, "%s：不罚钱" % how)
		var rows := Result.commission_rows(f.last_commissions, f.meta)
		t.eq(rows.map(func(x: Dictionary) -> String: return String(x["state"])), ["void"], "%s：结算页写一条作废" % how)
		t.eq(String(f.meta.commissions.receipts[0]["kind"]), "void", "%s：回执" % how)
	S.cleanup(SLOT)


static func run_way(t: TestCase) -> void:
	t.begin("NOTE-02 · 返程路标：指定一处走得到的撤离点；没去休息点、走别的出口都不成；读档不换；没有休息点的图能换回原条")
	var f := _camp("cartographers")
	f.take_commission(N)
	var r := _run(f)
	var cm := CommissionModule.of(r)
	var to := cm.exit_of(N)
	t.eq(PaidExtracts.fee_of(r.map.get_node(to)), 0, "指定的是免费撤离点")
	var other: int = 7 - to
	t.eq([cm.ways()[0]["steps"], cm.ways()[0]["rested"]], [2, false], "还有两步，没去过休息点")
	t.check(_leave_at(f, to), "没去休息点就走")
	t.eq(_state(f), CommissionBook.TAKEN, "不成")
	r = _run(f)
	_walk(t, f, 2)
	to = CommissionModule.of(r).exit_of(N)
	other = 7 - to
	_walk(t, f, other)
	t.check(_leave_at(f, other), "从另一处走")
	t.eq(_state(f), CommissionBook.TAKEN, "不成")
	t.check(not f.can_swap_commission(N), "图上有得走：不给换")
	r = _run(f)
	_walk(t, f, 2)
	cm = CommissionModule.of(r)
	to = cm.exit_of(N)
	var kept := cm.to_dict()
	cm.restore(JSON.parse_string(JSON.stringify(kept)))
	t.eq(cm.exit_of(N), to, "读档不换")
	r.fail(&"time_out")
	f._settle_run()
	t.eq(_state(f), CommissionBook.TAKEN, "战败不记")
	r = _run(f)
	_walk(t, f, 2)
	to = CommissionModule.of(r).exit_of(N)
	_walk(t, f, to)
	t.eq([CommissionModule.of(r).ways()[0]["steps"], CommissionModule.of(r).ways()[0]["rested"]], [0, true], "到了，休息点也去过")
	t.check(_leave_at(f, to), "从指定的走")
	_claim(t, f, "cartographers")
	f = _camp("cartographers", "one_search")
	f.take_commission(N)
	r = _run(f)
	t.eq(CommissionModule.of(r).ways(), [] as Array[Dictionary], "没有休息点：不指")
	t.check(_leave_any(f), "撤离")
	_swaps_back(t, f, "cartographers")
	S.cleanup(SLOT)


## 能换，换回的正是原条，直接在手头，不花钱
static func _swaps_back(t: TestCase, f: GameFlow, fid: String) -> void:
	var book := f.meta.commissions
	var before := [f.meta.funds, book.rep_of(StringName(fid)), book.pins.duplicate()]
	t.check(f.can_swap_commission(N), "%s 办不成：能换" % fid)
	t.check(f.swap_commission(N), "%s 换" % fid)
	t.check(not book.notes.has("note_1") and _state(f) == "", "%s 旧的没了" % fid)
	var nid := NoticeBoard.PREFIX + str(book.note_seq)
	t.eq(book.state_of(StringName(nid)), CommissionBook.TAKEN, "%s 原条在手头" % fid)
	t.eq(book.notes[nid], _orig(fid), "%s 一字不差" % fid)
	t.eq([f.meta.funds, book.rep_of(StringName(fid)), book.pins], before, "%s 不花钱、不动告示栏" % fid)
	t.check(not f.swap_commission(StringName(nid)), "%s 原条不能再换" % fid)


static func run_meal(t: TestCase) -> void:
	t.begin("NOTE-02 · 留给晚到的人：只收自己带来的普通餐食；局里捡的、优良的不收；当场成立，战败也算；救护交付也算；没有休息点能换")
	var f := _camp("greylamp")
	f.take_commission(N)
	var r := _run(f)
	var here := r.map.get_node(2)
	_own(r, &"ration", "found")
	_own(r, &"salted_meat")
	t.check(not r.hooks.commission_can(CommissionModule.DONATE, here), "捡来的、优良的都不算")
	var mine := _own(r, &"dried_fruit")
	t.check(r.hooks.commission_can(CommissionModule.DONATE, here), "自带的普通餐食")
	t.check(not r.hooks.commission_can(CommissionModule.DONATE, r.map.get_node(3)), "不在休息点不行")
	t.eq(TextTemplate.context_for(r, here).get("note_meal", ""), Names.of(mine.def), "选项写出是哪一份")
	t.eq(r.hooks.commission_act(CommissionModule.DONATE, here).size(), 1, "留下")
	t.check(not r.board.has_item(mine.uid), "从背包里拿走")
	t.check(not r.hooks.commission_can(CommissionModule.DONATE, here), "只要一份")
	r.fail(&"time_out")
	f._settle_run()
	_claim(t, f, "greylamp")
	f = _camp("greylamp")
	f.take_commission(N)
	r = _run(f)
	CommissionModule.of(r).on_meal_given()
	CommissionModule.of(r).on_meal_given()
	t.eq(CommissionModule.of(r).progress(N, 0), 1, "救护交付：记一次")
	f = _camp("greylamp", "one_search")
	f.take_commission(N)
	_run(f)
	t.check(_leave_any(f), "没有休息点的图")
	_swaps_back(t, f, "greylamp")
	S.cleanup(SLOT)


static func run_season(t: TestCase) -> void:
	t.begin("NOTE-02 · 换季：同一块地种另一种才算，不等成熟；同种、没种过的地不算")
	var f := _camp("growers")
	f.take_commission(N)
	var n := f.meta.nursery
	n.fit(2)
	t.check(f.can_swap_commission(N), "哪块地都没种过：能换")
	var crops := Nursery.CROPS.keys()
	var a: StringName = crops[0]
	var b: StringName = crops[1]
	for crop in [a, b]:
		for id in (Nursery.CROPS[crop] as Dictionary).get("seed", {}):
			for _i in 4:
				f.meta.stash_item(ItemInstance.create(f.items.get_def(StringName(String(id)))))
	t.eq(f.sow_crop(1, b), "", "没种过的地种下")
	t.eq(_state(f), CommissionBook.TAKEN, "头一茬不算")
	NurseryPerks.remember(n, 0, a)
	t.check(not f.can_swap_commission(N), "有种过的地：不给换")
	t.eq(f.sow_crop(0, a), "", "种同一种")
	t.eq(_state(f), CommissionBook.TAKEN, "同种不算")
	t.eq(f.sow_crop(0, b), "", "种另一种")
	_claim(t, f, "growers")
	f = _camp("growers")
	f.take_commission(N)
	_swaps_back(t, f, "growers")
	S.cleanup(SLOT)


static func run_quotes(t: TestCase) -> void:
	t.begin("NOTE-02 · 两种办法：真料、补料都看过才算，不扣东西；同一张配方第二回不算；没得比能换")
	var f := _camp("society")
	var able := SecondNotes.comparable(f.meta, f.items)
	t.check(able.size() >= 2, "能比的配方 %s" % [able])
	var r1 := SmithRecipeDef.find(f.smith_recipes, able[0])
	var r2 := SmithRecipeDef.find(f.smith_recipes, able[1])
	t.check(not f.note_quote(r1, "real") and not f.note_quote(r1, "dust"), "没接：看了不记")
	f.take_commission(N)
	var had := [f.meta.funds, f.meta.dust, f.meta.warehouse.items().size()]
	t.check(not f.note_quote(r1, "dust"), "接之前看过的不算，只看了一种")
	t.check(not f.note_quote(r2, "real"), "不是同一张")
	t.check(f.note_quote(r1, "real"), "两种都看过")
	t.eq([f.meta.funds, f.meta.dust, f.meta.warehouse.items().size()], had, "不扣东西")
	_claim(t, f, "society")
	var book := f.meta.commissions
	book.notes["note_1"] = SecondNotes.note_of("society", _orig("society"))
	book.entries.erase("note_1")
	book.pins[0] = "note_1"
	f.take_commission(N)
	t.check(not f.note_quote(r1, "real") and not f.note_quote(r1, "dust"), "同一张配方只算第一次")
	t.check(not f.can_swap_commission(N), "还有别的可比")
	book.perks[SecondNotes.COMPARED] = SecondNotes.comparable(f.meta, f.items).map(func(x: StringName) -> String: return String(x)) + [String(r1.id)]
	_swaps_back(t, f, "society")
	S.cleanup(SLOT)


static func run_choice(t: TestCase) -> void:
	t.begin("NOTE-02 · 记下选择：不奉神也行；重选或跳过一次就成，战败也算；没有次数能换")
	for how in ["reroll", "skip"]:
		var f := _camp("pantheon")
		f.meta.commissions.rep["pantheon"] = 100
		f.take_commission(N)
		var r := _run(f)
		t.eq(r.selected_faith, &"", "不奉神")
		var lv := LevelModule.of(r)
		r.faith_rerolls = 1
		r.faith_skips = 1
		lv.gain(5000, &"test")
		t.check(not lv.offer().is_empty(), "有牌可选")
		t.eq(CommissionModule.of(r).progress(N, 0), 0, "没动：不记")
		t.check(lv.reroll() if how == "reroll" else lv.skip(), how)
		t.eq(CommissionModule.of(r).progress(N, 0), 1, "%s 记一次" % how)
		r.fail(&"time_out")
		f._settle_run()
		_claim(t, f, "pantheon")
	var g := _camp("pantheon")
	g.take_commission(N)
	g.meta.commissions.rep["pantheon"] = 0
	_swaps_back(t, g, "pantheon")
	S.cleanup(SLOT)


## 贴法：和不换的那份告示一张张对
static func run_board(t: TestCase) -> void:
	t.begin("NOTE-02 · 贴纸条：只换这一轮新贴的左列新条，约 40%，一方一轮最多一张，其余逐字不变；没有左列新条的种子整份不变")
	var items := Base._content().items
	var hits := 0
	var spots := 0
	var same := 0
	var by := {}
	for seed_ in 300:
		var a := J._meta(7000 + seed_, 60, false)
		a.commissions.grants["alchemy"] = true
		a.commissions.grants["smithy"] = true
		a.commissions.board_init = true
		NoticeBoard._ensure_pins(a.commissions)
		a.tech_levels = {"smithy": 3}
		a.facility_levels[&"smithy"] = 3
		NurseryPerks.remember(a.nursery, 0, &"turnip")
		var b := MetaState.from_dict(a.to_dict(), items, GameFlow.load_meta_rules())
		b.market_seed = a.market_seed
		NoticeBoard.refresh(a, items)
		var second := a.commissions.notes.values().filter(func(n: Dictionary) -> bool: return SecondNotes.is_second(n))
		# 对照：把换过的还原
		var plain := {}
		for nid in a.commissions.notes:
			var n: Dictionary = a.commissions.notes[nid]
			plain[nid] = n["orig"] if SecondNotes.is_second(n) else n
			var tpl_new: bool = _orig(String(n["faction"]))["name"] == String(plain[nid]["name"])
			spots += 1 if tpl_new and SecondNotes.available(a, String(n["faction"]), items) else 0
		var sides := second.map(func(n: Dictionary) -> String: return String(n["second"]))
		for fid in sides:
			t.eq(sides.count(fid), 1, "%d %s 最多一张" % [seed_, fid])
			by[fid] = int(by.get(fid, 0)) + 1
		hits += second.size()
		Commissions.active = b.commissions
		NoticeBoard.refresh(b, null)
		if second.is_empty() and JSON.stringify(a.commissions.notes) == JSON.stringify(b.commissions.notes):
			same += 1
		if not a.commissions.notes.values().any(func(n: Dictionary) -> bool: return JointNotes.is_joint(n)) \
				and not b.commissions.notes.values().any(func(n: Dictionary) -> bool: return SecondNotes.is_second(n)):
			t.eq(JSON.stringify(plain), JSON.stringify(b.commissions.notes), "%d 除了换的那张，逐字不变" % seed_)
	var share := float(hits) / maxf(1.0, float(spots))
	t.check(share > 0.3 and share < 0.5, "换了 %d / %d = %.2f，约四成" % [hits, spots, share])
	t.check(same > 0, "没抽到新条的种子整份不变 %d" % same)
	t.check(by.size() >= 4, "几方都会来 %s" % by)
	Commissions.active = null


static func run_gates(t: TestCase) -> void:
	t.begin("NOTE-02 · 办不成的不抽：没有重选跳过次数、没种过地、没开炼金都不来")
	var items := Base._content().items
	var m := J._meta(1, 60, false)
	t.check(not SecondNotes.available(m, "growers", items), "没种过地")
	NurseryPerks.remember(m.nursery, 0, &"turnip")
	t.check(SecondNotes.available(m, "growers", items), "种过")
	t.check(not SecondNotes.available(m, "society", items), "没开炼金")
	m.commissions.rep["pantheon"] = 0
	t.check(not SecondNotes.available(m, "pantheon", items), "没有次数")
	m.commissions.rep["pantheon"] = 100
	t.check(SecondNotes.available(m, "pantheon", items), "有次数")
	t.check(not SecondNotes.available(m, "hunters", items), "没登场的没有")
	Commissions.active = null
