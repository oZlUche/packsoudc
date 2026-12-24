## COMM-01：新地图的委托（设计稿 docs/plans/2026-12-23-new-map-goals.md「五条委托」）——
## 山顶的名字、矿井欠的货、雷留下的东西、灶别熄、三张图三颗头：各从接下、推进到领取走一遍；战败不计；读档不丢进度；
## 地图没开放时看得到、写明先打通哪张图；【前往】去出征页，那张图先挑好
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const Elite := preload("res://tests/enemies/test_elite_01.gd")
const Trio := preload("res://tests/enemies/test_map03_ridge_enemies.gd")
const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const SLOT := "comm_01"
const SUMMIT := &"cartographers_ridge"
const HAUL := &"legion_mine_haul"
const SETTLE := &"legion_mine_settle"
const SAMPLE := &"society_storm_sample"
const RECORD := &"society_storm_record"
const STOVE := &"greylamp_ford_stove"
const HEADS := &"legion_deep_bosses"
const MAPS: Array[StringName] = [&"thunder_ridge", &"sunken_mine", &"frozen_ford"]
const ALL: Array[StringName] = [SUMMIT, HAUL, SETTLE, SAMPLE, RECORD, STOVE, HEADS]


## 几方都到了、前面的剧情都办成，新图的委托自动接上
static func _ready_book(book: CommissionBook) -> void:
	for d in Commissions.defs():
		if not ALL.has(d.id) and Commissions.is_story(d):
			book.entries[String(d.id)] = {"state": CommissionBook.DONE, "stage": 0, "progress": 0, "keys": [], "times": 1, "pick": "", "seq": 0}
	for fid in ["legion", "society", "greylamp", "cartographers"]:
		book.rep[fid] = 25
	book.arrived["cartographers"] = 1


static func _camp(open: Array = MAPS) -> GameFlow:
	S.cleanup(SLOT)
	var f := Elite._flow(Base._content(), &"free_mode", SLOT)
	for m: StringName in open:
		f.meta.grant_unlock(StringName("main:" + String(m)))
	_ready_book(f.meta.commissions)
	f.sync_commissions()
	return f


static func _run(f: GameFlow, chapter: StringName, run_seed: int, entry := 0) -> RunState:
	f.result = null
	f._settled = false
	var r := Elite._begin(f, chapter, run_seed, entry)
	if r != null:
		r.player_baseline = CombatantBaseline.with_hp(10000.0)     # 只看记账，不让人先倒下
		r.hunters = null
		S.activate(r, &"war_pack")
		S.activate(r, &"steel_broadsword")
	return r


static func _give(r: RunState, id: StringName) -> void:
	r.board.try_add(ItemInstance.create(r.items.get_def(id)), true)


## 站到一处开着的免费撤离点上撤离
static func _leave(f: GameFlow) -> bool:
	var r := f.run
	for n in r.map.node_ids():
		var node := r.map.get_node(n)
		if node.type == &"extract" and PaidExtracts.fee_of(node) == 0:
			r.travel.start_at(n)
			if f.extract():
				S.settle(f)
				f.meta.store_all()     # 结算屏的【一键置入】
				return f.result != null and f.result.is_extracted()
	return false


static func _state(f: GameFlow, id: StringName) -> Array:
	return [f.meta.commissions.state_of(id), int(f.meta.commissions.entry(id).get("progress", 0))]


## 在这一局的核心点打赢 / 打输首领
static func _core(f: GameFlow, win: bool) -> bool:
	var r := f.run
	var node := Elite._any(r, &"core")
	if node.type != &"core":
		return false
	if not win:
		r.player_baseline = CombatantBaseline.with_hp(1.0)
	r.travel.start_at(node.id)
	r.events.pending_battle = {"node": node.id, "type": "core", "content": node.content, "kind": "node"}
	var won := [false]
	r.events.battle_finished.connect(func(_n: MapNode, _res: BattleResult, ok: bool) -> void: won[0] = ok, CONNECT_ONE_SHOT)
	r.events.start_pending_battle()
	S.settle(f)
	return bool(won[0])


