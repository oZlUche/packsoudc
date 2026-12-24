## JOINT-01 联合委托（设计稿 docs/plans/2026-12-15-joint-rewards.md 第二节，先做五张）：
## 五张各从接下、在图上做到、撤离、点【完成】走一遍；两方各加 2 点只加一次；一轮最多贴一张、每方仍有一张；
## 声望没到 50 告示栏逐种子不变；图上没有要去的地方能免费换一张；读档不丢进度
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const Elite := preload("res://tests/enemies/test_elite_01.gd")
const Comm := preload("res://tests/run/test_comm_01.gd")
const R342 := preload("res://tests/meta/test_reputation_342.gd")
const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const Bare := preload("res://tests/ui/test_no_bare_text_226.gd")
const SLOT := "joint_01"
const SIDES := ["legion", "cartographers", "greylamp", "growers", "society", "pantheon"]
## JOINT-01 的五张（猎盟、使团的七张在 test_joint_note_03）
const FIVE: Array[String] = ["road_width", "test_colors", "split_lamp", "season_soup", "lit_way_home"]


## 六方都开着、声望都是 [param rep] 的局外
static func _open_all(m: MetaState, rep: int) -> void:
	R342._open_legion(m.commissions)
	for d in Commissions.defs():
		if Commissions.is_story(d):
			R342._done(m.commissions, [d.id])
	for fid in SIDES:
		m.commissions.rep[fid] = rep
		m.commissions.arrived[fid] = 0
	m.commissions.grants["nursery"] = true


static func _meta(seed_: int, rep: int, maps := true) -> MetaState:
	var m := MetaState.new(GameFlow.load_meta_rules())
	m.market_seed = seed_
	_open_all(m, rep)
	if maps:
		m.grant_unlock(&"main:clockwork_hourglass")
	return m


static func _camp(id: String) -> GameFlow:
	S.cleanup(SLOT)
	var f := Elite._flow(Base._content(), &"free_mode", SLOT)
	_open_all(f.meta, 50)
	var book := f.meta.commissions
	book.board_init = true
	book.pins = ["note_1", "", "", "", "", ""]
	book.note_seq = 1
	book.notes["note_1"] = JointNotes.note_of(id)
	return f


static func _joints(book: CommissionBook) -> Array:
	return NoticeBoard.posted(book).filter(func(n: String) -> bool: return JointNotes.is_joint(book.notes[n]))


static func _nodes(r: RunState, kind: String) -> Array:
	return r.map.node_ids().filter(func(n: int) -> bool:
		var node := r.map.get_node(n)
		return ResourceNodes.is_resource(node) if kind == "resource" else String(NodeEvents.effective_type(node)) == kind)


## 走到这个点（和真走一样：记到访、发 moved）
static func _visit(r: RunState, id: int) -> void:
	var from := r.travel.current_id
	r.travel.arrivals[id] = true
	r.travel.moved.emit(MoveIntent.step(from, id, 0), true)


static func _altar(r: RunState, id: int) -> void:
	r.events.altar_opened.emit(r.map.get_node(id))


## 开一局，图上休息点、资源点够用
static func _run(f: GameFlow) -> RunState:
	for seed_ in range(1, 12):
		var r := Comm._run(f, &"free_mode", seed_)
		if r != null and _nodes(r, "rest").size() >= 2 and _nodes(r, "resource").size() >= 1:
			for n in _nodes(r, "rest"):
				r.travel.arrivals.erase(n)
			return r
	return null


## 每张纸条在图上怎么做；[param full] = false 时少做一样
static func _do(r: RunState, id: String, full: bool) -> void:
	var rests := _nodes(r, "rest")
	match id:
		"road_width":
			_visit(r, _nodes(r, "resource")[0])
			if full:
				Comm._give(r, &"copper_ore")
		"test_colors":
			if full:
				Comm._give(r, &"fire_crystal_low")
			_visit(r, rests[0])
			_altar(r, rests[0])
		"split_lamp":
			_visit(r, rests[0])
			_altar(r, rests[0])
			if full:
				_visit(r, rests[1])
		"season_soup":
			Comm._give(r, &"turnip")
			if full:
				Comm._give(r, &"wild_berry")
		"lit_way_home":
			if full:
				_visit(r, rests[0])


