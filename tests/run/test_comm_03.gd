## COMM-03：船骸的三张委托（到港、歪着画的图、还亮着的舷灯）各从接下、推进到领取走一遍，别的图不推进；
## 三项成就（弃船、站得稳、顺水推舟）各触发一次、只记一次，放平时打赢不算。「货物齐全」等 HIDDEN-07
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const C1 := preload("res://tests/run/test_comm_01.gd")
const C2 := preload("res://tests/run/test_comm_02.gd")
const HULK := &"stranded_hulk"
const PORT := &"legion_make_port"
const CHART := &"cartographers_tilted_chart"
const LAMP := &"greylamp_ships_lamp"
const ALL: Array[StringName] = [PORT, CHART, LAMP]
const LEFT := 0
const FLAT := 4
const RIGHT := 8


static func _camp(open: Array = [HULK, &"tangled_wood"]) -> GameFlow:
	var f := C1._camp(open)
	for id in ALL:
		f.meta.commissions.entries.erase(String(id))
	f.sync_commissions()
	return f


static func _side(r: RunState, side: int) -> int:
	for id: int in r.map.node_ids():
		if int(r.map.get_node(id).layout.get("side", 9)) == side:
			return id
	return -1


static func run_defs(t: TestCase) -> void:
	t.begin("COMM-03 · 三张委托自动接上；引文不超过 40 字、中英文都有；报酬照卡")
	t.eq(Commissions.validate_all(Commissions.defs(), Commissions.factions()), [] as Array[String], "前置都对得上")
	var f := _camp([])
	var pay := {PORT: [60, {}], CHART: [60, {}], LAMP: [40, {"bandage": 2}]}
	for id in ALL:
		var d := Commissions.def(id)
		t.eq(f.meta.commissions.state_of(id), CommissionBook.TAKEN, "%s 接上" % id)
		t.eq(f.commission_locked(d).map(func(c: ChapterDef) -> StringName: return c.id), [HULK, &"tangled_wood"], "%s：先打通林海" % id)
		t.check(d.quote.length() <= 40 and d.quote != "" and d.quotes.get("en", "") != "" and d.stages[0].texts.get("en", "") != "", "%s 引文和步骤" % id)
		t.eq([d.funds, d.items, d.reputation], pay[id] + [5], "%s 报酬" % id)
	S.cleanup(C1.SLOT)


static func run_port(t: TestCase) -> void:
	t.begin("COMM-03 · 到港：带回三枚记三枚，再带一枚办成；别的图带回来的不算")
	var f := _camp()
	for step in [[&"tangled_wood", 4, CommissionBook.TAKEN, 0], [HULK, 3, CommissionBook.TAKEN, 3], [HULK, 1, CommissionBook.READY, 3]]:
		var r := C1._run(f, step[0], 5)
		t.not_null(r, "开得了局")
		if r == null:
			return
		for _i in int(step[1]):
			C1._give(r, &"ship_nail")
		t.check(C1._leave(f), "撤离")
		t.eq(C1._state(f, PORT)[0], step[2], "%s 带回 %d 枚之后" % [step[0], step[1]])
		if step[2] == CommissionBook.TAKEN:
			t.eq(C1._state(f, PORT)[1], step[3], "记到几枚")
	var funds := f.meta.funds
	t.check(bool(f.claim_commission(PORT).get("ok", false)), "领取")
	t.eq(f.meta.funds - funds, 60, "60 金")
	S.cleanup(C1.SLOT)


