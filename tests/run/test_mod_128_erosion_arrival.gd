## MOD-128 侵蚀扩散与抵达结算分开核对（[Mod128Erosion] [Mod128Field] [Mod128Run]），真实侵蚀配置（进阶十：第 18 个行动点起每 12 个推进一圈，
## 提前 4 个预警；体力按深度扣、二层起走入侵蚀物品），free_mode 种子 7（七圈）与 slice_ruins（固定图，一圈即终局）：
## 一次推进跨多圈；同点原地耗时不侵蚀物品；离开再回按走入结算；同一抵达重放与回调重入不再扣；预警次数；两轮存读；
## 暂停不动猎手、时钟、倒计时，恢复顺延不补推；关猎手侵蚀照常。每一项都和不装外壳的原侵蚀场同步对照。
extends RefCounted

const T06 := preload("res://tests/run/test_mod_06_switches.gd")
const M := preload("res://core/run/mod_128/mod128_erosion.gd")
const Run := preload("res://core/run/mod_128/mod128_run.gd")

const SEED := 7
const KIT: Array[StringName] = [&"bag_leather", &"shortsword"]


static func _diff() -> DifficultyDef:
	return load(ContentPaths.asset_file("difficulties", "ascension_10")) as DifficultyDef


static func _start(c: Dictionary, raw: Dictionary = {}, cid: String = "free_mode") -> RunState:
	var res := Mod06Run.start(T06._ch(cid), SEED, c.items, c.enemies, c.sets, Mod06Config.from(raw),
		{"difficulty": _diff(), "hunter_defs": HunterSystem.load_all(), "kit": KIT})
	var run: RunState = res.run
	run.pick_spawn(run.map.entry_ids[0])
	run.vitality.set_max(40)     # 测试要走到深层：体力放宽，两边一样
	return run


static func _gate(run: RunState, raw: Dictionary = {}, book: Dictionary = {}) -> Mod128Erosion:
	var g := M.new(run, Mod06Config.from(raw), "S1", book)
	g.install()
	return g


## 原地耗时，照 NodeEvents 的做法：先走时钟（侵蚀推进 + 脚下结算），再发 waited
static func wait(run: RunState, n: int) -> void:
	run.travel.wait(n, &"event")
	run.events.waited.emit(run.current_node(), n)


## 走到相邻、同在最外圈的点（没有就第一个相邻点）
static func _out_step(run: RunState) -> bool:
	var moves := run.travel.available_moves()
	for id in moves:
		if run.map.get_node(id).erosion_band == 0:
			return run.step_to(id)
	return not moves.is_empty() and run.step_to(moves[0])


static func _layers(run: RunState) -> Array:
	var out := []
	for inst in run.board.items():
		out.append([String(inst.def.id), ItemErosion.count(inst)])
	out.sort()
	return out


static func _state(run: RunState) -> Array:
	var e := run.travel.erosion
	return [e.eroded_bands, e.next_at_action, e.to_dict()["warned_for"], run.vitality.current, _layers(run), run.rng.index_of(ErosionField.STREAM)]


static func _warn_counter(run: RunState) -> Array:
	var n := [0]
	run.travel.erosion.warned.connect(func(_b: int, _l: int): n[0] += 1)
	return n


static func run_cross(t: TestCase) -> void:
	t.begin("MOD-128 · 一次耗时跨两圈、一步跨三圈：圈数、下次行动点、预警次数、体力与原侵蚀场一致；固定图一圈即终局")
	var c := T06._content()
	var run := _start(c)
	var ctl := _start(c)
	var g := _gate(run)
	t.check(run.travel.erosion is Mod128Field and g.installed(), "shell installed over the real ErosionField")
	var wn := _warn_counter(run)
	var wc := _warn_counter(ctl)
	wait(run, 30)
	wait(ctl, 30)
	var a: Dictionary = g.book["acts"]["30"]
	t.eq([a["from"], a["to"], a["crossed"], a["next_at"]], [-1, 1, 2, 42], "wait 30: bands -1 → 1 in one go, next at 42")
	t.eq(_state(run), _state(ctl), "same as the original field after wait 30")
	run.travel.clock.total = 41
	ctl.travel.clock.total = 41
	wait(run, 1)
	wait(ctl, 1)
	t.eq([g.read()["bands"], wn[0], g.book["warnings"]], [2, wc[0], wn[0]], "band 2 at 42; warnings counted like the original (%d)" % wn[0])
	var fx := _start(c, {}, "slice_ruins")
	var gx := _gate(fx)
	wait(fx, 18)
	t.eq([gx.read()["bands"], gx.read()["max_band"], gx.read()["total"], gx.read()["left"]], [0, 0, true, -1], "fixed map: one band, total at 18")