static func run_table(t: TestCase) -> void:
	t.begin("JOINT-01 · 五张都读得成委托：两方、各 2 点、中英文；季节汤认得几种能种的食材")
	var c := Base._content()
	for id: String in JointNotes.ROWS:
		var d := NoticeBoard.def_of("note_9", JointNotes.note_of(id))
		t.eq([String(d.faction), String(d.partner)], JointNotes.ROWS[id]["factions"], "%s 两方" % id)
		t.eq(Commissions.reputation_of(d), 2, "%s 各 2 点" % id)
		t.eq(d.stages[0].where, CommissionStage.CARRY, "%s 撤离才算" % id)
		t.check(d.display_name != "" and d.stages[0].text != "" and d.funds > 0, "%s 有名字、说明、酬金" % id)
		for m: String in JointNotes.ROWS[id]["maps"]:
			t.not_null(Elite._flow(c, &"free_mode", SLOT).chapter_of(StringName(m)), "%s：有这张图 %s" % [id, m])
	t.check(JointNotes.crops().size() >= 2, "能种的食材至少两种")
	for id in JointNotes.crops():
		t.not_null(c.items.get_def(StringName(id)), "有 %s" % id)
	for id: String in JointNotes.ROWS["test_colors"]["parts"][0]["hold"]:
		t.not_null(c.items.get_def(StringName(id)), "有 %s" % id)
	S.cleanup(SLOT)


static func run_each(t: TestCase) -> void:
	t.begin("JOINT-01 · 五张各走一遍：接下 → 少做一样不成 → 战败不记 → 做齐撤离 → 【完成】；两方各 +2、只加一次")
	for id: String in FIVE:
		var f := _camp(id)
		var book := f.meta.commissions
		var sides: Array = JointNotes.ROWS[id]["factions"]
		t.eq(f.take_commission(&"note_1"), "", "%s 接下" % id)
		var r := _run(f)
		t.not_null(r, "%s 开局" % id)
		if r == null:
			continue
		_do(r, id, false)
		t.check(Comm._leave(f), "%s 撤离" % id)
		t.eq(Comm._state(f, &"note_1"), [CommissionBook.TAKEN, 0], "%s 少一样：不成，下一局从头" % id)
		t.check(not JointNotes.can_swap(book, &"note_1"), "%s 图上有地方去：不给换" % id)
		r = _run(f)
		_do(r, id, true)
		r.fail(&"time_out")
		f._settle_run()
		t.eq(Comm._state(f, &"note_1"), [CommissionBook.TAKEN, 0], "%s 战败不记" % id)
		r = _run(f)
		_do(r, id, true)
		t.check(Comm._leave(f), "%s 撤离" % id)
		t.eq(book.state_of(&"note_1"), CommissionBook.READY, "%s 做齐：可以交" % id)
		var before := [book.rep_of(StringName(sides[0])), book.rep_of(StringName(sides[1])), f.meta.funds]
		f.claim_commission(&"note_1")
		f.claim_commission(&"note_1")
		t.eq([book.rep_of(StringName(sides[0])) - before[0], book.rep_of(StringName(sides[1])) - before[1], f.meta.funds - before[2]],
			[2, 2, int(JointNotes.ROWS[id]["funds"])], "%s 两方各 2 点、一份酬金，点两回只加一次" % id)
		for fid in SIDES:
			if not sides.has(fid):
				t.eq(book.rep_of(StringName(fid)), 50, "%s 不动 %s" % [id, fid])
	S.cleanup(SLOT)


static func run_split_same_rest(t: TestCase) -> void:
	t.begin("JOINT-01 · 分灯：先到休息点再看神坛也行；只在同一处休息点来回不算两处")
	var f := _camp("split_lamp")
	f.take_commission(&"note_1")
	var r := _run(f)
	var rests := _nodes(r, "rest")
	var cm := CommissionModule.of(r)
	_visit(r, rests[1])
	_visit(r, rests[1])
	t.eq(cm.progress(&"note_1", 0), 0, "一处走两回：不算")
	_visit(r, rests[0])
	t.eq(cm.progress(&"note_1", 0), 1, "第二处休息点")
	_altar(r, rests[0])
	_altar(r, rests[0])
	t.eq(cm.progress(&"note_1", 0), 2, "再开神坛：两样都有，不重复记")
	S.cleanup(SLOT)


