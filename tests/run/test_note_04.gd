## NOTE-04（docs/plans/2026-12-24-help-for-new-things.md 第三节）：六张委托（「急不得」拆成连着的两张）各从接下走到领取 —— 做不到也接得下；
## 跨几局按不同的小型区域、不同的来头记，同一样不重复；读档不丢也不重记；没接的时候照常玩。
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const C1 := preload("res://tests/run/test_comm_01.gd")
const Elite := preload("res://tests/enemies/test_elite_01.gd")
const Brew := preload("res://tests/meta/test_brew_01.gd")
const U1 := preload("res://tests/battle/test_unique_01.gd")
const H := preload("res://tests/battle/test_weapon_habits.gd")
const PLACES := &"cartographers_small_places"
const BARREL := &"greylamp_slow_barrel"
const ROAD := &"greylamp_brew_road"
const HEAVY := &"legion_heavy_thing"
const Trophy := preload("res://tests/run/test_trophy_01.gd")
const Link := preload("res://tests/run/test_link_01.gd")
const BELLS := &"society_two_bells"
const MOTHS := &"growers_night_moths"
const NAMED := &"hunters_named_elites"
const ALL: Array[StringName] = [PLACES, BARREL, HEAVY, BELLS, MOTHS, NAMED]


## 只接着这五张；[param taken] 假 = 一张都没接
static func _camp(taken := true) -> GameFlow:
	var f := C1._camp([])
	var book := f.meta.commissions
	for d in Commissions.defs():
		if Commissions.is_story(d):
			book.entries[String(d.id)] = {"state": CommissionBook.DONE, "stage": 0, "progress": 0, "keys": [], "times": 1, "pick": "", "seq": 0}
	for fid in ["growers", "hunters"]:
		book.rep[fid] = 25
		book.arrived[fid] = 1
	if taken:
		for id in ALL + [ROAD]:
			book.entries.erase(String(id))
	f.sync_commissions()
	return f


## 小型区域的入口都找到了
static func _find_places(f: GameFlow) -> void:
	for c in f.chapters.filter(SideAreas.is_side):
		if not f.meta.core_clears.has(c.side_area.requires_core):
			f.meta.core_clears.append(c.side_area.requires_core)


static func _quit(f: GameFlow) -> void:
	f.run.fail(&"time_out")
	f._settle_run()


static func _reloaded(r: RunState) -> CommissionModule:
	return CommissionModule.of(RunState.from_dict(r.to_dict().duplicate(true), r.chapter, r.items, r.enemies, r.sets))


static func run_defs(t: TestCase) -> void:
	t.begin("NOTE-04 · 六张自动接上，什么都没解锁也接得下；中英文都有；60 金、5 点声望（「急不得」的 60 金在接着的那张）")
	t.eq(Commissions.validate_all(Commissions.defs(), Commissions.factions()), [] as Array[String], "前置都对得上")
	var f := _camp()
	for id in ALL:
		var d := Commissions.def(id)
		t.eq(f.meta.commissions.state_of(id), CommissionBook.TAKEN, "%s 接上" % id)
		t.eq([d.funds, d.reputation, d.min_rep], [0 if id == BARREL else 60, 5, 10], "%s 报酬和门槛" % id)
		t.check(d.quote.length() <= 40 and d.quotes.get("en", "") != "" and d.stages.all(func(s: CommissionStage) -> bool: return s.texts.get("en", "") != ""), "%s 引文和步骤" % id)
	t.is_null(f.commission_map(Commissions.def(PLACES)), "小型区域还没找到：卡上没有【前往】")
	S.cleanup(C1.SLOT)


static func run_places(t: TestCase) -> void:
	t.begin("NOTE-04 · 图上没有的地方：两处各记一次，败退也算；同一处再去、主图都不算")
	var f := _camp()
	_find_places(f)
	var first := f.commission_map(Commissions.def(PLACES))
	t.check(SideAreas.is_side(first), "【前往】挑一处小型区域")
	for row: Array in [[&"free_mode", 0], [&"empty_market", 1], [&"empty_market", 1], [&"moving_day", 2]]:
		var r := C1._run(f, row[0], 5)
		t.not_null(r, "%s 开得了局" % row[0])
		if r == null:
			return
		var mod := CommissionModule.of(r)
		mod.on_visit(r.current_node())
		mod.on_visit(r.current_node())
		t.eq([mod.progress(PLACES, 0), _reloaded(r).progress(PLACES, 0)], [row[1], row[1]], "%s：局内和读档后" % row[0])
		_quit(f)
		f.meta.commissions = CommissionBook.from_dict(f.meta.commissions.to_dict())
		if int(row[1]) == 1:
			var next := f.commission_map(Commissions.def(PLACES))     # 没去过的还有搬家和蜂坡
			t.check(next == null or (SideAreas.is_side(next) and next.id != &"empty_market"), "【前往】不再挑去过的")
	C1._claimed(t, f, PLACES, &"cartographers", 60)
	S.cleanup(C1.SLOT)


