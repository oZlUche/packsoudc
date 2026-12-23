## FACTION-02（docs/plans/2026-12-15-faction-rewards.md 第一节 25 声望）：采种人、标本研究、巡礼，各从真实出征准备页走完一趟。
## 种袋和封盒：封本局得到的、能换同档另一种、撤离才兑、战败丢；巡礼：第一座留、下一座领，没有下一座不能留，不改信仰，没有神坛的图不列
extends RefCounted

const F := preload("res://tests/ui/test_faction_specialty.gd")
const Formal := preload("res://tests/run/p04_formal.gd")


## 清空棋盘（留包和借来的），放一件记作 [param source] 的
static func _put(run: RunState, id: StringName, source: String, clear := true) -> ItemInstance:
	if clear:
		for it: ItemInstance in run.board.items().duplicate():
			if not run.board.acts_as_bag(it.def) and not LoanCase.is_loan(it):
				run.board.remove(it.uid)
	var inst := ItemInstance.create(run.items.get_def(id))
	if not run.board.try_add(inst, true):
		return null
	run.record_source(inst, source)
	return inst


static func _act(spec: SpecialtyModule, inst: ItemInstance, prefix: String) -> Callable:
	for a in spec.actions(inst):
		if String(a["id"]).begins_with(prefix) and String(a["why"]) == "":
			return a["run"]
	return Callable()


static func _again(flow: GameFlow) -> RunState:
	return RunSave.from_text(RunSave.to_text(flow.run), flow.items, flow.enemies, flow.sets)


## 仓库和食材仓库里一共几件
static func _count(flow: GameFlow, id: StringName) -> int:
	return F._count(flow, id) + flow.meta.canteen.store.items().filter(func(i: ItemInstance) -> bool: return i.def.id == id).size()


## 种袋和封盒同一套走法；[param end] = 留原样撤离 / 换一种撤离 / 战败
static func _walk(t: TestCase, root: Window, faction: StringName, box_id: StringName, cells: int, first: StringName, bad: Array[StringName]) -> void:
	for end in ["keep", "swap", "fail"]:
		t.begin("FACTION-02 · %s 走一趟（%s）" % [faction, end])
		var game = F._game(root, {String(faction): 10 if end == "keep" else 25})
		var flow: GameFlow = game.flow
		var setup = F._setup(game)
		if faction == &"growers":
			t.check(not setup.choose_specialty(faction), "食堂没开：没有同档的可换，选不上")
			flow.meta.commissions.grants[String(Canteen.ID)] = true
		t.check(setup.choose_specialty(faction), "选上")
		t.eq(setup._loan_box().def.cell_count(), cells, "箱子占 %d 格" % cells)
		var run: RunState = F._depart(t, game, setup)
		var spec := SpecialtyModule.of(run)
		var brought := _put(run, first, "warehouse")
		t.check(brought != null and not _act(spec, brought, "spec_seal").is_valid(), "带来的不能封")
		for id in bad:
			var other := _put(run, id, "search")
			t.check(other != null and not _act(spec, other, "spec_seal").is_valid(), "%s 不能封" % id)
		var it := _put(run, first, "search")
		it.state["probe"] = "kept"
		var spare := _put(run, first, "loot", false)
		var weight := ItemWeight.total(run.board)
		var seal := _act(spec, it, "spec_seal")
		t.check(seal.is_valid() and String(seal.call()) != "", "封进去")
		var box := F._first(run, box_id)
		t.check(LoanCase.is_filled(box) and run.board.get_item(it.uid) == null, "棋盘上没了，在箱子里")
		t.eq(ItemWeight.total(run.board), weight, "总重不变")
		t.check(not _act(spec, spare, "spec_seal").is_valid(), "只能封一件")
		t.check(not _act(spec, box, "spec_keep").is_valid(), "默认就是留原样")
		var choices: Array = spec.data[SwapCaseEffect.CHOICES]
		t.check(not choices.is_empty() and not choices.has(String(first)), "有得换")
		for id in choices:
			t.eq(flow.items.get_def(StringName(id)).rarity, it.def.rarity, "%s 同档" % id)
		var want := first
		if end != "keep":
			want = StringName(String(choices[-1]))
			t.check(String(_act(spec, box, "spec_swap_%s" % want).call()).contains(Names.of(flow.items.get_def(want))), "选换成 %s" % want)
			t.check(_act(spec, box, "spec_keep").is_valid(), "还能改回来")
		t.check(spec.tip(box).contains(Names.of(it.def)), "悬浮窗写封着什么")
		var back := _again(flow)
		t.eq(SpecialtyModule.of(back).data, spec.data, "读档：选的还在")
		back.dispose()
		var had := _count(flow, want)
		var had_first := _count(flow, first)
		var r := F._end(t, game, end != "fail")
		var got := r.carried.filter(func(i: ItemInstance) -> bool: return i.state.get("probe") == "kept")
		t.eq(got.size(), 0 if end == "fail" else 1, "撤离才兑，战败丢")
		if not got.is_empty():
			t.eq((got[0] as ItemInstance).def.id, want, "兑成选的那种")
		flow.finish_result()
		flow.store_all()
		if end == "swap":
			t.eq(_count(flow, want), had + 1, "仓库多一件换来的")
			t.eq(_count(flow, first), had_first + 1, "没封的那件照旧带回")
		elif end == "keep":
			t.eq(_count(flow, first), had_first + 2, "两件都原样带回")
		t.eq(_count(flow, box_id), 0, "箱子不带回家")
		F._close(game)


