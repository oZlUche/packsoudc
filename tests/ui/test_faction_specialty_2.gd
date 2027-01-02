## FACTION-02（docs/plans/2026-12-15-faction-rewards.md 第一节 25 声望）：采种人、标本研究、巡礼，各从真实出征准备页走完一趟。
## 采种人、标本研究：途中捡到的每件多得一件，撤离才有，带来的不算；巡礼：每座神坛多一次自己挑的赐福，不占机会、不改信仰，没有神坛的图不列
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


static func _again(flow: GameFlow) -> RunState:
	return RunSave.from_text(RunSave.to_text(flow.run), flow.items, flow.enemies, flow.sets)


## 仓库和食材仓库里一共几件
static func _count(flow: GameFlow, id: StringName) -> int:
	return F._count(flow, id) + flow.meta.canteen.store.items().filter(func(i: ItemInstance) -> bool: return i.def.id == id).size()


## 采种人和标本研究同一套走法：撤离 / 战败
static func _walk(t: TestCase, root: Window, faction: StringName, first: StringName, bad: StringName, same: bool) -> void:
	for extracted in [true, false]:
		t.begin("FACTION-02 · %s 走一趟（%s）" % [faction, "撤离" if extracted else "战败"])
		var game = F._game(root, {String(faction): 10})
		var flow: GameFlow = game.flow
		var setup = F._setup(game)
		t.check(setup.hire(faction), "选上")
		var run: RunState = F._depart(t, game, setup)
		var spec := SpecialtyModule.of(run)
		_put(run, first, "departure")
		_put(run, bad, "search", false)
		t.eq([SpecialtyModule.extras(run).size(), spec.rows().size()], [0, 0], "带来的、别的东西不算")
		_put(run, first, "search")
		_put(run, first, "loot", false)
		var more := SpecialtyModule.extras(run).map(func(i: ItemInstance) -> StringName: return i.def.id)
		t.eq(more.size(), 2, "捡到两件：多得两件")
		for id: StringName in more:
			t.check((id == first) == same and flow.items.get_def(id).rarity == flow.items.get_def(first).rarity, "多得 %s" % id)
		t.eq(spec.rows().size(), 1, "状态里写着")
		var back := _again(flow)
		t.eq(SpecialtyModule.extras(back).map(func(i: ItemInstance) -> StringName: return i.def.id), more, "读档不变")
		back.dispose()
		var r := F._end(t, game, extracted)
		t.eq(r.carried.filter(func(i: ItemInstance) -> bool: return Transmute.kind_of(i.def) == Transmute.kind_of(flow.items.get_def(first))).size(), 4 if extracted else 0, "带出两件加两件 / 战败没有")
		F._close(game)


static func frame_growers(t: TestCase, root: Window) -> void:
	_walk(t, root, &"growers", &"cabbage", &"iron_ore", true)


static func frame_society(t: TestCase, root: Window) -> void:
	_walk(t, root, &"society", &"fire_crystal_low", &"iron_ore", false)


#region 巡礼
static func _pilgrim(t: TestCase, root: Window, rep: int) -> Array:
	var game = F._game(root, {"pantheon": rep})
	var setup = F._setup(game)
	t.check(setup.specialty_why(&"pantheon", &"") != "", "无信者选不了")
	var meta: MetaState = setup.flow.meta
	t.check(Formal.open_temple(setup.flow, &"brute") and Pantheon.choose(meta, &"brute"), "蛮神的神殿开了")
	t.check(Pantheon.choice(meta) != &"", "奉一位神")
	t.eq(setup.specialty_why(&"pantheon", &""), "", "能选巡礼")
	t.check(setup.hire(&"pantheon"), "选上")
	return [game, F._depart(t, game, setup)]


static func _visit(run: RunState, id: int) -> void:
	run.travel.current_id = id
	run.map.get_node(id).state = MapNode.State.VISITED
	var spec := SpecialtyModule.slot_of(run, &"pantheon")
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
	for rep in [25, 75]:
		t.begin("FACTION-02 · 巡礼（%d 声望）：每座神坛多赐福一件，不占机会，先用后用都行" % rep)
		var pair := _pilgrim(t, root, rep)
		var game = pair[0]
		var flow: GameFlow = game.flow
		var run: RunState = pair[1]
		var spec := SpecialtyModule.slot_of(run, &"pantheon")
		var altar := AltarModule.of(run)
		var god := run.active_faith_id()
		t.eq(run.faith_bless, rep == 75, "神坛自己的赐福要 75")
		t.eq([spec.hints.size(), spec.hints[0]["kind"]], [1, "altar"], "指最近的神坛")
		t.check(SpecialtyBearing.text(game.base(), spec.hints[0]) != "", "地图屏写得出方位")
		var rests := _rests(run)
		for i in 2:
			var pick := _put(run, _blessable(run), "search")
			var plain := pick.def.id
			_visit(run, rests[i])
			t.check(not spec.hints.any(func(h: Dictionary) -> bool: return h["to"] == rests[i]), "到了就不再指它")
			var perks := _pilgrim_perks(run)
			t.eq(perks.size(), 1, "第 %d 座：有这一次" % (i + 1))
			var perk: PilgrimPerk = perks[0]
			if i == 1:
				altar.used[altar.node] = true
				t.check(not altar.is_open() and altar.pilgrim_left(), "神坛的机会先用掉了，这一次还在")
			t.check(altar.special(perk, null, StringName(str(pick.uid))) != "" and pick.def.id != plain and pick.def.is_blessed(), "变成赐福版")
			t.eq([altar.is_open(), _pilgrim_perks(run).size()], [i == 0, 0], "不占机会，一座一次")
		t.eq(run.active_faith_id(), god, "信仰没动")
		var back := _again(flow)
		t.eq([SpecialtyModule.slot_of(back, &"pantheon").data, _pilgrim_perks(back).size()], [spec.data, 0], "读档还记得用过")
		back.dispose()
		F._close(game)


static func frame_pilgrim_entry(t: TestCase, root: Window) -> void:
	t.begin("FACTION-02 · 巡礼：不奉神选不上，图上没有休息点就不列")
	var game = F._game(root, {"pantheon": 25})
	var setup = F._setup(game)
	t.eq(Pantheon.choice(game.flow.meta), &"", "不奉神")
	t.check(setup.specialty_why(&"pantheon", &"") != "", "选不了")
	setup.open_bar(setup.BAR_SPECIALTY)
	t.check(setup._spec_picker.find_child("Spec_pantheon", true, false) != null, "有神坛的图：列着")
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
	p.show_choice(game.flow.meta.commissions, [] as Array[Dictionary], func(_f: StringName, _p: StringName) -> String: return "", func(_f: StringName) -> bool: return true)
	t.check(p.find_child("Spec_pantheon", true, false) == null, "选择栏照着不列")
	p.queue_free()
	F._close(game)
#endregion