## 一步步往上走到 [param goal]（山径只能往上，[method S.walk_to] 按倒着的距离找不到路）
static func _climb(f: GameFlow, goal: int) -> bool:
	var r := f.run
	for _i in 30:
		var best := -1
		var near := 999
		for n in r.travel.available_moves():
			var far := int(MapNavigator.distance_map(r.map, n).get(goal, 999))
			if far < near:
				near = far
				best = n
		if best < 0 or not f.step_to(best):
			return false
		if r.travel.current_id == goal:
			return true
		S.settle(f)
		if r.is_over():
			return false
	return false


static func run_defs(t: TestCase) -> void:
	t.begin("COMM-01 · 前置齐、步骤对；没到声望不露，到了自动接上，图没开放也接")
	t.eq(Commissions.validate_all(Commissions.defs(), Commissions.factions()), [] as Array[String], "前置、节点都对得上")
	var f := _camp([])
	for id in [SUMMIT, HAUL, SAMPLE, STOVE, HEADS]:
		t.eq(f.meta.commissions.state_of(id), CommissionBook.TAKEN, "%s 自动接上" % id)
	for id in [SETTLE, RECORD]:
		t.eq(f.meta.commissions.state_of(id), "", "%s 等前一份办成" % id)
	f.meta.commissions.entries.erase(String(SUMMIT))
	f.meta.commissions.rep["cartographers"] = 0
	t.eq(Commissions.why_not(f.meta.commissions, Commissions.def(SUMMIT)), Commissions.WHY_REP, "声望不够接不了")


static func run_locked(t: TestCase) -> void:
	t.begin("COMM-01 · 图没开放：写明先打通哪一张；开着的图能去；三张图里挑还没办的那张")
	var f := _camp([])
	var said := func(id: StringName) -> Array: return f.commission_locked(Commissions.def(id)).map(func(c: ChapterDef) -> String: return c.display_name)
	t.eq(said.call(SUMMIT), ["雷鸣山径", "机关沙漏"], "山径")
	t.eq(said.call(HAUL), ["沉根矿井", "雷鸣山径"], "矿井")
	t.eq(said.call(STOVE), ["冰封渡口", "沉根矿井"], "渡口")
	t.eq(said.call(SAMPLE), [], "没指定图的不写")
	t.is_null(f.commission_map(Commissions.def(HEADS)), "一张都没开：没处去")
	var g := _camp([&"thunder_ridge", &"sunken_mine"])
	t.eq(g.commission_locked(Commissions.def(HEADS)).map(func(c: ChapterDef) -> String: return String(c.id)), ["frozen_ford", "sunken_mine"], "三颗头：只差渡口")
	t.eq(g.commission_map(Commissions.def(HEADS)).id, &"thunder_ridge", "先去山径")
	S.cleanup(SLOT)


static func run_summit(t: TestCase) -> void:
	t.begin("COMM-01 · 山顶的名字：一步步走到最上一层；战败不计；撤离后点【完成】领取")
	var f := _camp()
	var top := func(r: RunState) -> int:
		for n in r.map.node_ids():
			if CommissionModule.of(r).is_top(r.map.get_node(n)):
				return n
		return -1
	var walked := false
	for run_seed in range(1, 30):
		var r := _run(f, &"thunder_ridge", run_seed, 1)
		var goal: int = top.call(r) if r != null else -1
		t.check(goal >= 0, "种子 %d 有最上一层" % run_seed)
		if goal < 0 or not _climb(f, goal):
			continue
		walked = true
		t.eq(CommissionModule.of(r).progress(SUMMIT, 0), 1, "种子 %d 走到最上一层，记了一次" % run_seed)
		r.fail(&"time_out")
		f._settle_run()
		break
	t.check(walked, "真走上去过")
	t.eq(_state(f, SUMMIT), [CommissionBook.TAKEN, 0], "战败不计")
	var r2 := _run(f, &"thunder_ridge", 3)
	r2.travel.start_at(r2.map.entry_ids[0])
	CommissionModule.of(r2).on_visit(r2.map.get_node(r2.map.entry_ids[0]))
	t.eq(CommissionModule.of(r2).progress(SUMMIT, 0), 0, "山脚不算")
	CommissionModule.of(r2).on_visit(r2.map.get_node(top.call(r2)))
	t.check(_leave(f), "撤离")
	_claimed(t, f, SUMMIT, &"cartographers", 60)
	S.cleanup(SLOT)