static func run_board(t: TestCase) -> void:
	t.begin("JOINT-01 · 回营贴纸条：一轮最多一张，换掉的最多一张，每方仍有一张；约 20%；五张都会来，分灯最少")
	var hits := 0
	var chances := 0
	var by := {}
	for id: String in JointNotes.ROWS:
		by[id] = 0
	for seed_ in 400:
		var m := _meta(3000 + seed_, 60)
		var book := m.commissions
		NoticeBoard.first_fill(m)
		t.eq(_joints(book).size(), 0, "%d 头一批没有" % seed_)
		for _k in 3:
			m.runs += 1
			var since := book.note_seq
			var old := NoticeBoard.posted(book).filter(func(n: String) -> bool: return int(book.notes[n]["left"]) > 1)
			var had := _joints(book)
			NoticeBoard.refresh(m)
			var fresh := _joints(book).filter(func(n: String) -> bool: return not had.has(n))
			t.check(fresh.size() <= 1, "%d 一轮最多一张" % seed_)
			for f in NoticeBoard.open_factions(book):
				t.check(NoticeBoard.posted(book).any(func(n: String) -> bool: return JointNotes.belongs(book.notes[n], String(f.id))), "%d %s 仍有一张" % [seed_, f.id])
			if not fresh.is_empty():
				t.check(int(String(fresh[0]).trim_prefix("note_")) > since, "%d 是这一轮的" % seed_)
				hits += 1
				by[String(book.notes[fresh[0]]["joint"])] += 1
			chances += 1
			var gone := old.filter(func(n: String) -> bool: return not NoticeBoard.posted(book).has(n))
			t.check(gone.size() <= 2, "%d 以前贴的最多保底、联合各换掉一张" % seed_)
	var share := float(hits) / chances
	print("JOINT-01 贴出 %d / %d = %.3f %s" % [hits, chances, share, by])
	t.check(share > 0.16 and share < 0.24, "贴出的占比 %.3f" % share)
	for id: String in by:
		if FIVE.has(id):
			t.check(int(by[id]) > 0, "%s 会来（%d）" % [id, by[id]])


static func run_gate(t: TestCase) -> void:
	t.begin("JOINT-01 · 声望没到 50：不来，告示栏逐种子和没有联合委托时一样；做不了的图不抽；同一张不重复")
	var same := true
	for seed_ in 60:
		var one := _meta(seed_, 49)
		NoticeBoard.first_fill(one)
		for _k in 4:
			one.runs += 1
			t.check(JointNotes.eligible(one).is_empty(), "49 点：没有能抽的")
			var before := one.commissions.note_seq
			NoticeBoard.refresh(one)
			var text := JSON.stringify([one.commissions.pins, one.commissions.notes, one.commissions.note_seq])
			JointNotes.offer(one, before)
			same = same and text == JSON.stringify([one.commissions.pins, one.commissions.notes, one.commissions.note_seq])
			same = same and _joints(one.commissions).is_empty()
	t.check(same, "没到 50：栏上一个字不变")
	var m := _meta(1, 50)
	t.eq(JointNotes.eligible(m), FIVE + (["same_make"] as Array[String]), "都到 50：五张都能抽，试阵台开了再加一张")
	m.commissions.rep["greylamp"] = 49
	t.eq(JointNotes.eligible(m), ["road_width", "test_colors", "same_make"] as Array[String], "灰灯差一点：带灰灯的三张不抽")
	m.commissions.rep["greylamp"] = 50
	m.commissions.notes["note_77"] = JointNotes.note_of("season_soup")
	t.check(not JointNotes.eligible(m).has("season_soup"), "栏上有了：不再抽同一张")
	t.check(not JointNotes.reachable(m, ["thunder_ridge"]), "图没开放：办不成")
	m.grant_unlock(&"main:thunder_ridge")
	t.check(JointNotes.reachable(m, ["thunder_ridge"]), "开放了：办得成")


static func run_cart(t: TestCase) -> void:
	t.begin("JOINT-01 · 后勤的【回程车】不改联合委托")
	var m := _meta(4, 100)
	m.commissions.notes["note_1"] = JointNotes.note_of("road_width")
	var plain := JointNotes.note_of("road_width")
	plain.erase("partner")
	m.commissions.notes["note_2"] = plain
	t.check(LogisticsDeals.can_cart(m, &"note_2"), "后勤一方的能改")
	t.check(not LogisticsDeals.can_cart(m, &"note_1"), "两方合贴的不能改")


static func run_swap(t: TestCase) -> void:
	t.begin("JOINT-01 · 图上没有第二处休息点：回营能免费换一张普通纸条，没有奖励；读档还在；别的纸条换不了")
	var f := _camp("split_lamp")
	f.meta.grant_unlock(&"main:thunder_ridge")
	var book := f.meta.commissions
	f.take_commission(&"note_1")
	t.check(not f.swap_commission(&"note_1"), "还没去过：不给换")
	Comm._run(f, &"thunder_ridge", 5)
	t.check(Comm._leave(f), "雷脊撤离")
	t.check(JointNotes.can_swap(book, &"note_1"), "只有一处休息点：能换")
	var back := MetaState.from_dict(f.meta.to_dict(), f.items, f.meta_rules)
	t.check(back != null and JointNotes.can_swap(back.commissions, &"note_1"), "读档还能换")
	Commissions.active = book     # 读回的那份会顶成当前的，换回来
	var was := [f.meta.funds, book.rep.duplicate(), NoticeBoard.posted(book), book.in_hand().size()]
	t.check(f.swap_commission(&"note_1"), "换")
	t.check(not book.notes.has("note_1"), "原来那张没了")
	t.eq([f.meta.funds, book.rep, NoticeBoard.posted(book), book.in_hand().size()], was, "没给钱没给声望，栏上不变，手头仍是那么多")
	var now: Array = book.in_hand().filter(func(i: StringName) -> bool: return NoticeBoard.is_note(i))
	t.eq(now.size(), 1, "手头一张")
	t.check(not JointNotes.is_joint(book.notes[String(now[0])]) and ["pantheon", "greylamp"].has(String(book.notes[String(now[0])]["faction"])), "是两方之一的普通纸条")
	t.eq(book.pins.size(), NoticeBoard.PINS, "钉位还是六个")
	t.check(not f.swap_commission(now[0]), "普通纸条换不了")
	S.cleanup(SLOT)


