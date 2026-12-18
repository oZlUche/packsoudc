## MOD-127 猎手移动与抵达遭遇的交接（[Mod127Step] [Mod127Hunters] [Mod127Run]），真实猎手配置（进阶十 + hunter_1/2 定义，free_mode 种子 7）：
## 只读感知不动状态与随机数；真走一步出现、重复通知不再移动不再生成（原系统对照会再走一回合）；同点原地耗时两次算两步；
## 出现门槛与出现那一步不追击；冷却、相邻开打与移交身份；移交前后两轮存读；暂停不误停侵蚀与时钟、恢复不补追；关猎手不动普通敌人。
extends RefCounted

const T06 := preload("res://tests/run/test_mod_06_switches.gd")
const M := preload("res://core/run/mod_127/mod127_step.gd")
const Run := preload("res://core/run/mod_127/mod127_run.gd")

const SEED := 7


static func _diff(after: int = 0, chase: int = 0) -> DifficultyDef:
	var d := load(ContentPaths.asset_file("difficulties", "ascension_10")) as DifficultyDef
	if after == 0 and chase == 0:
		return d
	d = d.duplicate(true) as DifficultyDef
	d.hunter_chase_percent = chase
	for m in d.mechanics:
		if m is HunterMechanic:
			(m as HunterMechanic).spawn_after_steps = after
	return d


static func _start(c: Dictionary, raw: Dictionary = {}, diff: DifficultyDef = null) -> RunState:
	var res := Mod06Run.start(T06._ch("free_mode"), SEED, c.items, c.enemies, c.sets, Mod06Config.from(raw),
		{"difficulty": diff if diff != null else _diff(), "hunter_defs": HunterSystem.load_all()})
	var run: RunState = res.run
	run.pick_spawn(run.map.entry_ids[0])
	return run


static func _gate(run: RunState, raw: Dictionary = {}, book: Dictionary = {}) -> Mod127Step:
	var g := M.new(run, Mod06Config.from(raw), "S1", book)
	g.install()
	return g


## 原地耗时，照 NodeEvents 的做法：先走时钟，再发 waited（RunState 接成猎手回合）
static func wait(run: RunState, n: int) -> void:
	run.travel.wait(n, &"event")
	run.events.waited.emit(run.current_node(), n)


static func _step(run: RunState) -> bool:
	var moves := run.travel.available_moves()
	return not moves.is_empty() and run.step_to(moves[0])


static func _where(run: RunState) -> Array:
	var out := []
	for h in run.hunters.hunters:
		out.append([h.uid, h.node_id, h.alive, h.cooldown, h.sensed])
	return out


## 让第一只猎手站到玩家相邻的点上（整张图都是领地）
static func _adjacent(run: RunState) -> Hunter:
	var h: Hunter = run.hunters.alive()[0]
	h.territory = [] as Array[int]
	var moves := run.travel.available_moves()
	h.node_id = moves[0]
	h.sensed = false
	return h


static func run_sense_step(t: TestCase) -> void:
	t.begin("MOD-127 · 只读感知不动状态与随机数；真走一步出现；重复通知不移动不生成；同点耗时两次是两步")
	var c := T06._content()
	var run := _start(c)
	var g := _gate(run)
	t.check(run.hunters is Mod127Hunters and g.installed(), "shell installed over the real HunterSystem")
	var s0 := g.sense()
	t.eq([s0["spawned"], s0["hunters"], s0["rng"]], [false, [], 0], "before the first step: nobody spawned, rng untouched")
	t.check(_step(run), "real step (RunState.step_to)")
	var r1 := g.receipt(g.seq())
	t.eq([r1.get("spawned_now"), r1.get("born"), r1.get("chased", {}).values()], [true, 1, [0]], "first step: one hunter born, no chase on the spawn step")
	var before := JSON.stringify(run.hunters.to_dict())
	var rng := run.rng.index_of(HunterSystem.STREAM)
	for i in 3:
		g.sense()
	t.eq([JSON.stringify(run.hunters.to_dict()), run.rng.index_of(HunterSystem.STREAM)], [before, rng], "sense x3: hunters and rng unchanged")
	run.hunters.on_player_step()
	run.hunters.on_player_step()
	t.eq([JSON.stringify(run.hunters.to_dict()), run.rng.index_of(HunterSystem.STREAM), g.book["dups"], run.hunters.hunters.size()], [before, rng, 2, 1],
		"duplicate notices x2: no move, no spawn, no rng")
	var ctl := _start(c)
	_step(ctl)
	var ctl_rng := ctl.rng.index_of(HunterSystem.STREAM)
	ctl.hunters.on_player_step()
	t.check(ctl.rng.index_of(HunterSystem.STREAM) > ctl_rng, "control without shell: the same duplicate runs a second hunter turn")
	var at := run.travel.current_id
	wait(run, 1)
	var k1 := g.seq()
	wait(run, 1)
	var k2 := g.seq()
	t.eq([k1 != k2, run.travel.current_id, g.book["steps"].size()], [true, at, 3], "same node, two waits: two steps on record")
	var s1 := g.sense()
	var h0: Dictionary = s1["hunters"][0]
	t.eq([h0["uid"], h0["def"], s1["rng"]], [1, "hunter_1", run.rng.index_of(HunterSystem.STREAM)], "sense row: uid, def, rng index")