static func run_walk(t: TestCase) -> void:
	t.begin("NOTE-04 · 图上没有的地方：真走一步就记上")
	var f := _camp()
	_find_places(f)
	var r := C1._run(f, &"empty_market", 5)
	t.check(f.step_to(r.travel.available_moves()[0]), "走一步")
	t.eq(CommissionModule.of(r).progress(PLACES, 0), 1, "记了一处")
	S.cleanup(C1.SLOT)


static func run_barrel(t: TestCase) -> void:
	t.begin("NOTE-04 · 急不得：早开的、酸了的不算；酿成了办成，接着「路上喝的」；买来的蜜酒不算，战败不算，带着酿的撤离才办成")
	var f := Brew._flow()
	f.meta.commissions.rep["greylamp"] = 25
	f.sync_commissions()
	t.eq(f.meta.commissions.state_of(BARREL), CommissionBook.TAKEN, "接上")
	for row: Array in [[&"berry_wine", 1, 0], [&"sour_failure", 2, 0], [&"sour_failure", 4, 0], [&"berry_wine", 2, 1], [&"honey_mead", 3, 1]]:
		Brew._lay(f, Brew.MIX[row[0]])
		f.brew(&"seal")
		Brew._trips(f, row[1])
		f.brew(&"open")
		t.eq(f.meta.commissions.state_of(BARREL), CommissionBook.READY if int(row[2]) == 1 else CommissionBook.TAKEN, "%s 放 %d 趟" % [row[0], row[1]])
	C1._claimed(t, f, BARREL, &"greylamp", 0)
	t.eq(f.meta.commissions.state_of(ROAD), CommissionBook.TAKEN, "接着是「路上喝的」")
	S.cleanup(Brew.PREFIX)
	var g := _camp()
	Commissions.credit(g.meta, Commissions.def(BARREL), 0, "brew:1", g.items)
	g.claim_commission(BARREL)
	for row: Array in [[&"mead", true, CommissionBook.TAKEN], [&"berry_wine", false, CommissionBook.TAKEN], [&"aged_berry_wine", true, CommissionBook.READY]]:
		var r := C1._run(g, &"free_mode", 5)
		C1._give(r, row[0])
		if row[1]:
			t.check(C1._leave(g), "撤离")
		else:
			_quit(g)
		t.eq(g.meta.commissions.state_of(ROAD), row[2], "带着 %s，%s" % [row[0], "撤离" if row[1] else "战败"])
	C1._claimed(t, g, ROAD, &"greylamp", 60)
	S.cleanup(C1.SLOT)


static func run_moths(t: TestCase) -> void:
	t.begin("NOTE-04 · 夜里才有的：白天带出来的不算，战败不算；两份可以分两夜带")
	var f := _camp()
	for row: Array in [[false, true, 0], [true, false, 0], [true, true, 1], [true, true, 2]]:
		f.next_night = row[0]
		var r := C1._run(f, &"free_mode", 5)
		t.eq(not r.night.is_empty(), row[0], "夜里还是白天")
		C1._give(r, &"moth_dust")
		if row[1]:
			t.check(C1._leave(f), "撤离")
		else:
			_quit(f)
		f.meta.commissions = CommissionBook.from_dict(f.meta.commissions.to_dict())
		t.eq(C1._state(f, MOTHS), [CommissionBook.READY if int(row[2]) == 2 else CommissionBook.TAKEN, row[2]], "夜里 %s，撤离 %s" % [row[0], row[1]])
	C1._claimed(t, f, MOTHS, &"growers", 60)
	S.cleanup(C1.SLOT)


## 在精英点打赢一场，来头换成 [param origin]
static func _beat(f: GameFlow, origin: StringName) -> void:
	var r := f.run
	var node := Elite._any(r, &"elite")
	var content: Dictionary = node.content.duplicate(true)
	content.erase(EliteOrigin.KEY)
	if origin != &"":
		content[EliteOrigin.KEY] = String(origin)
	r.travel.start_at(node.id)
	r.events.pending_battle = {"node": node.id, "type": "elite", "content": content, "kind": "node"}
	r.events.smite_pending_battle()
	S.settle(f)


