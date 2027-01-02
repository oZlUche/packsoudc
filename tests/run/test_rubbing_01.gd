## RUBBING-01（docs/collaboration/推进/发布/2026-12-23-内容第二十批.md#rubbing-01）：旧地图册。
## 每张主图拓一次、用一次：形状一致、走过的点类型一致，内容重抽；对不上时说明；用过就没了、那一局不能再拓；没用时不变
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const MAPS: Array[StringName] = [&"free_mode", &"clockwork_hourglass", &"thunder_ridge", &"sunken_mine", &"frozen_ford", &"tangled_wood"]
const TAG := "rubbing_01"


static func _flow() -> GameFlow:
	var f := NodeTrial.new_flow("user://" + TAG)
	Support.pass_tutorials(f)
	f.playtest_all_characters = true
	for id in MAPS:
		f.meta.grant_unlock(StringName("main:%s" % id))
	f.meta.commissions.rep["cartographers"] = 50
	return f


static func _chapter(f: GameFlow, id: StringName) -> ChapterDef:
	for c in f.chapters:
		if c.id == id:
			return c
	return null


static func _start(f: GameFlow, id: StringName, seed_: int, use := false) -> RunState:
	var c := _chapter(f, id)
	f.use_rubbing = use
	var scale: StringName = c.map_source.scale_options()[0]["id"]
	var run := f.begin(c, null, seed_, [] as Array[int], f.characters[0], [], null, scale)
	if run != null and run.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(run.map.entry_ids[0])
	return run


## 直接把人记成走过这些点（测的是拓下来什么，不是怎么走）
static func _walk(run: RunState, n: int) -> Array[int]:
	var out: Array[int] = []
	for id: int in run.map.node_ids():
		if out.size() < n and not run.map.entry_ids.has(id) and not run.map.get_node(id).type in [&"core", &"extract"]:
			run.travel.arrivals[id] = 1
			if run.map.get_node(id).type == &"random":
				run.map.get_node(id).content["resolved_type"] = "battle"
			out.append(id)
	return out


static func _clean(f: GameFlow) -> void:
	NodeTrial.leave(f)


static func _shape(g: MapGraph) -> String:
	var edges: Array = g.edges.map(func(e: MapEdge) -> String: return "%d-%d-%s" % [e.from_id, e.to_id, e.kind])
	edges.sort()
	return str([g.node_ids(), edges, g.entry_ids, g.goal_ids])


static func run_every_map(t: TestCase) -> void:
	for id in MAPS:
		t.begin("RUBBING-01 · %s" % id)
		var f := _flow()
		var run := _start(f, id, 7)
		if run == null:
			t.check(false, "开局")
			continue
		var walked := _walk(run, 8)
		var types := {}
		for n in walked:
			types[n] = NodeEvents.effective_type(run.map.get_node(n))
		var rub := MapRubbing.take(run)
		t.check(not rub.is_empty(), "拓得下来")
		if rub.is_empty():
			_clean(f)
			continue
		var plain := _shape(run.map)
		var fixed := run.map.node_ids().filter(func(i: int) -> bool: return run.map.get_node(i).type in [&"core", &"extract"])
		MapRubbing.settle(f.meta, run, true)
		f.meta.funds = 100
		t.check(MapRubbing.buy(f.meta) and f.meta.funds == 100 - MapRubbing.COST, "花 45 金")
		f.meta = MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, f.meta_rules, f.tech_defs)
		var src := run.chapter.map_source
		var gen := MapGeneratorRegistry.create(src.generator_id)
		var moved := 0
		var worst := 0
		var ms := Time.get_ticks_msec()
		for s in 3:
			var kept := MapRubbing.of(f.meta, run.chapter)
			var g := MapRubbing.build(kept, src, 100 + s)
			var pure := MapGraph.from_dict(kept["map"])
			worst = maxi(worst, MapRubbing._broken(gen, g) - MapRubbing._broken(gen, pure))
			for n: int in g.node_ids():
				moved += int(g.get_node(n).type != pure.get_node(n).type)
		t.check(moved > 0 and worst <= 0, "没走过的重新分配（三个种子动了 %d 个），没多犯规则" % moved)
		t.check(Time.get_ticks_msec() - ms < 6000, "铺一张不慢")
		run.dispose()
		f.run = null
		var next := _start(f, id, 11, true)
		t.check(next != null, "用拓本开局")
		if next == null:
			_clean(f)
			continue
		t.eq(_shape(next.map), plain, "形状一致")
		for n in walked:
			t.check(next.map.get_node(n).type == types[n], "%d 号点还是 %s（%s）" % [n, types[n], next.map.get_node(n).type])
		t.eq(next.map.node_ids().filter(func(i: int) -> bool: return next.map.get_node(i).type in [&"core", &"extract"]), fixed, "首领和撤离点没动")
		t.check(MapRubbing.of(f.meta, next.chapter).is_empty(), "用过就没了")
		t.check(MapRubbing.take(next).is_empty(), "这一局不能再拓")
		var back := RunSave.from_text(RunSave.to_text(next), next.items, next.enemies, next.sets)
		t.check(back != null and MapRubbing.take(back).is_empty() and _shape(back.map) == plain, "读档后也一样")
		if back != null:
			back.dispose()
		_clean(f)