static func run_threshold(t: TestCase) -> void:
	t.begin("MOD-127 · 出现门槛 3 步；出现那一步不追击（追击 100%），之后才多走")
	var c := T06._content()
	var run := _start(c, {}, _diff(3, 100))
	var g := _gate(run)
	var born := []
	for i in 4:
		_step(run)
		var r := g.receipt(g.seq())
		born.append([r.get("spawned_now"), r.get("born")])
	t.eq(born, [[false, 0], [false, 0], [true, 1], [false, 0]], "spawn exactly on step 3")
	var steps: Array = g.book["steps"].values()
	t.eq([steps[2]["chased"].values(), steps[2]["moved"].values()], [[0], [0]], "spawn step: no chase, no move")
	var h: Hunter = run.hunters.alive()[0]
	_step(run)
	t.check(h.chased > 0, "after the spawn step: extra chase steps happen (chased %d)" % h.chased)


static func run_engage(t: TestCase) -> void:
	t.begin("MOD-127 · 冷却一步不动不打；相邻追上开打前事件屏；移交身份与原选项；重复通知与空闲再问不重复遭遇")
	var c := T06._content()
	var run := _start(c)
	var g := _gate(run)
	_step(run)
	var h := _adjacent(run)
	h.cooldown = 1
	var spot := h.node_id
	wait(run, 1)
	t.eq([h.node_id, h.cooldown, run.events.pending], [spot, 0, {}], "cooldown 1: stays, no fight")
	wait(run, 1)
	var ho := g.handoff()
	t.eq([h.node_id, ho["ok"], ho["uid"], ho["def"], ho["known"], ho["count"]], [run.travel.current_id, true, h.uid, "hunter_1", true, 1], "adjacent: caught, hunter event pending")
	var opt := run.hunters.loss_option_of(h)
	var ev := run.hunters._encounter_def(run.hunters.def_of(h), opt)
	var labels := []
	for o in ev.options:
		labels.append(o.label)
	t.eq([ho["event"], ho["loss"], ho["options"]], [String(ev.id), String(opt.id), labels], "same event and options as the original encounter screen")
	run.hunters.on_player_step()
	t.eq([run.poke_hunters(), g.encounters_of(h.uid), g.book["dups"]], [false, 1, 1], "duplicate notice + poke while pending: still one encounter")
	var ctl := _start(c)
	_step(ctl)
	var ch := _adjacent(ctl)
	ch.cooldown = 1
	wait(ctl, 1)
	wait(ctl, 1)
	t.eq([int(ctl.events.pending.get("hunter", -1)), String(ctl.events.pending.get("event", ""))], [ch.uid, ho["event"]], "control without shell: same pending encounter")


static func _reload(run: RunState, c: Dictionary, diff: DifficultyDef) -> RunState:
	var snap: Dictionary = run.module_inputs[Mod06Run.INPUT]
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), T06._ch("free_mode"), c.items, c.enemies, c.sets)
	back.difficulty = diff
	back.hunter_defs = HunterSystem.load_all()
	back.install_modules()
	Mod06Run.restore(back, snap)
	return back