static func run_named(t: TestCase) -> void:
	t.begin("NOTE-04 · 叫得出名字的：没来头的不算，同一种只记一次、跨几局也是；三种才办成，败退也留着")
	var f := _camp()
	for row: Array in [[&"", 0], [EliteOrigin.HASTY, 1], [EliteOrigin.HASTY, 1], [EliteOrigin.LADEN, 2], [EliteOrigin.HASTY, 2], [EliteOrigin.PADDED, 3]]:
		var r := C1._run(f, &"free_mode", 5)
		_beat(f, row[0])
		t.eq([CommissionModule.of(r).progress(NAMED, 0), _reloaded(r).progress(NAMED, 0)], [row[1], row[1]], "打赢「%s」：局内和读档后" % row[0])
		_quit(f)
		f.meta.commissions = CommissionBook.from_dict(f.meta.commissions.to_dict())
		t.eq(C1._state(f, NAMED)[1], row[1], "并进局外")
	C1._claimed(t, f, NAMED, &"hunters", 60)
	S.cleanup(C1.SLOT)


static func run_bells(t: TestCase) -> void:
	t.begin("NOTE-04 · 同时响：一场里三次才算，两场凑的不算，对面的不算；打输也算；读档不重记")
	var f := _camp()
	var r := C1._run(f, &"free_mode", 5)
	var mod := CommissionModule.of(r)
	var db := U1._db()
	var band := H._kit(db, [[&"bone_flute", Vector2i(0, 0)], [&"hand_bell", Vector2i(1, 0)]])
	var wall := H._kit(db, [[&"bandage", Vector2i(0, 0)]])
	var two := U1._fight(band, wall, 9.0)
	var many := U1._fight(band, wall, 20.0)
	t.eq(Instruments.pairs(two, 0), 2, "骨笛 2 秒、手铃 4 秒：九秒合上两次")
	t.check(Instruments.pairs(many, 0) >= 3, "二十秒不止三次")
	mod.on_rings(two)
	mod.on_rings(two)
	mod.on_rings(U1._fight(wall, band, 20.0))
	t.eq(mod.progress(BELLS, 0), 0, "两场各两次、对面的都不算")
	r.events.battle_finished.emit(r.current_node(), many, false)
	r.events.battle_finished.emit(r.current_node(), many, false)
	t.eq([mod.progress(BELLS, 0), _reloaded(r).progress(BELLS, 0)], [1, 1], "够三次就记，只记一次")
	_quit(f)
	C1._claimed(t, f, BELLS, &"society", 60)
	S.cleanup(C1.SLOT)


## 打赢首领、带着这张委托，停在问搬不搬大件那一屏
static func _won(t: TestCase) -> GameFlow:
	var f := Trophy._won(t, Trophy._content())
	f.meta.commissions.entries[String(HEAVY)] = {"state": CommissionBook.TAKEN, "stage": 0, "progress": 0, "keys": [], "times": 0, "pick": "", "seq": 0}
	Commissions.active = f.meta.commissions
	CommissionModule.of(f.run).track([{"id": String(HEAVY), "stage": 0}])
	return f


static func run_heavy(t: TestCase) -> void:
	t.begin("NOTE-04 · 抬回来再说：搬着撤离算，先送回营再接着走也算；没搬走、搬着倒下不算")
	for how: String in ["搬着撤离", "搬着倒下", "没搬", "先送回营"]:
		var f := _won(t)
		if how.begins_with("搬着"):
			t.check(Trophy._pick_up(f) and f.haul_trophy(), "搬上")
		else:
			f.leave_trophy()
		match how:
			"搬着撤离":
				f.run.force_extract()
				f._flush()
			"搬着倒下":
				_quit(f)
			"没搬":
				t.check(f.link_home(), "回营")
			"先送回营":
				t.check((f.run.cart as HomeBed).toggle_big(), "放上")
				t.eq(f.take_link(f.link_targets()[0]), "", "接着走")
		var good := how in ["搬着撤离", "先送回营"]
		t.eq(f.meta.commissions.state_of(HEAVY), CommissionBook.READY if good else CommissionBook.TAKEN, how)
		if good:
			C1._claimed(t, f, HEAVY, &"legion", 60)
		S.cleanup(Link.PREFIX)


static func run_none(t: TestCase) -> void:
	t.begin("NOTE-04 · 一张都没接：同样的事做一遍，什么都不记")
	var f := _camp(false)
	f.next_night = true
	var r := C1._run(f, &"free_mode", 5)
	var mod := CommissionModule.of(r)
	_beat(f, EliteOrigin.HASTY)
	mod.on_rings(BattleResult.new())
	C1._give(r, &"moth_dust")
	t.check(C1._leave(f), "撤离")
	t.eq(mod.rows, [] as Array[Dictionary], "没有记账")
	S.cleanup(C1.SLOT)
