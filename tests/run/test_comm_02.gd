## COMM-02：林海的三张委托（留一截根、每块空地画一笔、有人还住在那儿）各从接下、推进到领取走一遍，别的图不推进；
## 四项成就（林子深处、斩草除根、由它长、满座）各触发一次、只记一次，差一点的不算
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const C1 := preload("res://tests/run/test_comm_01.gd")
const WOOD := &"tangled_wood"
const ROOT := &"society_root_sample"
const GLADES := &"cartographers_glades"
const THERE := &"greylamp_still_there"
const ALL: Array[StringName] = [ROOT, GLADES, THERE]


static func _camp(open: Array = [WOOD, &"frozen_ford"]) -> GameFlow:
	var f := C1._camp(open)
	for id in ALL:
		f.meta.commissions.entries.erase(String(id))
	f.sync_commissions()
	return f


static func _state(f: GameFlow, id: StringName) -> String:
	return f.meta.commissions.state_of(id)


## 这一局里走到 [param id]（真走进点的那一下，不管路上）
static func _visit(r: RunState, id: int) -> void:
	CommissionModule.of(r).on_visit(r.map.get_node(id))


static func _of_type(r: RunState, type: StringName) -> int:
	for id in r.map.node_ids():
		if NodeEvents.effective_type(r.map.get_node(id)) == type:
			return id
	return -1


static func run_defs(t: TestCase) -> void:
	t.begin("COMM-02 · 三张委托自动接上；林海没开放时写明先打通冰封渡口；引文不超过 40 字、中英文都有；报酬照卡")
	t.eq(Commissions.validate_all(Commissions.defs(), Commissions.factions()), [] as Array[String], "前置都对得上")
	var f := _camp([])
	var pay := {ROOT: [60, {}], GLADES: [60, {}], THERE: [40, {"bandage": 2}]}
	for id in ALL:
		var d := Commissions.def(id)
		t.eq(_state(f, id), CommissionBook.TAKEN, "%s 接上" % id)
		t.eq(f.commission_locked(d).map(func(c: ChapterDef) -> StringName: return c.id), [WOOD, &"frozen_ford"], "%s：先打通渡口" % id)
		t.check(d.quote.length() <= 40 and d.quote != "" and d.quotes.get("en", "") != "" and d.stages[0].texts.get("en", "") != "", "%s 引文和步骤" % id)
		t.eq([d.funds, d.items, d.reputation], pay[id] + [5], "%s 报酬" % id)
	S.cleanup(C1.SLOT)


static func run_root_sample(t: TestCase) -> void:
	t.begin("COMM-02 · 留一截根：带回两块记两块，再带一块办成；别的图带回来的不算")
	var f := _camp()
	for step in [[&"frozen_ford", 3, CommissionBook.TAKEN, 0], [WOOD, 2, CommissionBook.TAKEN, 2], [WOOD, 1, CommissionBook.READY, 2]]:
		var r := C1._run(f, step[0], 5)
		t.not_null(r, "开得了局")
		if r == null:
			return
		for _i in int(step[1]):
			C1._give(r, &"root_knot")
		t.check(C1._leave(f), "撤离")
		t.eq(_state(f, ROOT), step[2], "%s 带回 %d 块之后" % [step[0], step[1]])
		if step[2] == CommissionBook.TAKEN:
			t.eq(C1._state(f, ROOT)[1], step[3], "记到几块")
	var funds := f.meta.funds
	t.check(bool(f.claim_commission(ROOT).get("ok", false)), "领取")
	t.eq(f.meta.funds - funds, 60, "60 金")
	S.cleanup(C1.SLOT)


