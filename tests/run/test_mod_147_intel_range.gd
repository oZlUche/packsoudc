## MOD-147 地图侦察范围与已见节点（[Mod147Intel] [Mod147Config] [Mod147Run]），真实 RunState（free_mode 种子 7）+ 进阶十一的视野规则（intel_range 2）。
## 原版对照：每步之后像地图屏那样对每个点调一次原 intel_visible（它会顺手写已见）；本卡一侧从不调它。侦察加成为模拟（run_context 钩子）。
extends RefCounted

const T06 := preload("res://tests/run/test_mod_06_switches.gd")
const M := preload("res://core/run/mod_147/mod147_intel.gd")
const Run := preload("res://core/run/mod_147/mod147_run.gd")

const SEED := 7
const SPAWN := 6


static func _run(c: Dictionary, scout: float = 0.0, spawn: bool = true) -> RunState:
	var res := Mod06Run.start(T06._ch("free_mode"), SEED, c.items, c.enemies, c.sets, Mod06Config.from({}))
	var run: RunState = res.run
	run.event_defs = EventPlacer.load_all()
	run.difficulty = load("res://data/difficulties/ascension_11.tres") as DifficultyDef
	if scout > 0.0:
		_scout(run, scout)
	if spawn:
		run.pick_spawn(SPAWN)
	return run


## 模拟：侦察加成
static func _scout(run: RunState, v: float) -> void:
	run.hooks.register(&"run_context", func() -> RunContext:
		var rc := RunContext.new()
		rc.scout_range = v
		return rc)


## 原版：地图屏每个点问一次
static func _ask(run: RunState) -> void:
	for id in run.map.node_ids():
		run.intel_visible(id)


static func _seen(run: RunState) -> Array:
	var out: Array = run.intel_seen.keys().map(func(x) -> int: return int(x))
	out.sort()
	return out


static func _step(run: RunState, to: int) -> bool:
	var ok := run.step_to(to)
	run.events.pending = {}
	run.events.pending_battle = {}
	return ok


static func _map(run: RunState) -> String:
	var all := {}
	for id in run.map.node_ids():
		all[str(id)] = run.map.get_node(id).content
	return JSON.stringify(all, "", true).sha256_text()


static func run_spawn_and_radius(t: TestCase) -> void:
	t.begin("MOD-147 · 出生前都看不见、预演不写；挑定出生点才并进已见；半径两侧；与原版每步所见一致；看不见的敌人不泄露")
	var c := T06._content()
	var a := _run(c, 0.0, false)
	var b := _run(c, 0.0, false)
	var d := M.new(b, Mod147Config.from({}), "S1")
	d.watch()
	_ask(a)
	var pv := d.preview(SPAWN)
	t.eq([d.visible(SPAWN), _seen(b), _seen(a), pv.is_empty()], [false, [], [], false], "before spawn: nothing seen; preview lists, writes nothing")
	a.pick_spawn(SPAWN)
	b.pick_spawn(SPAWN)
	_ask(a)
	t.eq([_seen(b), (d.book["rows"] as Array).size(), _seen(b) == pv], [_seen(a), 1, true], "spawn: seen = original = preview")
	var dist := MapNavigator.distance_map(b.map, SPAWN)
	for id in dist:
		t.eq(d.visible(int(id)), int(dist[id]) <= 2, "node %d at %d: %s" % [id, dist[id], int(dist[id]) <= 2])
	var path: Array = []
	var seen_n := _seen(b).size()
	for i in 6:
		var moves := b.travel.available_moves()
		if moves.is_empty():
			break
		var to := int(moves[0])
		t.check(_step(a, to) and _step(b, to), "step %d → %d" % [i, to])
		_ask(a)
		path.append(to)
		t.eq(_seen(b), _seen(a), "after step to %d: same seen as original" % to)
		t.check(_seen(b).size() >= seen_n, "seen never shrinks")
		seen_n = _seen(b).size()
	var far := -1
	var near := -1
	for id in b.map.node_ids():
		if EnemyKit.has_enemy(b.map.get_node(id).content):
			if far < 0 and not d.visible(id):
				far = id
			if near < 0 and d.visible(id):
				near = id
	t.check(far >= 0 and not d.enemy_of(far).has("enemy"), "unseen enemy %d: type only %s" % [far, d.enemy_of(far)])
	t.check(near < 0 or d.enemy_of(near).has("enemy"), "seen enemy %d: shown" % near)