static func _claimed(t: TestCase, f: GameFlow, id: StringName, faction: StringName, funds: int) -> void:
	t.check(Commissions.is_ready(f.meta.commissions, id), "%s 办成了，等点【完成】" % id)
	var had := [f.meta.funds, f.meta.commissions.rep_of(faction)]
	f.claim_commission(id)
	t.eq([f.meta.funds - int(had[0]), f.meta.commissions.rep_of(faction) - int(had[1])], [funds, 5], "%s 领到 %d 金、5 点声望" % [id, funds])


static func run_samples(t: TestCase) -> void:
	t.begin("COMM-01 · 矿井欠的货、雷留下的东西：带出够数才办成，领取后接着交货；战败不计，别的图带出的矿不算")
	var f := _camp()
	var r := _run(f, &"sunken_mine", 5)
	_give(r, &"iron_ore")
	_give(r, &"struck_timber")
	r.fail(&"time_out")
	f._settle_run()
	t.eq([_state(f, HAUL), _state(f, SAMPLE)], [[CommissionBook.TAKEN, 0], [CommissionBook.TAKEN, 0]], "战败不计")
	r = _run(f, &"thunder_ridge", 5)
	for id: StringName in [&"iron_ore", &"iron_ore", &"iron_ore", &"struck_timber"]:
		_give(r, id)
	t.check(_leave(f), "从山径撤离")
	t.eq(_state(f, HAUL), [CommissionBook.TAKEN, 0], "山径带出的矿不算矿井欠的")
	_claimed(t, f, SAMPLE, &"society", 15)
	t.eq(f.meta.commissions.state_of(RECORD), CommissionBook.TAKEN, "接着是交货那份")
	r = _run(f, &"sunken_mine", 5)
	_give(r, &"iron_ore")
	_give(r, &"rootsilver_ore")
	t.check(_leave(f), "从矿井撤离")
	t.eq(_state(f, HAUL), [CommissionBook.TAKEN, 2], "带出两块")
	f.save()
	t.eq(CommissionBook.from_dict(f.meta.commissions.to_dict()).entry(HAUL)["progress"], 2, "存读不丢")
	r = _run(f, &"sunken_mine", 6)
	_give(r, &"rootsilver_ore")
	t.check(_leave(f), "再从矿井撤离")
	_claimed(t, f, HAUL, &"legion", 15)
	for pair: Array in [[SETTLE, &"legion", 60], [RECORD, &"society", 40]]:
		var d := Commissions.def(pair[0])
		var had := [f.meta.funds, f.meta.commissions.rep_of(pair[1])]
		var fits := Commissions.hand_in_choices(f.meta, d, 0)
		t.check(fits.all(func(i: ItemInstance) -> bool: return i.def.id in [&"iron_ore", &"rootsilver_ore", &"struck_timber"]) and fits.size() >= d.stages[0].count, "%s 仓库里有得交" % d.id)
		t.check(bool(f.report_commission(d.id)["done"]), "%s 交够直接结案" % d.id)
		t.eq([f.meta.funds - int(had[0]), f.meta.commissions.rep_of(pair[1]) - int(had[1])], [pair[2], 5], "%s 的酬金" % d.id)
	S.cleanup(SLOT)


static func _light(t: TestCase, f: GameFlow) -> void:
	_give(f.run, &"wool_cloth")
	var cloth: ItemInstance = f.run.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"wool_cloth")[0]
	ChillModule.of(f.run).level = 3
	t.check(f.open_fire(), "打开火堆")
	f.run.board.remove(cloth.uid)
	t.check(ChillModule.of(f.run).pit.try_add(cloth) and f.ignite_fire(), "点着了")
	f.close_fire()
	S.settle(f)


static func run_stove(t: TestCase) -> void:
	t.begin("COMM-01 · 灶别熄：渡口点一次火再撤离才算；点了火战败不计；没点火撤离不算；读档还记着")
	var f := _camp()
	var r := _run(f, &"frozen_ford", 5)
	_light(t, f)
	t.eq(CommissionModule.of(r).progress(STOVE, 0), 1, "点火记了一次")
	r.fail(&"time_out")
	f._settle_run()
	t.eq(_state(f, STOVE), [CommissionBook.TAKEN, 0], "战败不计")
	_run(f, &"frozen_ford", 5)
	t.check(_leave(f), "没点火就撤离")
	t.eq(_state(f, STOVE), [CommissionBook.TAKEN, 0], "不算")
	r = _run(f, &"frozen_ford", 5)
	_light(t, f)
	var back := RunState.from_dict(r.to_dict().duplicate(true), r.chapter, r.items, r.enemies, r.sets)
	t.eq(CommissionModule.of(back).progress(STOVE, 0), 1, "读档还记着")
	t.check(_leave(f), "从渡口撤离")
	_claimed(t, f, STOVE, &"greylamp", 60)
	S.cleanup(SLOT)