static func run_glades(t: TestCase) -> void:
	t.begin("COMM-02 · 每块空地画一笔：同一块只算一次；三块撤离清零；四块撤离办成；渡口不算")
	var f := _camp()
	for want in [3, 4]:
		var r := C1._run(f, WOOD, 5)
		var mod := CommissionModule.of(r)
		var first := {}
		for id in r.map.node_ids():
			var g := mod.glade_of(r.map.get_node(id))
			if not first.has(g):
				first[g] = id
		var rows := first.keys().filter(func(g: int) -> bool: return g >= 0)
		t.check(rows.size() >= 4, "图上有四块以上的空地")
		for i in want:
			_visit(r, first[rows[i]])
			_visit(r, first[rows[i]])
		t.eq(mod.progress_here(GLADES, 0), want, "走过 %d 块" % want)
		t.check(C1._leave(f), "撤离")
		t.eq(C1._state(f, GLADES)[0], CommissionBook.READY if want == 4 else CommissionBook.TAKEN, "%d 块之后" % want)
		if want == 3:
			t.eq(C1._state(f, GLADES)[1], 0, "没凑够不往下一局带")
	t.check(bool(f.claim_commission(GLADES).get("ok", false)), "领取")
	var ford := C1._run(f, &"frozen_ford", 5)
	t.eq(CommissionModule.of(ford).glade_of(ford.map.get_node(ford.map.entry_ids[0])), -1, "渡口没有空地")
	S.cleanup(C1.SLOT)


static func run_still_there(t: TestCase) -> void:
	t.begin("COMM-02 · 有人还住在那儿：休息点才能留、没口粮没键、只拿走一份、当场成立；领 40 金和两卷纱布")
	var f := _camp()
	var r := C1._run(f, WOOD, 5)
	var mod := CommissionModule.of(r)
	for i in r.board.items().duplicate():
		if (i as ItemInstance).def.id == &"ration":
			r.board.remove((i as ItemInstance).uid)
	var rest := _of_type(r, &"rest")
	r.travel.start_at(rest)
	t.is_null(mod.leave_ready(), "没带口粮")
	for _i in 2:
		r.storage.insert(ItemInstance.create(r.items.get_def(&"ration")), -1)
	r.travel.start_at(_of_type(r, &"battle"))
	t.is_null(mod.leave_ready(), "不在休息点")
	r.travel.start_at(rest)
	t.not_null(mod.leave_ready(), "站在休息点、有口粮")
	t.check(f.leave_commission_item() != "", "留下")
	var left := (r.board.items() + r.storage.items()).filter(func(i: ItemInstance) -> bool: return i.def.id == &"ration").size()
	t.eq(left, 1, "只拿走一份")
	t.eq(f.leave_commission_item(), "", "办完了没有第二次")
	t.check(C1._leave(f), "撤离")
	t.eq(_state(f, THERE), CommissionBook.READY, "办成")
	var funds := f.meta.funds
	var got := f.claim_commission(THERE)
	t.check(bool(got.get("ok", false)), "领取")
	t.eq(f.meta.funds - funds, 40, "40 金")
	t.eq(int((got.get("got", {}) as Dictionary).get("items", 0)), 2, "两卷纱布")
	S.cleanup(C1.SLOT)


static func _achieved(f: GameFlow, id: StringName) -> bool:
	return f.meta.has_achievement(id)


## 一片 [param n] 格的根须：背包格子里从左上开始一格挨一格
static func _grow(r: RunState, n: int) -> Vector2i:
	r.board.remove_roots(r.board.root_cells())
	var at := Vector2i(-1, -1)
	var todo: Array[Vector2i] = []
	for y in r.board.size.y:
		for x in r.board.size.x:
			var c := Vector2i(x, y)
			if todo.is_empty() and r.board.bag_at(c) != GridInventory.EMPTY_UID and r.board.cell_uid(c) == GridInventory.EMPTY_UID:
				todo.append(c)
	var i := 0
	while i < todo.size() and i < n:
		var c := todo[i]
		r.board.add_root(c)
		at = c
		for d in RootModule.DIRS:
			var p := c + d
			if not todo.has(p) and r.board.bag_at(p) != GridInventory.EMPTY_UID and r.board.cell_uid(p) == GridInventory.EMPTY_UID:
				todo.append(p)
		i += 1
	return at if r.board.root_cells().size() == n else Vector2i(-1, -1)


