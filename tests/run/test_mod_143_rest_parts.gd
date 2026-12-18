## MOD-143 休息点各次机会与离点状态（[Mod143Rest] [Mod143Config] [Mod143Run]），真实 RunState（free_mode 种子 7）：
## 从 18 号走进 19 号休息点（rest_default）。真实部分：进点、休息、离返、存读；模拟部分：奉神（has_faith 钩子）、
## 神坛用掉（原 use_altar，神坛屏里献祭那一步）、关神坛屏后回营地（原 handle，GameFlow 关屏时调）。逐步与原 choose 对照。
extends RefCounted

const T06 := preload("res://tests/run/test_mod_06_switches.gd")
const M := preload("res://core/run/mod_143/mod143_rest.gd")
const Run := preload("res://core/run/mod_143/mod143_run.gd")

const SEED := 7
const REST := 19
const NEAR := 18


static func _run(c: Dictionary, vit: int, faith: bool) -> RunState:
	var res := Mod06Run.start(T06._ch("free_mode"), SEED, c.items, c.enemies, c.sets, Mod06Config.from({}))
	var run: RunState = res.run
	run.event_defs = EventPlacer.load_all()
	run.pick_spawn(6)
	run.vitality.current = vit
	if faith:
		_faith(run)
	run.travel.current_id = NEAR
	run.step_to(REST)
	return run


## 模拟：奉着一位神（联系正常）
static func _faith(run: RunState) -> void:
	run.events.hooks.register(&"has_faith", func() -> bool: return true)


static func _desk(run: RunState, raw: Dictionary = {}, book: Dictionary = {}) -> Mod143Rest:
	return M.new(run, Mod143Config.from(raw), "S1", book)


static func _at(v: Dictionary, role: String) -> int:
	for o in v["options"]:
		if String(o["role"]) == role:
			return int(o["i"])
	return -1


static func _facts(run: RunState) -> Dictionary:
	return M.new(run, null, "S1")._facts(run.map.get_node(REST))


static func _go(d: Mod143Rest, role: String, req: String) -> Dictionary:
	var v := d.view()
	return d.go(d.pick(v, _at(v, role)), req)


static func run_rest(t: TestCase) -> void:
	t.begin("MOD-143 · 通用休息：体力不足 / 满，没奉神；预览不动；只调一次原 choose，回复量、rested、走过与原版一致")
	var c := T06._content()
	for vit in [2, 5]:
		var a := _run(c, vit, false)
		var b := _run(c, vit, false)
		var d := _desk(b)
		var f0 := _facts(b)
		var v := d.view()
		t.eq([v["why"], v["event"], v["rest_gain"], v["finish_after_rest"], v["facts"]["remaining"], _facts(b)],
			["", "rest_default", 1 if vit < 5 else 0, true, ["rest", "forge"], f0], "vit %d: view, nothing moved" % vit)
		var r := d.go(d.pick(v, _at(v, "rest")), "r1")
		t.check(a.events.choose(_at(v, "rest")), "original rest")
		var rc: Dictionary = r["receipt"]
		t.eq(rc["after"], _facts(a), "vit %d: same as original" % vit)
		t.eq([rc["restored"], rc["rested"], rc["before"]["visited"], rc["after"]["visited"], rc["after"]["remaining"]],
			[1 if vit < 5 else 0, 1, false, true, ["forge"]], "vit %d: restored, rested once, no altar = point done, forge kept" % vit)


static func run_faith_orders(t: TestCase) -> void:
	t.begin("MOD-143 · 奉神：先休息后神坛 / 先神坛后休息，两种顺序都在两份用完才走过；回访只剩没用的那份")
	var c := T06._content()
	var finals: Array = []
	for order in ["rest_first", "altar_first"]:
		var a := _run(c, 2, true)
		var b := _run(c, 2, true)
		var d := _desk(b)
		var na := a.map.get_node(REST)
		var nb := b.map.get_node(REST)
		if order == "rest_first":
			var v := d.view()
			t.eq([v["finish_after_rest"], v["facts"]["remaining"]], [false, ["rest", "altar", "forge"]], "faith: rest alone won't finish")
			var r := _go(d, "rest", "o1")
			t.check(a.events.choose(_at(v, "rest")), "original rest")
			t.eq([r["receipt"]["after"], r["receipt"]["after"]["visited"], r["receipt"]["after"]["remaining"]], [_facts(a), false, ["altar", "forge"]],
				"after rest: not done, altar left")
			# 回访：走开再回来，原事件再弹，休息那一项锁着
			t.check(b.step_to(NEAR) and a.step_to(NEAR) and b.step_to(REST) and a.step_to(REST), "leave and come back")
			var v2 := d.view()
			t.eq([v2["why"], (v2["options"] as Array)[_at(v2, "rest")]["ok"], (v2["options"] as Array)[_at(v2, "altar")]["ok"], v2["facts"]["remaining"]],
				["", false, true, ["altar", "forge"]], "revisit: rest locked by original, altar open")
			var ra := _go(d, "altar", "o2")
			t.check(a.events.choose(_at(v2, "altar")), "original opens altar")
			t.eq([ra["receipt"]["role"], ra["receipt"]["after"]["visited"]], ["altar", false], "altar screen opened; not done yet")
			b.events.use_altar(nb)     # 模拟：神坛屏里献祭
			a.events.use_altar(na)
		else:
			var v := d.view()
			var ra := d.go(d.pick(v, _at(v, "altar")), "o1")
			t.check(a.events.choose(_at(v, "altar")), "original opens altar")
			t.eq(ra["receipt"]["after"]["visited"], false, "altar opened")
			b.events.use_altar(nb)
			a.events.use_altar(na)
			b.events.handle(nb)     # 模拟：关神坛屏回营地
			a.events.handle(na)
			var v2 := d.view()
			t.eq([v2["finish_after_rest"], (v2["options"] as Array)[_at(v2, "altar")]["ok"]], [true, false], "altar used: rest now finishes")
			var r := _go(d, "rest", "o2")
			t.check(a.events.choose(_at(v2, "rest")), "original rest")
			t.eq(r["receipt"]["after"], _facts(a), "same as original")
		t.eq([nb.is_visited(), M.parts_of(nb)["rest"], M.parts_of(nb)["altar"]], [true, true, true], "%s: both used, point done" % order)
		t.eq(_facts(b), _facts(a), "%s: same as original" % order)
		finals.append([_facts(b)["parts"], _facts(b)["visited"], _facts(b)["vit"]])
	t.eq(finals[0], finals[1], "both orders end the same")