static func run_rules(t: TestCase) -> void:
	t.begin("RUBBING-01 · 对不上的说明、教学图、声望、一图一份")
	var f := _flow()
	var run := _start(f, &"free_mode", 7)
	_walk(run, 3)
	var rub := MapRubbing.take(run)
	var hard := DifficultyDef.new()
	hard.id = &"other"
	t.eq(MapRubbing.why(rub, run.map_scale, null, [] as Array[StringName]), "", "一致就能用")
	t.eq(MapRubbing.why(rub, &"large", null, [] as Array[StringName]), UiText.t("rub.scale"), "规模不同")
	t.eq(MapRubbing.why(rub, run.map_scale, hard, [] as Array[StringName]), UiText.t("rub.difficulty"), "难度不同")
	var pact_rub := rub.merged({"difficulty": String(Pact.ID), "pact": Pact.legacy(3)}, true)
	pact_rub = JSON.parse_string(JSON.stringify(pact_rub))
	t.eq(MapRubbing.why(pact_rub, run.map_scale, Pact.compose(Pact.legacy(3)), [] as Array[StringName]), "", "466：铜板选择一样就能用（存读后也认）")
	t.eq(MapRubbing.why(pact_rub, run.map_scale, Pact.compose(Pact.legacy(4)), [] as Array[StringName]), UiText.t("rub.difficulty"), "466：选择不一样就是难度不同")
	t.eq(MapRubbing.why(rub.merged({"difficulty": "ascension_3"}, true), run.map_scale, Pact.compose(Pact.legacy(3)), [] as Array[StringName]), "", "466：老拓本的进阶三认对应的选择")
	t.eq(MapRubbing.why(rub, run.map_scale, null, [&"cartographers"] as Array[StringName]), UiText.t("rub.surveyor"), "勘探员")
	t.eq(MapRubbing.why({}, &"", null, [] as Array[StringName]), UiText.t("rub.none"), "没有")
	MapRubbing.settle(f.meta, run, false)
	t.check(MapRubbing.offer(f.meta).is_empty(), "没撤离出来，不能拓")
	f.meta.commissions.rep["cartographers"] = 49
	MapRubbing.settle(f.meta, run, true)
	t.check(not f.meta.commissions.perks.has(MapRubbing.OFFER), "声望没到，存档里什么都不多")
	f.meta.commissions.rep["cartographers"] = 50
	MapRubbing.settle(f.meta, run, true)
	f.meta.funds = 44
	t.check(not MapRubbing.buy(f.meta) and f.meta.funds == 44, "钱不够")
	f.meta.funds = 200
	t.check(f.buy_rubbing() and not f.buy_rubbing() and f.meta.funds == 155, "拓一次只扣一次")
	t.eq((f.meta.commissions.perks[MapRubbing.BOOK] as Dictionary).size(), 1, "一张图一份")
	var same := run.map.to_dict()
	run.dispose()
	f.run = null
	var plain := _start(f, &"free_mode", 7)
	t.eq(JSON.stringify(plain.map.to_dict()).length(), JSON.stringify(_unwalked(same)).length(), "有拓本但没用：和平时同一张图")
	t.check(not MapRubbing.of(f.meta, plain.chapter).is_empty(), "没用就还在")
	plain.dispose()
	f.run = null
	var p := _chapter(f, &"prologue")
	t.check(p.map_source.mode == MapSource.Mode.PRESET, "教学图是手工固定的")
	var tut := f.begin(p, null, 3)
	if tut != null:
		t.check(MapRubbing.take(tut).is_empty(), "教学图不能拓")
	_clean(f)


