extends RefCounted
## MARK-01 在图上做记号：算的钟和真走一样；旗和路的规则；关门的撤离点画锁、钟不够画虚线；读档；没做过记号什么都不多。

const Asc := preload("res://tests/run/test_ten_ascensions_320.gd")
const MAPS := {"free_mode": [&"", &"rain", &"fog"], "clockwork_hourglass": [&"", &"fog"], "frozen_ford": [&"", &"mild_winter"],
	"thunder_ridge": [&"", &"updraft"], "tangled_wood": [&"", &"fog"], "stranded_hulk": [&"", &"rain"]}
const ROUTES := 360
## 一局接着画几条：后面的从走过的地方起笔
const PER_RUN := 5

static var _content := {}


static func _start(chapter: String, seed_: int, sky: StringName = &"", asc: StringName = &"ascension_7", place: bool = true) -> RunState:
	if not _content.has(chapter):
		_content[chapter] = TestSupport.load_content(chapter, ["characters"])
	var c: TestSupport.Content = _content[chapter]
	var run := RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets, [&"bag_leather", &"shortsword"] as Array[StringName],
		{}, [] as Array[StringName], c.characters[0], [], Asc._by_id(asc), {}, &"", {Weather.INPUT: String(sky)} if sky != &"" else {})
	if place:
		run.pick_spawn(run.map.entry_ids[0])
	return run


## 只留走路，不进点里的事
static func _bare(run: RunState) -> void:
	run.travel.arrival_gate = Callable()
	run.travel.on_node_event = Callable()


## 随手画一条 [param n] 步的路，会走回头
static func _scribble(run: RunState, n: int, rng: RandomNumberGenerator) -> void:
	run.pen.start(run.travel.current_id)
	for i in n:
		var next := MapNavigator.available_moves(run.map, run.pen.route[-1])
		if next.is_empty():
			break
		run.pen.add(run.map, next[rng.randi_range(0, next.size() - 1)])


static func run_clock(t: TestCase) -> void:
	t.begin("MARK-01 · 抽两百多条路，每一步算的钟和真走一步步扣的一样（六张图、天候、超重、免费步、欠的钟、船身）")
	var rng := RandomNumberGenerator.new()
	rng.seed = 24
	var off := []
	var routes := 0
	var steps := 0
	var seen := {}
	var keys := MAPS.keys()
	@warning_ignore("integer_division")
	for turn in ROUTES / (PER_RUN * keys.size()):
		for chapter: String in keys:
			var sky: StringName = MAPS[chapter][turn % MAPS[chapter].size()]
			var run := _start(chapter, 100 + turn, sky)
			_bare(run)
			run.travel.action_cost_mult = 1 + turn % 2
			run.travel.free_step_every = 3 if turn % 4 >= 2 else 0
			var bell := BellModule.new()
			if turn % 3 == 1:
				run.install_module(bell)
			run.travel.clock.total = rng.randi_range(0, 12)
			for k in PER_RUN:
				run.vitality.maximum = 9999     # 只看钟，不让侵蚀先把人耗光
				run.vitality.current = 9999
				if BellModule.of(run) != null:
					BellModule.of(run).parts = [2, 1] as Array[int]
				_scribble(run, rng.randi_range(3, 12), rng)
				if run.phase != RunState.Phase.ON_MAP or run.pen.steps() == 0:
					break     # 走到头了，没有下一步
				var clock: Array = run.pen.bill(run)["clock"]
				var path := run.pen.route.slice(1)
				var cd := CountdownModule.of(run)
				var from := cd.spent()
				var real := []
				for id: int in path:
					var before := cd.spent()
					if run.phase != RunState.Phase.ON_MAP or not run.travel.step_to(id):
						break
					seen[cd.spent() - before] = true
					real.append(cd.spent() - from)
				routes += 1
				steps += real.size()
				var stuck := real.size() < path.size() and run.phase == RunState.Phase.ON_MAP     # 暖冬：冰断了走不下去，算的也该停在这里
				if real.is_empty() or real != clock.slice(0, real.size()) or (stuck and real.size() != clock.size()):
					off.append([chapter, sky, 100 + turn, k, path, clock, real])
	t.eq(off.slice(0, 3), [], "%d 条路、%d 步都一致（错 %d 条）" % [routes, steps, off.size()])
	t.check(routes >= 200 and steps > routes * 3 and seen.has(0) and seen.size() >= 4, "一步扣几点出现过 %s" % [seen.keys()])


static func run_flags(t: TestCase) -> void:
	t.begin("MARK-01 · 旗：再点拔掉，最多六面，换样子只管下一面")
	var run := _start("free_mode", 3)
	var ids := run.map.node_ids()
	for i in MapPen.FLAGS:
		run.pen.kind = i % MapPen.KINDS
		t.check(run.pen.toggle_flag(ids[i]), "第 %d 面" % (i + 1))
	t.check(not run.pen.toggle_flag(ids[6]), "第七面插不上")
	t.eq(run.pen.flags[ids[1]], 1, "先插的不跟着换样子")
	t.check(run.pen.toggle_flag(ids[0]) and not run.pen.flags.has(ids[0]), "再点拔掉")
	t.check(run.pen.toggle_flag(ids[6]), "拔了一面又能插")