static func run_chart(t: TestCase) -> void:
	t.begin("COMM-03 · 歪着画的图：左倾、右倾各站一次低舷；放平、船中、高舷不算；只站一边撤离清零")
	var f := _camp()
	for both in [false, true]:
		var r := C1._run(f, HULK, 5)
		var mod := CommissionModule.of(r)
		var here := func(total: int, side: int) -> int:
			r.travel.clock.total = total
			mod.on_visit(r.map.get_node(_side(r, side)))
			return mod.progress_here(CHART, 0)
		t.eq([here.call(FLAT, -1), here.call(LEFT, 0), here.call(LEFT, 1), here.call(RIGHT, -1)], [0, 0, 0, 0], "放平、船中、高舷")
		t.eq([here.call(LEFT, -1), here.call(LEFT + 1, -1)], [1, 1], "左倾站左舷，同一边只记一次")
		if both:
			t.eq(here.call(RIGHT, 1), 2, "右倾站右舷")
		r.travel.clock.total = LEFT     # 右倾时够不着绳梯，放回来再撤离
		t.check(C1._leave(f), "撤离")
		t.eq(C1._state(f, CHART)[0], CommissionBook.READY if both else CommissionBook.TAKEN, "两边都站过才办成")
		if not both:
			t.eq(C1._state(f, CHART)[1], 0, "只站一边不往下一局带")
	t.check(bool(f.claim_commission(CHART).get("ok", false)), "领取")
	S.cleanup(C1.SLOT)


static func run_walk(t: TestCase) -> void:
	t.begin("COMM-03 · 歪着画的图：真走过去，按走到那一刻船歪哪边算")
	var f := _camp()
	var r := C1._run(f, HULK, 5)
	var mod := CommissionModule.of(r)
	for id: int in r.map.node_ids():
		for to: int in r.map.neighbors(id):
			if int(r.map.get_node(to).layout.get("side", 9)) != 1 or int(r.map.get_node(id).layout.get("side", 9)) != 0:
				continue
			r.travel.start_at(id)
			r.travel.clock.total = RIGHT - 1     # 走一步到右倾
			t.check(r.step_to(to), "走一步")
			t.eq([HullModule.of(r).low(), mod.progress_here(CHART, 0)], [BoardSlide.RIGHT, 1], "到了就记")
			S.cleanup(C1.SLOT)
			return
	t.check(false, "图上找不到从船中走到右舷的一步")


static func run_lamp(t: TestCase) -> void:
	t.begin("COMM-03 · 还亮着的舷灯：在船骸的休息点留下一份麦酒；领 40 金和两卷纱布；别的图没有这个键")
	var f := _camp()
	var other := C1._run(f, &"tangled_wood", 5)
	other.storage.insert(ItemInstance.create(other.items.get_def(&"ale")), -1)
	other.travel.start_at(C2._of_type(other, &"rest"))
	t.is_null(CommissionModule.of(other).leave_ready(), "林海的休息点不算")
	t.check(C1._leave(f), "撤离")
	var r := C1._run(f, HULK, 5)
	var mod := CommissionModule.of(r)
	r.storage.insert(ItemInstance.create(r.items.get_def(&"ale")), -1)
	r.travel.start_at(C2._of_type(r, &"battle"))
	t.is_null(mod.leave_ready(), "不在休息点")
	r.travel.start_at(C2._of_type(r, &"rest"))
	t.check(f.leave_commission_item() != "", "留下")
	t.check(C1._leave(f), "撤离")
	t.eq(f.meta.commissions.state_of(LAMP), CommissionBook.READY, "办成")
	var funds := f.meta.funds
	var got := f.claim_commission(LAMP)
	t.eq([f.meta.funds - funds, int((got.get("got", {}) as Dictionary).get("items", 0))], [40, 2], "40 金、两卷纱布")
	S.cleanup(C1.SLOT)