static func run_heads(t: TestCase) -> void:
	t.begin("COMM-01 · 三张图三颗头：先渡口再山径再矿井也行；打输不计，打赢没撤离也不计；同一张图再打不重复；读档不丢")
	var f := _camp()
	_run(f, &"sunken_mine", 5)
	t.check(not _core(f, false), "打输一次")
	if not f.run.is_over():
		f.run.fail(&"time_out")
		f._settle_run()
	_run(f, &"frozen_ford", 5)
	t.check(_core(f, true), "渡口首领倒下")
	f.run.fail(&"time_out")
	f._settle_run()
	t.eq(_state(f, HEADS), [CommissionBook.TAKEN, 0], "打输、没撤离都不计")
	var order: Array[StringName] = [&"frozen_ford", &"frozen_ford", &"thunder_ridge", &"sunken_mine"]
	var want := [1, 1, 2, 3]
	for i in order.size():
		var r := _run(f, order[i], 5 + i)
		t.check(_core(f, true), "%s 首领倒下" % order[i])
		var back := RunState.from_dict(r.to_dict().duplicate(true), r.chapter, r.items, r.enemies, r.sets)
		t.eq(CommissionModule.of(back).progress(HEADS, 0), want[i], "%s：读档后局内小牌 %d / 3" % [order[i], want[i]])
		t.check(_leave(f), "撤离")
		f.meta.commissions = CommissionBook.from_dict(f.meta.commissions.to_dict())
		if i < 3:
			t.eq(_state(f, HEADS), [CommissionBook.TAKEN, want[i]], "%s 之后 %d / 3" % [order[i], want[i]])
			t.check(not Commissions.maps_done(f.meta.commissions, Commissions.def(HEADS)).has(String(f.commission_map(Commissions.def(HEADS)).id)), "【前往】挑还没办的图")
	_claimed(t, f, HEADS, &"legion", 60)
	S.cleanup(SLOT)


static func _button(root: Node, name_: String) -> Button:
	return root.find_child(name_, true, false) as Button


static func frame_panel(t: TestCase, root: Window) -> void:
	t.begin("COMM-01 · 委托页：没开放的卡写着先打通哪张图、没有【前往】；开放的点【前往】到出征页，开局屏那张图先挑好；交货的开交货窗")
	var f := _camp([&"thunder_ridge", &"sunken_mine"])
	var s: Control = W178._screen(f, root)
	s.show_tab("commissions")
	var p = s.commission_panel()
	var stove: Node = p.find_child("Card_" + String(STOVE), true, false)
	t.not_null(stove, "渡口没开放也看得到")
	if stove != null:
		var note := stove.find_child("MapLocked", true, false) as Label
		t.eq(note.text if note != null else "", "冰封渡口还没开放，先打通沉根矿井", "写明原因")
		t.is_null(_button(stove, "GoTo_" + String(STOVE)), "去不了就没有【前往】")
	var heads: Node = p.find_child("Card_" + String(HEADS), true, false)
	t.check(heads != null and heads.find_child("MapLocked", true, false) != null and _button(heads, "GoTo_" + String(HEADS)) != null, "三颗头：写着渡口没开放，也能先去别的图")
	var haul := _button(p, "GoTo_" + String(HAUL))
	t.not_null(haul, "矿井那份有【前往】")
	if haul != null:
		haul.pressed.emit()
	t.eq([s.page(), f.wanted_chapter], ["expedition", &"sunken_mine"], "到出征页，记着要去矿井")
	var setup = load("res://ui/game/setup_screen.gd").new()
	setup.flow = f
	setup.font = UiPalette.cjk_font()
	setup.screen = GameFlow.Screen.SETUP
	root.add_child(setup)
	setup.open({})
	t.eq([setup.chapter().id, f.wanted_chapter], [&"sunken_mine", &""], "开局屏先挑好矿井，用过就清")
	setup.queue_free()
	s.queue_free()
	W178._cleanup()
	S.cleanup(SLOT)