static func frame_growers(t: TestCase, root: Window) -> void:
	_walk(t, root, &"growers", &"growers_seedbag", 1, &"cabbage", [&"iron_ore", &"ration"])


static func frame_society(t: TestCase, root: Window) -> void:
	_walk(t, root, &"society", &"society_case", 2, &"fire_crystal_low", [&"fire_crystal", &"iron_ore"])


#region 巡礼
static func _pilgrim(t: TestCase, root: Window, rep: int) -> Array:
	var game = F._game(root, {"pantheon": rep})
	var setup = F._setup(game)
	t.check(setup.specialty_why(&"pantheon", &"") != "", "无信者选不了")
	var meta: MetaState = setup.flow.meta
	t.check(Formal.open_temple(setup.flow, &"brute") and Pantheon.choose(meta, &"brute"), "蛮神的神殿开了")
	t.check(Pantheon.choice(meta) != &"", "奉一位神")
	t.eq(setup.specialty_why(&"pantheon", &""), "", "能选巡礼")
	t.check(setup.choose_specialty(&"pantheon"), "选上")
	return [game, F._depart(t, game, setup)]


static func _visit(run: RunState, id: int) -> void:
	run.travel.current_id = id
	run.map.get_node(id).state = MapNode.State.VISITED
	var spec := SpecialtyModule.of(run)
	spec.effect().on_moved(spec, run.map.get_node(id))
	run.events.altar_opened.emit(run.map.get_node(id))


static func _rests(run: RunState) -> Array:
	return run.map.node_ids().filter(func(id: int) -> bool: return NodeEvents.effective_type(run.map.get_node(id)) == &"rest")


static func _pilgrim_perks(run: RunState) -> Array:
	return AltarModule.of(run).actions().filter(func(p: FaithPerk) -> bool: return p is PilgrimPerk)


## 能受这位神赐福的第一种，占格不多的
static func _blessable(run: RunState) -> StringName:
	for id in run.items.ids():
		var d := run.items.get_def(id)
		if d.cell_count() <= 4 and not d.is_blessed() and not d.is_commission() and Blessings.variant_of(run.items, id, run.active_faith_id()) != null:
			return id
	return &""


static func frame_pilgrim(t: TestCase, root: Window) -> void:
	t.begin("FACTION-02 · 巡礼：第一座留、下一座领，领的不占机会")
	var pair := _pilgrim(t, root, 75)
	var game = pair[0]
	var flow: GameFlow = game.flow
	var run: RunState = pair[1]
	var spec := SpecialtyModule.of(run)
	var altar := AltarModule.of(run)
	var god := run.active_faith_id()
	t.check(run.faith_bless and spec.hints.is_empty(), "神坛能赐福：不指路")
	var rests := _rests(run)
	t.check(rests.size() >= 2, "图上有两座神坛")
	var pick := _put(run, _blessable(run), "search")
	var plain := pick.def.id
	_visit(run, rests[0])
	t.check(altar.is_open(), "第一座开着")
	var perks := _pilgrim_perks(run)
	t.eq(perks.size(), 1, "多一个「留到下一座」")
	var keep: PilgrimPerk = perks[0]
	t.eq(keep.altar_available(run, null), "", "能留")
	t.check(keep.altar_options().has(StringName(str(pick.uid))), "这件能选")
	t.check(altar.special(keep, null, StringName(str(pick.uid))) != "", "留下")
	t.check(not altar.is_open(), "这座的机会用掉了")
	t.eq(pick.def.id, plain, "还没赐福")
	t.eq(spec.rows().size(), 1, "状态里写着")
	var back := _again(flow)
	t.eq(SpecialtyModule.of(back).data, spec.data, "读档还留着")
	back.dispose()
	_visit(run, rests[1])
	perks = _pilgrim_perks(run)
	t.eq(perks.size(), 1, "第二座只有「领」")
	var claim: PilgrimPerk = perks[0]
	t.eq(claim.mode, PilgrimPerk.CLAIM, "是领")
	run.board.remove(pick.uid)
	t.check(claim.altar_available(run, null) != "", "不在背包里领不了")
	run.board.try_add(pick, true)
	t.check(altar.special(claim, null) != "", "领到")
	t.check(pick.def.id != plain and pick.def.is_blessed(), "变成赐福版")
	t.check(altar.is_open(), "这座的机会还在")
	t.eq(_pilgrim_perks(run).size(), 0, "一局一次")
	t.eq(run.active_faith_id(), god, "信仰没动")
	F._end(t, game, true)
	flow.finish_result()
	flow.store_all()
	t.eq(_count(flow, &"pantheon_pilgrim_book"), 0, "册子不带回家")
	F._close(game)