## 船骸里真打一场：系缆棒摆在第 [param x] 列、行动钟 [param total]，人加厚血保证打赢。返回这一局会算上的事
static func _did(f: GameFlow, total: int, x: int, type: StringName, extra: Array = []) -> Dictionary:
	var r := C1._run(f, HULK, 5)
	r.travel.clock.total = total
	r.board.clear()
	for at in [Vector2i(0, 0), Vector2i(3, 0)]:
		r.board.place(ItemInstance.create(r.items.get_def(&"bag_leather")), at, 0)
	r.board.place(ItemInstance.create(r.items.get_def(&"belaying_pin")), Vector2i(x, 0), 0)
	for row in extra:
		r.board.place(ItemInstance.create(r.items.get_def(row[0])), row[1], 0)
	var compile := r._compile_player.bind(false, true)
	r.hooks.register(&"battle_player_spec", func() -> CombatantSpec:
		var spec: CombatantSpec = compile.call()
		spec.max_hp *= 50
		return spec)
	var node := r.map.get_node(C2._of_type(r, &"battle"))
	r.events._fight(node, type, node.content, null, 0)
	var out: Dictionary = Feats.of_run(r, false).get("did", {}).duplicate()
	out["won"] = int(r.tally.get("battles_won", 0))
	return out


static func run_feats(t: TestCase) -> void:
	t.begin("COMM-03 · 站得稳：歪着打赢首领、一件没滑才算；顺水推舟：滑过 2 格的系缆棒打出最后一击")
	var rows := [
		[LEFT, 0, &"core", [], {"steady_deck": 1, "won": 1}, "左倾，已经贴着低边"],
		[FLAT, 0, &"core", [], {"won": 1}, "放平时打赢不算"],
		[LEFT, 0, &"battle", [], {"won": 1}, "普通敌人不算"],
		[LEFT, 0, &"core", [[&"salve", Vector2i(3, 1)]], {"won": 1}, "别的东西滑了"],
		[LEFT, 3, &"core", [[&"tarred_rope", Vector2i(4, 0)]], {"steady_deck": 1, "won": 1}, "油缆拴住了"],
		[LEFT, 1, &"battle", [], {"pin_finish": 1, "won": 1}, "滑 1 格"],
		[LEFT, 2, &"battle", [], {"pin_finish": 2, "won": 1}, "滑 2 格"],
		[RIGHT, 2, &"battle", [], {"pin_finish": 2, "won": 1}, "右倾滑 2 格"],
	]
	for row in rows:
		var f := _camp()
		var got := _did(f, row[0], row[1], row[2], row[3])
		got.erase("light_elite")
		t.eq(got, row[4], row[5])
	S.cleanup(C1.SLOT)


static func run_achieve(t: TestCase) -> void:
	t.begin("COMM-03 · 三项成就：条件够了各触发一次、只记一次；滑 1 格不够")
	for row in [[{"steady_deck": 1}, false, [&"steady_footing"]], [{"pin_finish": 1}, false, []], [{"pin_finish": 2}, false, [&"go_with_the_list"]], [{}, true, [&"abandon_ship"]]]:
		var f := _camp()
		f.achievement_defs = GameFlow.load_achievements()
		f.chapters = GameFlow.load_chapters()
		f.check_achievements()
		var res := RunResult.new()
		res.chapter_id = HULK
		res.feats = {"did": row[0]}
		if row[1]:
			res.feats["core"] = ["cave_bear"]
		Feats.absorb(f.meta, res)
		f.check_achievements()
		var mine: Array = [&"abandon_ship", &"steady_footing", &"go_with_the_list"].filter(func(id: StringName) -> bool: return f.meta.has_achievement(id))
		t.eq(mine, row[2], str(row[0]))
		t.check(f.check_achievements().is_empty(), "只记一次")
	S.cleanup(C1.SLOT)


static func run_card(t: TestCase) -> void:
	t.begin("COMM-03 · 委托卡的报酬写明给几卷纱布；不给东西的没有这一项")
	var f := _camp()
	var p: Control = load("res://ui/game/commission_panel.gd").new()
	p.setup(f)
	var want := UiText.t("gift.item") % [Names.of(f.items.get_def(&"bandage")), 2]
	for id in ALL:
		var card: Control = p._card(Commissions.def(id))
		var said := card.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == want)
		t.eq(said, id == LAMP, "%s" % id)
		card.free()
	p.free()
	S.cleanup(C1.SLOT)