static func run_swap_full(t: TestCase) -> void:
	t.begin("JOINT-01 · 栏上六张贴满时也能换")
	var m := _meta(9, 60)
	var book := m.commissions
	book.notes["note_90"] = JointNotes.note_of("split_lamp")
	book.pins = ["note_90", "", "", "", "", ""]
	book.board_init = true
	book.note_seq = 90
	t.check(Commissions.take(book, Commissions.def(&"note_90") if Commissions.def(&"note_90") != null else NoticeBoard.def_of("note_90", book.notes["note_90"])), "接下")
	var rng := NoticeBoard._rng(m, "t")
	for _i in 60:
		NoticeBoard._post(book, rng)
	t.check(not book.pins.has(""), "贴满")
	JointNotes.mark_stuck(book, &"note_90")
	var pins := book.pins.duplicate()
	t.check(JointNotes.swap(m, &"note_90"), "换")
	t.eq(Array(book.pins), Array(pins), "栏上六张没动")


static func run_midrun_save(t: TestCase) -> void:
	t.begin("JOINT-01 · 局内做了一半存档读回：做过的那样还记着")
	var f := _camp("split_lamp")
	f.take_commission(&"note_1")
	var r := _run(f)
	var rests := _nodes(r, "rest")
	_visit(r, rests[0])
	_altar(r, rests[0])
	t.eq(CommissionModule.of(r).progress(&"note_1", 0), 1, "看过神坛")
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())), r.chapter, r.items, r.enemies, r.sets)
	t.eq(CommissionModule.of(back).progress(&"note_1", 0), 1, "读回：还记着")
	_visit(back, rests[1])
	t.eq(CommissionModule.of(back).progress(&"note_1", 0), 2, "接着走到第二处")
	var book := CommissionBook.from_dict(JSON.parse_string(JSON.stringify(f.meta.commissions.to_dict())))
	var d := NoticeBoard.def_of("note_1", book.notes["note_1"])
	t.eq([String(d.partner), d.stages[0].count], ["greylamp", 2], "局外读回：还是两方的那一张")
	S.cleanup(SLOT)


static func frame_card(t: TestCase, root: Window) -> void:
	t.begin("JOINT-01 · 告示栏：两方纹章并排一样大、声望写双方；手头能换的有【换一张】，点了换成普通纸条；字不裸")
	ItemInstance.reset_uid_counter()
	var f := W178._flow()
	_open_all(f.meta, 50)
	var book := f.meta.commissions
	book.board_init = true
	book.pins = ["note_1", "note_2", "", "", "", ""]
	book.note_seq = 2
	book.notes["note_1"] = JointNotes.note_of("test_colors")
	book.notes["note_2"] = JointNotes.note_of("split_lamp")
	var s: Control = W178._screen(f, root)
	s.show_tab("commissions")
	var p = s.commission_panel()
	p.show_sub("regular")
	var card: Control = p.find_child("Card_note_1", true, false)
	t.not_null(card, "栏上有卡")
	var a := card.find_child("Emblem", true, false) as TextureRect
	var b := card.find_child("Emblem2", true, false) as TextureRect
	t.check(a != null and b != null and a.custom_minimum_size == b.custom_minimum_size and a.texture != b.texture, "两枚纹章一样大")
	t.eq(p.take(&"note_2"), "", "接下")
	t.check(p.find_child("Swap_note_2", true, false) == null, "还没出征：没有【换一张】")
	JointNotes.mark_stuck(book, &"note_2")
	p.rebuild()
	var key := p.find_child("Swap_note_2", true, false) as Button
	t.not_null(key, "图上没有要去的地方：有【换一张】")
	t.eq(Bare.audit(p, "joint01"), [] as Array[String], "字不裸")
	if key != null:
		key.pressed.emit()
	t.check(not book.notes.has("note_2") and book.in_hand().any(func(i: StringName) -> bool: return NoticeBoard.is_note(i)), "换成一张普通纸条")
	p.last_sub = "story"
	s.queue_free()
	W178._cleanup()