static func run_enter_stay(t: TestCase) -> void:
	t.begin("MOD-128 · 走入二层点侵蚀一件物品；同点原地耗时只扣体力不侵蚀物品；离开再回按走入再结算；逐步与原侵蚀场一致")
	var c := T06._content()
	var run := _start(c)
	var ctl := _start(c)
	var g := _gate(run)
	var home := run.travel.current_id
	for r in [run, ctl]:
		r.travel.clock.total = 41
	_out_step(run)
	_out_step(ctl)
	var k_in := g.settle_key(run.current_node(), true)
	var s1: Dictionary = g.book["settles"][k_in]
	t.eq([g.book["acts"]["42"]["crossed"], s1["entered"], s1["depth"], s1["vitality"], s1["items"].size()], [3, true, 2, 3, 1], "step into depth 2: three bands crossed, -3 vitality, one item eroded")
	t.eq(_state(run), _state(ctl), "same as original after entering")
	wait(run, 1)
	wait(ctl, 1)
	var s2: Dictionary = g.book["settles"][g.settle_key(run.current_node(), false)]
	t.eq([s2["entered"], s2["vitality"], s2["items"], s2["detail"].get("eroded", [])], [false, 3, [], []], "wait on the spot: vitality only, no item erosion")
	t.eq(_state(run), _state(ctl), "same as original after waiting")
	t.check(run.step_to(home) and ctl.step_to(home), "step back to the start point")
	var s3: Dictionary = g.book["settles"][g.settle_key(run.current_node(), true)]
	t.eq([s3["entered"], s3["node"], s3["items"].size()], [true, home, 1], "leave and come back: settled again as entered")
	t.eq(_state(run), _state(ctl), "same as original after coming back")
	var hit: Dictionary = s1["items"][0]
	t.eq([hit["from"] + 1, hit["to"], hit["destroyed"]], [hit["to"], hit["to"], false], "receipt lists uid %d layers %d → %d" % [hit["uid"], hit["from"], hit["to"]])


static func run_replay(t: TestCase) -> void:
	t.begin("MOD-128 · 同一抵达重放、同一行动点再推进、效果回调里再叫结算：都不再扣、不再掷；原侵蚀场重放会再扣一次")
	var c := T06._content()
	var run := _start(c)
	var ctl := _start(c)
	var g := _gate(run)
	for r in [run, ctl]:
		r.travel.clock.total = 41
		_out_step(r)
	var before := _state(run)
	run.travel.erosion.settle(run.current_node(), true)
	run.travel.erosion.on_action(run.travel.clock, run.map)
	t.eq([_state(run), g.book["replays"], g.book["dups"]], [before, 1, 1], "replayed settle + repeated advance: nothing changes")
	var cv := ctl.vitality.current
	ctl.travel.erosion.settle(ctl.current_node(), true)
	t.check(ctl.vitality.current < cv, "control: the original settles the same arrival twice (%d → %d)" % [cv, ctl.vitality.current])
	var field := run.travel.erosion
	var node := run.current_node()
	field.applied.connect(func(_n: MapNode, _d: Dictionary): field.settle(node, true), CONNECT_ONE_SHOT)
	wait(run, 1)
	var after := run.vitality.current
	t.eq([g.book["reentries"], before[3] - after], [1, 3], "callback re-entry refused: one wait = one settle (-3)")


static func _reload(run: RunState, c: Dictionary) -> RunState:
	var snap: Dictionary = run.module_inputs[Mod06Run.INPUT]
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), T06._ch("free_mode"), c.items, c.enemies, c.sets)
	back.difficulty = _diff()
	back.hunter_defs = HunterSystem.load_all()
	back.install_modules()
	Mod06Run.restore(back, snap)
	return back