static func run_back_and_bonus(t: TestCase) -> void:
	t.begin("MOD-147 · 绕行回头不回退；同点加成变了不重算（与原版一致），预演按新视野但不写；下一步按新视野；停侦察加成仍有基础视野")
	var c := T06._content()
	var a := _run(c)
	_ask(a)     # 地图屏一亮就问
	var b := _run(c)
	var d := M.new(b, Mod147Config.from({}), "S1")
	d.watch()
	var to := int(b.travel.available_moves()[0])
	t.check(_step(a, to) and _step(b, to), "out")
	_ask(a)
	t.check(_step(a, SPAWN) and _step(b, SPAWN), "back")
	_ask(a)
	t.eq(_seen(b), _seen(a), "back: same as original")
	t.eq((d.book["rows"] as Array)[-1]["added"], [], "back to a known point: nothing new")
	_scout(a, 1.6)
	_scout(b, 1.6)
	var s0 := _seen(b)
	_ask(a)
	var pv := d.preview(SPAWN)
	t.eq([_seen(a), _seen(b), d.reach()], [s0, s0, 3], "bonus at the same point: original does not recompute; neither do we")
	t.check(not pv.is_empty() and _seen(b) == s0, "preview shows %d more, writes nothing" % pv.size())
	var to2 := int(b.travel.available_moves()[0])
	t.check(_step(a, to2) and _step(b, to2), "next step")
	_ask(a)
	t.eq([_seen(b), (d.book["rows"] as Array)[-1]["reach"]], [_seen(a), 3], "next step: wider, same as original")
	# 停侦察加成：与没有加成的原版一致
	var a2 := _run(c)
	_ask(a2)     # 地图屏一亮就问
	var b2 := _run(c, 1.6)
	var d2 := M.new(b2, Mod147Config.from({"intel.scout": false}), "S1")
	d2.watch()
	var to3 := int(b2.travel.available_moves()[0])
	t.check(_step(a2, to3) and _step(b2, to3), "step")
	_ask(a2)
	t.eq([d2.reach(), _seen(b2)], [2, _seen(a2)], "scout off: base range only")


static func run_preview_random_display(t: TestCase) -> void:
	t.begin("MOD-147 · 预演不揭随机点、不动图；停辅助展示预演为空，已见更新照旧；没有视野规则 = 全见、什么都不写")
	var c := T06._content()
	var b := _run(c)
	var d := M.new(b, Mod147Config.from({}), "S1")
	d.watch()
	var m0 := _map(b)
	var s0 := _seen(b)
	for id in b.map.node_ids():
		d.preview(id)
		d.enemy_of(id)
	t.eq([_map(b), _seen(b), b.map.get_node(5).content.has("resolved_type")], [m0, s0, false], "previews and enemy views: map and seen untouched, random 5 not revealed")
	var a := _run(c)
	_ask(a)     # 地图屏一亮就问
	var b2 := _run(c)
	var d2 := M.new(b2, Mod147Config.from({"intel.display": 0}), "S1")
	d2.watch()
	t.eq([d2.preview(SPAWN), d2.cfg.reasons[Mod147Config.DISPLAY]], [[], "invalid"], "display off (non-bool): no preview")
	var to := int(b2.travel.available_moves()[0])
	t.check(_step(a, to) and _step(b2, to), "step")
	_ask(a)
	t.eq(_seen(b2), _seen(a), "display off: seen updates as original")
	var b3 := _run(c)
	b3.difficulty = null
	var d3 := M.new(b3, Mod147Config.from({}), "S1")
	d3.watch()
	t.eq([d3.active(), d3.visible(40), _seen(b3), d3.enemy_of(43).has("type")], [false, true, [], true], "no intel rule: all visible, nothing written")


static func run_load_and_runs(t: TestCase) -> void:
	t.begin("MOD-147 · 两轮存读：已见与账本接上，不重记；之后与同样存读的原版一致；两局互不串，新局从空开始")
	var c := T06._content()
	var a := _run(c)
	_ask(a)     # 地图屏一亮就问
	var b := _run(c)
	var d := M.new(b, Mod147Config.from({}), "S1")
	d.watch()
	var to := int(b.travel.available_moves()[0])
	_step(a, to)
	_step(b, to)
	_ask(a)
	var rows := (d.book["rows"] as Array).size()
	var book := d.book
	var ch := T06._ch("free_mode")
	var diff := b.difficulty
	for i in 2:
		a = RunState.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())), ch, c.items, c.enemies, c.sets)
		b = RunState.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())), ch, c.items, c.enemies, c.sets)
		for s in [a, b]:
			(s as RunState).difficulty = diff
			(s as RunState).event_defs = EventPlacer.load_all()
		book = Run.restore(JSON.parse_string(JSON.stringify(Run.save(book))))
	var d2 := M.new(b, Mod147Config.from({}), "S1", book)
	d2.watch()
	_ask(a)
	t.eq([_seen(b), (d2.book["rows"] as Array).size()], [_seen(a), rows], "after loads: same seen, no extra row")
	var to2 := int(b.travel.available_moves()[0])
	t.check(_step(a, to2) and _step(b, to2), "step after loads")
	_ask(a)
	t.eq(_seen(b), _seen(a), "after loads: same as original")
	var x := _run(c)
	var y := _run(c)
	var dx := M.new(x, Mod147Config.from({}), "X")
	var dy := M.new(y, Mod147Config.from({}), "Y")
	dx.watch()
	dy.watch()
	var sy := _seen(y)
	for i in 3:
		var mv := x.travel.available_moves()
		_step(x, int(mv[mv.size() - 1]))
	t.check(_seen(x).size() > sy.size() and _seen(y) == sy, "run X walked, run Y untouched")
	var z := _run(c, 0.0, false)
	var dz := M.new(z, Mod147Config.from({}), "Z")
	dz.watch()
	t.eq([_seen(z), dz.book["rows"]], [[], []], "new run before spawn: empty")
	t.eq(Run.restore({}), M.fresh_book(), "old save: empty book")