static func run_load(t: TestCase) -> void:
	t.begin("MOD-127 · 移交前、移交后各存读两轮：UID、位置、感知、随机状态、遭遇次数照旧；读档后的重复通知仍不走")
	var c := T06._content()
	var diff := _diff()
	var run := _start(c, {}, diff)
	var g := _gate(run)
	_step(run)
	wait(run, 1)
	var cur := run
	var gate := g
	for rnd in 2:
		var view := gate.sense()
		var back := _reload(cur, c, diff)
		var g2 := M.new(back, Mod06Config.from({}), "S1", Run.restore(JSON.parse_string(JSON.stringify(Run.save(gate.book)))))
		g2.install()
		t.eq(g2.sense(), view, "before handoff, round %d: sense identical" % (rnd + 1))
		back.hunters.on_player_step()
		t.eq([g2.book["dups"], g2.sense()["rng"]], [int(gate.book["dups"]) + 1, view["rng"]], "round %d: repeated notice after load is a dup" % (rnd + 1))
		cur = back
		gate = g2
	var h := _adjacent(cur)
	wait(cur, 1)
	var ho := gate.handoff()
	t.check(ho["ok"], "caught before saving")
	for rnd in 2:
		var view := gate.sense()
		var back := _reload(cur, c, diff)
		var g2 := M.new(back, Mod06Config.from({}), "S1", Run.restore(JSON.parse_string(JSON.stringify(Run.save(gate.book)))))
		g2.install()
		var ho2 := g2.handoff()
		t.eq([ho2["ok"], ho2["uid"], ho2["def"], ho2["loss"], ho2["event"], ho2["options"], ho2["known"], ho2["count"]],
			[true, h.uid, ho["def"], ho["loss"], ho["event"], ho["options"], true, 1], "after handoff, round %d: same hunter identity and options" % (rnd + 1))
		t.eq(g2.sense(), view, "after handoff, round %d: sense identical" % (rnd + 1))
		cur = back
		gate = g2
	t.check(cur.events.choose(0), "fight still chosen through the original screen after two loads")
	t.eq(Run.restore({}), M.fresh_book(), "old save: empty book")


static func run_pause_off(t: TestCase) -> void:
	t.begin("MOD-127 · 暂停：猎手不动不打，侵蚀与时钟照走；恢复只走一回合不补追；关猎手：侵蚀、时钟、普通敌人不变")
	var c := T06._content()
	var run := _start(c)
	var ctl := _start(c)
	var g := _gate(run)
	_step(run)
	_step(ctl)
	g.paused = true
	var spot := _where(run)
	var rng := run.rng.index_of(HunterSystem.STREAM)
	for i in 3:
		wait(run, 2)
		wait(ctl, 2)
	t.eq([_where(run), run.rng.index_of(HunterSystem.STREAM), g.book["skipped"]], [spot, rng, 3], "paused x3: frozen, rng untouched")
	t.eq([run.travel.clock.total, run.travel.erosion.to_dict()], [ctl.travel.clock.total, ctl.travel.erosion.to_dict()], "erosion and clock same as the unpaused control")
	var h := _adjacent(run)
	run.poke_hunters()
	h.node_id = run.travel.current_id
	t.eq([run.poke_hunters(), run.events.pending], [false, {}], "paused: standing on the player still no fight")
	h.node_id = spot[0][1]
	g.paused = false
	var moved := h.moved
	wait(run, 1)
	t.check(h.moved - moved <= 1 and run.rng.index_of(HunterSystem.STREAM) - rng <= 2, "resume: one turn only, no catch-up (moved %d)" % (h.moved - moved))
	var off := _start(c, {"map.hunters": false})
	var g_off := _gate(off, {"map.hunters": false})
	_step(off)
	wait(off, 3)
	t.eq([off.hunters, g_off.installed(), g_off.sense()["installed"], g_off.handoff()["why"]], [null, false, false, M.X_OFF], "hunters off: nothing installed")
	var on := _start(c)
	_step(on)
	wait(on, 3)
	t.eq([off.travel.clock.total, off.travel.erosion.to_dict()], [on.travel.clock.total, on.travel.erosion.to_dict()], "hunters off: erosion and clock as with hunters")
	var enemies := func(r: RunState) -> Array:
		var out := []
		for id in r.map.node_ids():
			var n := r.map.get_node(id)
			if n.type == &"battle" or n.type == &"elite" or n.content.has("strength"):
				out.append([id, String(n.type), str(n.content.get("strength", "")), str(n.content.get("enemy", ""))])
		return out
	var e_off: Array = enemies.call(off)
	t.check(e_off.size() > 0, "battle points exist (%d)" % e_off.size())
	t.eq(e_off, enemies.call(on), "hunters off: ordinary enemy points unchanged")