static func run_switches(t: TestCase) -> void:
	t.begin("MOD-143 · 关休息：拒且不动，神坛 / 铸炉 / 离开照旧；关神坛和铸炉：休息照旧，离开永远可选，人能走")
	var c := T06._content()
	var b := _run(c, 2, true)
	var d := _desk(b, {"rest.restore": false})
	var v := d.view()
	var f0 := _facts(b)
	var r := d.go(d.pick(v, _at(v, "rest")), "s1")
	t.eq([r["ok"], r["why"], _facts(b)], [false, M.X_OFF, f0], "rest off: refused, nothing moved")
	t.eq([(v["options"] as Array)[_at(v, "altar")]["ok"], (v["options"] as Array)[_at(v, "forge")]["ok"], (v["options"] as Array)[_at(v, "leave")]["ok"]],
		[true, true, true], "rest off: altar, forge, leave open")
	var rl := d.go(d.pick(v, _at(v, "leave")), "s2")
	t.eq([rl["ok"], M.parts_of(b.map.get_node(REST)), rl["receipt"]["after"]["visited"]],
		[true, {"rest": false, "altar": false, "forge": false, "fletch": false}, false], "leave: nothing used")
	var b2 := _run(c, 2, true)
	var d2 := _desk(b2, {"rest.altar": false, "rest.forge": "x"})
	t.eq(d2.cfg.query()["rest.forge"], [false, "invalid"], "non-bool stops only forge")
	var v2 := d2.view()
	t.eq([(v2["options"] as Array)[_at(v2, "altar")]["ok"], (v2["options"] as Array)[_at(v2, "forge")]["ok"], (v2["options"] as Array)[_at(v2, "leave")]["ok"],
		(v2["options"] as Array)[_at(v2, "rest")]["ok"]], [false, false, true, true], "altar/forge off, leave and rest open")
	t.eq(d2.go(d2.pick(v2, _at(v2, "forge")), "s3")["why"], M.X_OFF, "forge refused")
	var r2 := _go(d2, "rest", "s4")
	t.eq([r2["receipt"]["restored"], r2["receipt"]["after"]["visited"]], [1, false], "rest works; altar unused (original rule) so not done")
	t.check(b2.step_to(NEAR), "player can still walk away")


static func run_replay_and_load(t: TestCase) -> void:
	t.begin("MOD-143 · 回调里再调 = busy；同号重放不再休息；号换凭据拒；用后旧凭据过期；两轮存读后回访与原版一致")
	var c := T06._content()
	var a := _run(c, 2, true)
	var b := _run(c, 2, true)
	var d := _desk(b)
	var v := d.view()
	var tk := d.pick(v, _at(v, "rest"))
	var inner := {}
	var poke := func(_n: MapNode, _g: int) -> void:
		inner["r"] = d.go(tk, "inner")
	b.events.rested.connect(poke)
	var r := d.go(tk, "q1")
	b.events.rested.disconnect(poke)
	t.check(a.events.choose(_at(v, "rest")), "original rest")
	t.eq([inner["r"]["why"], r["receipt"]["rested"], _facts(b)], [M.X_BUSY, 1, _facts(a)], "re-entry refused; once")
	t.eq([d.go(tk, "q1")["why"], b.vitality.current], [M.X_REPLAY, a.vitality.current], "replay: no second rest")
	t.eq(d.go(d.pick(v, _at(v, "leave")), "q1")["why"], M.X_REQ_REUSED, "same req other ticket")
	t.eq(d.go(tk, "q2")["why"], M.X_STALE, "used: old ticket stale")
	var book := d.book
	var ch := T06._ch("free_mode")
	t.check(a.step_to(NEAR) and b.step_to(NEAR), "leave")
	for i in 2:
		a = RunState.from_dict(a.to_dict(), ch, c.items, c.enemies, c.sets)
		b = RunState.from_dict(b.to_dict(), ch, c.items, c.enemies, c.sets)
		for run in [a, b]:
			(run as RunState).event_defs = EventPlacer.load_all()
			_faith(run)
		book = Run.restore(Run.save(book))
	var d2 := _desk(b, {}, book)
	t.eq(d2.go(tk, "q1")["why"], M.X_REPLAY, "receipt survives load")
	t.check(a.step_to(REST) and b.step_to(REST), "come back after loads")
	var v2 := d2.view()
	t.eq([v2["facts"], (v2["options"] as Array)[_at(v2, "rest")]["ok"]], [_facts(a), false], "after loads: parts kept, rest locked")
	var ra := d2.go(d2.pick(v2, _at(v2, "altar")), "q3")
	t.check(a.events.choose(_at(v2, "altar")), "original altar")
	t.eq(ra["receipt"]["after"], _facts(a), "same as original after loads")
	t.eq(Run.restore({}), M.fresh_book(), "old save: empty book")