static func run_roots(t: TestCase) -> void:
	t.begin("COMM-02 · 斩草除根：6 格不算、7 格算；由它长：拔过就不算，撤离时自动换掉的不算拔；渡口不算")
	for row in [["pull", 6, false, false], ["pull", 7, true, false], ["all", 7, true, false], ["none", 5, false, true]]:
		var f := _camp()
		f.achievement_defs = GameFlow.load_achievements()
		var r := C1._run(f, WOOD, 5)
		for inst in r.board.items().duplicate():
			if not (inst as ItemInstance).def.is_bag:
				r.board.remove((inst as ItemInstance).uid)
		var at := _grow(r, row[1])
		t.check(at.x >= 0, "【构造】长出一片 %d 格" % row[1])
		var roots := RootModule.of(r)
		if row[0] == "pull":
			r.travel.start_at(_of_type(r, &"rest"))
			t.check(bool(roots.pull(at)["ok"]), "拔")
		elif row[0] == "all":
			r.travel.start_at(_of_type(r, &"rest"))
			t.check(bool(roots.pull_all()["ok"]), "拔光")
		t.check(C1._leave(f), "撤离")
		t.eq([_achieved(f, &"root_and_branch"), _achieved(f, &"let_it_grow")], [row[2], row[3]], "%s %d 格" % [row[0], row[1]])
		if row[3]:
			t.check(f.check_achievements().is_empty(), "只记一次")
	var g := _camp()
	g.achievement_defs = GameFlow.load_achievements()
	C1._run(g, &"frozen_ford", 5)
	t.check(C1._leave(g), "渡口撤离")
	t.check(not _achieved(g, &"let_it_grow"), "渡口不长根须，不算")
	S.cleanup(C1.SLOT)


static func run_heart(t: TestCase) -> void:
	t.begin("COMM-02 · 林子深处：林海核心打赢算；老存档已经首胜的补发，只记一次")
	var f := _camp()
	f.achievement_defs = GameFlow.load_achievements()
	f.chapters = GameFlow.load_chapters()
	f.check_achievements()
	t.check(not _achieved(f, &"wood_heart"), "没打过")
	f.meta.core_clears.append(WOOD)     # 【构造】老存档：首胜记录里有林海
	t.check(f.check_achievements().any(func(d: AchievementDef) -> bool: return d.id == &"wood_heart"), "补发")
	t.check(f.check_achievements().is_empty(), "只记一次")
	var g := _camp()
	g.achievement_defs = GameFlow.load_achievements()
	g.chapters = GameFlow.load_chapters()
	var r := C1._run(g, WOOD, 5)
	Feats.on_won(r, {"type": "core", "content": {"enemy": "hive_bear"}}, 0)
	r.boss_cleared = true
	var res := RunResult.new()
	res.chapter_id = WOOD
	res.feats = Feats.of_run(r, false)
	Feats.absorb(g.meta, res)
	g.check_achievements()
	t.check(_achieved(g, &"wood_heart"), "这一局打赢的")
	S.cleanup(C1.SLOT)


static func run_full_house(t: TestCase) -> void:
	t.begin("COMM-02 · 满座：柜里的不算；第十座上台当场算")
	var f := _camp()
	f.achievement_defs = GameFlow.load_achievements()
	for i in 10:
		f.meta.gallery.make({"run": "r%d" % i, "kind": "item", "ref": "knife", "names": {"zh": "小刀"}, "cells": [[0, 0]]})
	t.eq(f.meta.gallery.statues.size(), 10, "十座")
	t.eq(f.shelve_statue(int(f.meta.gallery.statues[0]["id"])), "", "收一座进柜")
	t.check(not _achieved(f, &"full_house"), "台上九座：不算")
	t.eq(f.put_statue(int(f.meta.gallery.statues[0]["id"])), "", "摆回去")
	t.check(_achieved(f, &"full_house"), "十座：当场算")
	S.cleanup(C1.SLOT)