static func _unwalked(d: Dictionary) -> Dictionary:
	for n: Dictionary in d["nodes"]:
		if n["type"] == "random":
			(n["content"] as Dictionary).erase("resolved_type")
	return d


## 出发页：点「用拓本」预览换成那张图，第二份底图不列、勘探员变灰；换规模就用不了
static func frame_setup(t: TestCase, root: Window) -> void:
	t.begin("RUBBING-01 · 出发页")
	var f := _flow()
	var run := _start(f, &"free_mode", 7)
	_walk(run, 5)
	var rub := MapRubbing.take(run)
	_clean(f)
	var game = preload("res://tests/ui/test_setup_180.gd")._game(root, TAG + "_ui")
	var meta: MetaState = game.flow.meta
	meta.commissions.rep["cartographers"] = 100
	var setup = game.base()
	rub["difficulty"] = String(setup.difficulty().id) if setup.difficulty() != null else ""
	meta.commissions.perks[MapRubbing.BOOK] = {"free_mode": rub}
	setup.show_page(2)
	setup.choose_scale(StringName(rub["scale"]))
	setup.choose_atlas(true)
	setup.choose_rubbing(true)
	t.check(setup.rub_now() and not setup.second_map, "用拓本，第二份底图取消")
	t.eq(_shape(setup.preview_graph(setup.chapter(), setup.scale_id)), _shape(MapGraph.from_dict(rub["map"])), "预览就是拓的那张")
	t.check(setup.find_child("Atlas_2", true, false) == null, "底图二不列")
	t.eq(setup.specialty_why(&"cartographers", &""), UiText.t("rub.surveyor"), "勘探员说明原因")
	var other: StringName = setup.scale_options().filter(func(s: StringName) -> bool: return String(s) != rub["scale"])[0]
	setup.choose_scale(other)
	t.check(not setup.rub_now() and setup.rub_why() == UiText.t("rub.scale"), "换了规模：用不了，写原因")
	setup.choose_scale(StringName(rub["scale"]))
	setup.choose_rubbing(true)
	setup.choose_atlas(false)
	t.check(not setup.rub_now(), "点底图一 = 不用拓本")
	game.free()
	Support.cleanup(TAG + "_ui")


## 休息点变少的难度：上次走过的休息点先留
static func run_trim(t: TestCase) -> void:
	t.begin("RUBBING-01 · 休息点变少时，走过的先留")
	for s in 6:
		var g := MapGraph.new()
		for i in 6:
			var n := MapNode.new()
			n.id = i + 1
			n.type = &"rest"
			if i in [1, 4]:
				n.layout[MapRubbing.WALKED] = true
			g.add_node(n)
		DifficultyMap.trim_rests(g, 34, s)
		t.eq(g.node_ids().filter(func(id: int) -> bool: return g.get_node(id).type == &"rest"), [2, 5], "种子 %d" % s)