static func frame_pilgrim_limits(t: TestCase, root: Window) -> void:
	t.begin("FACTION-02 · 巡礼：没有下一座不能留；换了神领不了；声望没到只指路")
	var pair := _pilgrim(t, root, 75)
	var game = pair[0]
	var run: RunState = pair[1]
	var rests := _rests(run)
	var pick := _put(run, _blessable(run), "search")
	for id in rests:
		run.map.get_node(id).state = MapNode.State.VISITED
	_visit(run, rests[0])
	var keep: PilgrimPerk = _pilgrim_perks(run)[0]
	t.check(keep.altar_available(run, null) != "", "前面没有别的神坛：灰着")
	t.eq(keep.altar_apply(run, null, StringName(str(pick.uid))), "", "硬按也不留")
	t.check(not SpecialtyModule.of(run).data.has("kept"), "没记下")
	run.map.get_node(rests[1]).state = MapNode.State.UNVISITED
	t.check(AltarModule.of(run).special(keep, null, StringName(str(pick.uid))) != "", "有下一座就能留")
	SpecialtyModule.of(run).data["kept"]["god"] = "nobody"
	_visit(run, rests[1])
	t.check((_pilgrim_perks(run)[0] as PilgrimPerk).altar_available(run, null) != "", "【构造】别的神给的领不了")
	F._close(game)

	pair = _pilgrim(t, root, 25)
	game = pair[0]
	run = pair[1]
	var spec := SpecialtyModule.of(run)
	t.check(not run.faith_bless, "25 声望神坛还不能赐福")
	t.eq(spec.hints.size(), 1, "改为指一座")
	if not spec.hints.is_empty():
		t.eq(NodeEvents.effective_type(run.map.get_node(int(spec.hints[0]["to"]))), &"rest", "真有神坛")
		t.eq(spec.hints[0]["kind"], "altar", "写成神坛")
		t.check(SpecialtyBearing.text(game.base(), spec.hints[0]) != "", "地图屏写得出方位")
	_put(run, _blessable(run), "search")
	_visit(run, _rests(run)[0])
	t.eq(_pilgrim_perks(run).size(), 0, "神坛上没有这一项")
	F._close(game)


static func frame_pilgrim_entry(t: TestCase, root: Window) -> void:
	t.begin("FACTION-02 · 巡礼：不奉神选不上，图上没有休息点就不列")
	var game = F._game(root, {"pantheon": 25})
	var setup = F._setup(game)
	t.eq(Pantheon.choice(game.flow.meta), &"", "不奉神")
	t.check(setup.specialty_why(&"pantheon", &"") != "", "选不了")
	setup.open_bar(setup.BAR_SPECIALTY)
	t.check(setup._spec_picker.find_child("Spec_pantheon", false, false) != null, "有神坛的图：列着")
	var g := MapGraph.new()
	var node := MapNode.new()
	node.id = 1
	node.type = &"search"
	g.add_node(node)
	var eff := Specialties.effect_of(&"pantheon")
	t.check(eff.hidden({"graph": g}) and eff.why({"graph": g, "faith": &"sun"}, &"") != "", "没有休息点：不列")
	node.type = &"rest"
	t.check(not eff.hidden({"graph": g}), "有就列")
	var p := SpecialtyPicker.new()
	root.add_child(p)
	p.show_choice(game.flow.meta.commissions, &"", &"", func(_f: StringName, _p: StringName) -> String: return "", func(_f: StringName) -> bool: return true)
	t.check(p.find_child("Spec_pantheon", false, false) == null, "选择栏照着不列")
	p.queue_free()
	F._close(game)
#endregion