static func run_route(t: TestCase) -> void:
	t.begin("MARK-01 · 路：只接得上的点；最多 12 步；走过的自己擦掉；走岔了留着，绕回路上接着走；走完就没了")
	var run := _start("free_mode", 5)
	_bare(run)
	var foot := run.travel.current_id
	var a: int = MapNavigator.available_moves(run.map, foot)[0]
	var far := run.map.node_ids().filter(func(id: int) -> bool: return id != foot and MapNavigator.resolve_step(run.map, foot, id) == null)
	run.pen.start(foot)
	t.check(not run.pen.add(run.map, far[0]), "没有路的点接不上")
	for i in 20:
		run.pen.add(run.map, a if i % 2 == 0 else foot)
	t.eq(run.pen.steps(), MapPen.STEPS, "最多 12 步，可以来回走")
	run.pen.start(foot)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	while run.pen.steps() < 3:
		var b: int = run.pen.route[-1]
		var next := MapNavigator.available_moves(run.map, b).filter(func(id: int) -> bool: return not run.pen.route.has(id))
		if next.is_empty() or not run.pen.add(run.map, next[rng.randi_range(0, next.size() - 1)]):
			run.pen.start(foot)
	var drawn := run.pen.route.duplicate()
	t.check(run.travel.step_to(drawn[1]), "照着走一步")
	t.eq(run.pen.route, drawn.slice(1), "走过的一段擦掉")
	var astray := MapNavigator.available_moves(run.map, drawn[1]).filter(func(id: int) -> bool: return not drawn.slice(1).has(id))
	t.check(run.travel.step_to(astray[0]), "走岔")
	t.eq(run.pen.route, drawn.slice(1), "剩下的留着")
	t.eq(run.pen.bill(run), {}, "人不在路上，不算钟")
	t.check(run.travel.step_to(drawn[1]) and run.pen.route == drawn.slice(1), "走回来接得上")
	t.eq((run.pen.bill(run)["clock"] as Array).size(), 2, "又开始算")
	run.travel.step_to(drawn[2])
	run.travel.step_to(drawn[3])
	t.check(run.pen.is_empty(), "走完就没了")
	run.pen.start(foot)
	run.pen.tidy()
	t.check(run.pen.is_empty(), "一步没画不算路")


static func run_warnings(t: TestCase) -> void:
	t.begin("MARK-01 · 钟不够从那一步起虚线；到之前会关的撤离点画锁，雾里看不见的不画")
	var run := _start("free_mode", 9, &"", &"ascension_0")
	_bare(run)
	var cd := CountdownModule.of(run)
	var foot := run.travel.current_id
	var a: int = MapNavigator.available_moves(run.map, foot)[0]
	run.pen.start(foot)
	for i in 6:
		run.pen.add(run.map, a if i % 2 == 0 else foot)
	var node := run.map.get_node(a)
	for id in run.map.node_ids():
		run.map.get_node(id).content.erase("closes_at")
	var free := run.pen.bill(run)
	t.eq([free["dash"], free["locks"]], [6, []], "钟够、没有要关的：全是实线，没有锁")
	var each: Array = free["clock"]
	run.travel.clock.total = cd.limit() - int(each[3])
	t.eq(cd.left(), each[3], "剩的刚好是走四步的")
	t.eq(run.pen.bill(run)["dash"], 3, "走到第四步就归零：前三步实线")
	run.travel.clock.total -= 1
	t.eq(run.pen.bill(run)["dash"], 4, "多一点钟就多一步")
	run.travel.clock.total = 0
	node.content["closes_at"] = cd.left() - int(each[2])
	t.eq(run.pen.bill(run)["locks"], [a], "第三步到的时候刚好关：画锁")
	node.content["closes_at"] = cd.left() - int(each[4]) - 1
	t.eq(run.pen.bill(run)["locks"], [], "最后一次到的时候还开着：不画")
	node.content["closes_at"] = cd.left()
	run.weather = Weather.FOG
	run.fog_seen.clear()
	t.check(Weather.hidden(run, a) or node.type == &"extract" or node.is_visited(), "雾里看不见")
	t.eq(run.pen.bill(run)["locks"], [] if Weather.hidden(run, a) else [a], "看不见的点不因为画了路就露出来")


static func run_save(t: TestCase) -> void:
	t.begin("MARK-01 · 读档：旗和路还在；没做过记号存档里没有这一项；旧存档、坏数据照样能开；换图就没了")
	var run := _start("free_mode", 3)
	t.check(not run.to_dict().has("pen"), "没做过记号不写键")
	var ids := run.map.node_ids()
	run.pen.kind = 2
	run.pen.toggle_flag(ids[4])
	run.pen.start(run.travel.current_id)
	run.pen.add(run.map, MapNavigator.available_moves(run.map, run.travel.current_id)[0])
	var before := run.pen.to_dict()
	var bill := run.pen.bill(run)
	var back := RunSave.from_text(RunSave.to_text(run), run.items, run.enemies, run.sets)
	t.eq([back.pen.to_dict(), back.pen.bill(back)], [before, bill], "旗、路、钟都一样")
	t.check(back.travel.step_to(back.pen.route[1]), "读完接着走")
	t.eq(back.pen.route, [] as Array[int], "读完走过的照样擦掉")
	for bad: Variant in [null, 3, "x", {"flags": 1, "route": {}}, {"flags": [[99999, 1], [1], "a"], "route": [99999], "kind": "z"}]:
		t.check(MapPen.from_save(bad, run.map).is_empty(), "坏数据当没有：%s" % [bad])
	t.check(LinkedTrip.MAP.has("pen"), "归这张图")


static func run_quiet(t: TestCase) -> void:
	t.begin("MARK-01 · 算钟只看不动：存档、随机数一个字不变")
	var run := _start("stranded_hulk", 3)
	run.pen.start(run.travel.current_id)
	run.pen.add(run.map, MapNavigator.available_moves(run.map, run.travel.current_id)[0])
	var before := RunSave.to_text(run)
	run.pen.bill(run)
	t.eq(RunSave.to_text(run), before, "没动")