static func run_load(t: TestCase) -> void:
	t.begin("MOD-128 · 两轮存读：圈数、下次行动点、预警、体力、物品层数与账本照旧；读档后同一抵达仍是重放；接着推进与不存档一致")
	var c := T06._content()
	var run := _start(c)
	var ctl := _start(c)
	var g := _gate(run)
	for r in [run, ctl]:
		r.travel.clock.total = 41
		_out_step(r)
	var cur := run
	var gate := g
	for rnd in 2:
		var view := gate.read()
		var st := _state(cur)
		var back := _reload(cur, c)
		var g2 := M.new(back, Mod06Config.from({}), "S1", Run.restore(JSON.parse_string(JSON.stringify(Run.save(gate.book)))))
		g2.install()
		t.eq([g2.read(), _state(back)], [view, st], "round %d: erosion and items identical after load" % (rnd + 1))
		back.travel.erosion.settle(back.current_node(), true)
		t.eq([g2.book["replays"], _state(back)], [int(gate.book["replays"]) + 1, st], "round %d: the saved arrival replays as a no-op" % (rnd + 1))
		cur = back
		gate = g2
	wait(cur, 1)
	wait(ctl, 1)
	t.eq(_state(cur)[0], _state(ctl)[0], "after two loads, the next wait matches the unsaved run (bands)")
	t.eq(_state(cur).slice(1, 5), _state(ctl).slice(1, 5), "after two loads, next point, warning, vitality, items match")
	t.eq(Run.restore({}), M.fresh_book(), "old save: empty book")


static func run_pause_off(t: TestCase) -> void:
	t.begin("MOD-128 · 暂停侵蚀：猎手、时钟、倒计时与对照一致；恢复后下次推进点顺延 20、不补推；关猎手侵蚀照常")
	var c := T06._content()
	var run := _start(c)
	var ctl := _start(c)
	var g := _gate(run)
	wait(run, 10)
	wait(ctl, 10)
	g.paused = true
	for i in 4:
		wait(run, 5)
		wait(ctl, 5)
	var hs := func(r: RunState) -> Array:
		var out := [r.rng.index_of(HunterSystem.STREAM)]
		for h in r.hunters.hunters:
			out.append([h.uid, h.node_id])
		return out
	var cd := func(r: RunState) -> int:
		return (r.module(CountdownModule.ID) as CountdownModule).left()
	t.eq([hs.call(run), run.travel.clock.total, cd.call(run)], [hs.call(ctl), ctl.travel.clock.total, cd.call(ctl)], "paused: hunters, clock, countdown as control")
	t.eq([g.read()["bands"], g.read()["paused_actions"], _state(ctl)[0]], [-1, 20, 1], "paused 20 actions: still no band (control already at band 1)")
	g.paused = false
	wait(run, 1)
	t.eq([g.read()["bands"], g.read()["next_at"], g.read()["shifted"]], [-1, 38, 20], "resume at 31: next band shifted 18 → 38, no catch-up")
	run.travel.clock.total = 37
	wait(run, 1)
	t.eq(g.read()["bands"], 0, "band 0 arrives at 38")
	var off := _start(c, {"map.hunters": false})
	var on := _start(c)
	var go := _gate(off, {"map.hunters": false})
	for r in [off, on]:
		wait(r, 30)
	t.eq([off.hunters, go.installed(), _state(off)], [null, true, _state(on)], "hunters off: erosion spreads exactly as with hunters")
	var no := _start(c, {"map.erosion": false})
	var gn := _gate(no, {"map.erosion": false})
	wait(no, 30)
	t.eq([no.travel.erosion, gn.installed(), gn.read()["installed"], gn.preview(no.current_node())["eroded"]], [null, false, false, false], "erosion off: nothing installed")


static func run_preview(t: TestCase) -> void:
	t.begin("MOD-128 · 只读预览：深度与走入 / 待着各会触发的效果，不掷随机数")
	var c := T06._content()
	var run := _start(c)
	var g := _gate(run)
	run.travel.clock.total = 41
	wait(run, 1)
	var rng := run.rng.index_of(ErosionField.STREAM)
	var p := g.preview(run.current_node())
	t.eq([p["eroded"], p["depth"], p["entered"], p["stay"], run.rng.index_of(ErosionField.STREAM)],
		[true, 2, ["ErodeSpendVitality", "ErodeItemLayer"], ["ErodeSpendVitality"], rng], "depth 2: enter = vitality + item, stay = vitality only")
