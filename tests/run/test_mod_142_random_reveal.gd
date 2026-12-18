## MOD-142 随机节点首次揭晓与再访（[Mod142Reveal] [Mod142Run]），真实 RunState（free_mode 种子 7，出生 6 号）：
## 随机点 5（邻 6，全开揭成搜索）、20（邻 19，相邻禁排休息，全开揭成宝箱）、43（邻 37，揭成战斗）。逐步与原 step_to 对照。
extends RefCounted

const T06 := preload("res://tests/run/test_mod_06_switches.gd")
const M := preload("res://core/run/mod_142/mod142_reveal.gd")
const Run := preload("res://core/run/mod_142/mod142_run.gd")

const SEED := 7
const SPAWN := 6


static func _run(c: Dictionary) -> RunState:
	var res := Mod06Run.start(T06._ch("free_mode"), SEED, c.items, c.enemies, c.sets, Mod06Config.from({}))
	var run: RunState = res.run
	run.event_defs = EventPlacer.load_all()
	run.pick_spawn(SPAWN)
	return run


## 原版对照：节点事件一直用关掉那几项的规则副本（现有关闭策略）
static func _ctl(c: Dictionary, raw: Dictionary = {}) -> RunState:
	var run := _run(c)
	run.events.rules = Mod06RulesView.node_rules(run.events.rules, Mod06Config.from(raw))
	return run


static func _desk(run: RunState, raw: Dictionary = {}, book: Dictionary = {}) -> Mod142Reveal:
	return M.new(run, Mod06Config.from(raw), "S1", book)


static func _node(run: RunState, id: int) -> String:
	return JSON.stringify(run.map.get_node(id).content, "", true)


## 整张图的点内容（别的点不该被动）
static func _map(run: RunState) -> String:
	var all := {}
	for id in run.map.node_ids():
		all[str(id)] = run.map.get_node(id).content
	return JSON.stringify(all, "", true).sha256_text()


static func _state(run: RunState, id: int) -> Array:
	var n := run.map.get_node(id)
	return [_node(run, id), JSON.stringify(run.events.pending), run.travel.clock.total, run.travel.current_id, n.is_visited(),
		run.events.current_search != null]


static func run_parity(t: TestCase) -> void:
	t.begin("MOD-142 · 全开：预查不给结果、不动点；首次进入只调一次原 step_to，类型、敌人 / 宝箱 / 事件初始化与原版一致")
	var c := T06._content()
	for spec in [[SPAWN, 5, "search"], [19, 20, "chest"], [37, 43, "battle"]]:
		var a := _run(c)
		var b := _run(c)
		var from := int(spec[0])
		var id := int(spec[1])
		a.travel.current_id = from
		b.travel.current_id = from
		var desk := _desk(b)
		var before := _node(b, id)
		var p := desk.peek(id)
		t.eq([p["state"], p["type"], _node(b, id)], ["hidden", "", before], "%d: peek hides the result, touches nothing" % id)
		t.check(not (p["candidates"] as Array).is_empty() and (p["candidates"] as Array).has(spec[2]), "%d: candidates %s" % [id, p["candidates"]])
		var rules0 := b.events.rules
		var r := desk.go(id, "g%d" % id)
		t.check(a.step_to(id), "original steps to %d" % id)
		t.eq(_state(b, id), _state(a, id), "%d: node, pending, clock, place same as original" % id)
		t.eq(_map(b), _map(a), "%d: whole map content same as original" % id)
		var rc: Dictionary = r["receipt"]
		t.eq([rc["kind"], rc["type"], rc["reveals"]], [M.K_REVEAL, spec[2], 1], "%d: revealed once as %s" % [id, spec[2]])
		t.check((rc["added"] as Array).has("resolved_type"), "%d: init keys %s" % [id, rc["added"]])
		t.eq(desk.reveal_of(id)["type"], spec[2], "%d: first reveal recorded" % id)
		if spec[2] == "battle":
			t.check(EnemyKit.has_enemy(b.map.get_node(id).content), "battle: enemy built by original reveal")
		if spec[2] == "chest":
			t.check(not ChestPlacer.chest_of(b.map.get_node(id)).is_empty(), "chest: chest rolled by original reveal")
		t.check(b.events.rules == rules0, "%d: host rules restored" % id)


static func run_off(t: TestCase) -> void:
	t.begin("MOD-142 · 关项：候选去掉关掉的类型和相邻禁排；首次揭晓与用规则副本的原版一致；关项回不来；普通定型节点不受影响")
	var c := T06._content()
	for spec in [[SPAWN, 5, {"map.search": false}, "search"], [19, 20, {"map.chest": false}, "chest"],
			[19, 20, {"map.chest": false, "map.events": false, "map.shop": false, "map.search": false}, "chest"]]:
		var raw: Dictionary = spec[2]
		var a := _ctl(c, raw)
		var b := _run(c)
		var from := int(spec[0])
		var id := int(spec[1])
		a.travel.current_id = from
		b.travel.current_id = from
		var desk := _desk(b, raw)
		var p := desk.peek(id)
		t.check(not (p["candidates"] as Array).has(spec[3]), "%d %s: %s not a candidate (%s)" % [id, raw.keys(), spec[3], p["candidates"]])
		for k in p["near"]:
			t.check(not (p["candidates"] as Array).has(k), "%d: adjacent-forbidden %s not a candidate" % [id, k])
		var r := desk.go(id, "o1")
		t.check(a.step_to(id), "original with the rules copy")
		var rc: Dictionary = r["receipt"]
		t.eq(_state(b, id), _state(a, id), "%d %s: same as original with the closing policy" % [id, raw.keys()])
		t.check(rc["type"] != spec[3] and (p["candidates"] as Array).has(rc["type"]), "%d: revealed %s, from candidates" % [id, rc["type"]])
	var a2 := _run(c)
	var b2 := _run(c)
	var plain := -1
	for nb in b2.map.neighbors(SPAWN):
		if b2.map.get_node(nb).type != &"random":
			plain = nb
			break
	var d2 := _desk(b2, {"map.search": false})
	t.eq(d2.peek(plain)["state"], M.K_PLAIN, "fixed node %d: plain" % plain)
	var r2 := d2.go(plain, "f1")
	t.check(a2.step_to(plain), "original fixed node")
	t.eq([r2["receipt"]["kind"], r2["receipt"]["reveals"], _state(b2, plain)], [M.K_PLAIN, 0, _state(a2, plain)], "fixed node unaffected")


static func run_revisit(t: TestCase) -> void:
	t.begin("MOD-142 · 离返再访沿用原类型不重抽；同号重放不再走；号换目标拒；走的那一下里再调 = busy")
	var c := T06._content()
	var a := _run(c)
	var b := _run(c)
	var desk := _desk(b)
	var inner := {}
	var poke := func(_n: MapNode, _t: StringName) -> void:
		inner["r"] = desk.go(SPAWN, "inner")
	b.events.revealed.connect(poke)
	var r := desk.go(5, "v1")
	b.events.revealed.disconnect(poke)
	t.check(a.step_to(5), "original 5")
	t.eq([inner["r"]["why"], r["receipt"]["type"], _state(b, 5)], [M.X_BUSY, "search", _state(a, 5)], "re-entry refused; reveal as original")
	t.eq([desk.go(5, "v1")["why"], b.travel.clock.total], [M.X_REPLAY, a.travel.clock.total], "same req: replay, no step")
	t.eq(desk.go(SPAWN, "v1")["why"], M.X_REQ_REUSED, "same req other target: refused")
	var rec := desk.reveal_of(5).duplicate(true)
	t.check(desk.go(SPAWN, "v2")["ok"] and a.step_to(SPAWN), "leave to 6")
	var r3 := desk.go(5, "v3")
	t.check(a.step_to(5), "original back to 5")
	t.eq([r3["receipt"]["kind"], r3["receipt"]["type"], r3["receipt"]["reveals"], _state(b, 5)], [M.K_REVISIT, "search", 0, _state(a, 5)],
		"revisit: same type, no new reveal, same as original")
	t.eq(desk.reveal_of(5), rec, "first-reveal record unchanged")


static func run_closed_after(t: TestCase) -> void:
	t.begin("MOD-142 · 揭晓后单关：再进 = 过路，不开搜、不弹事件、不重抽，原类型留在点里；开着的对照照常弹")
	var c := T06._content()
	var a := _run(c)
	var b := _run(c)
	var d0 := _desk(b)
	t.check(d0.go(5, "c1")["ok"] and a.step_to(5), "both reveal 5 as search")
	t.check(d0.go(SPAWN, "c2")["ok"] and a.step_to(SPAWN), "leave without choosing")
	var d1 := _desk(b, {"map.search": false}, d0.book)
	var p := d1.peek(5)
	t.eq([p["state"], p["type"]], [M.K_CLOSED, "search"], "peek: closed")
	var r := d1.go(5, "c3")
	t.check(a.step_to(5), "original (search on) back to 5")
	var rc: Dictionary = r["receipt"]
	t.eq([rc["kind"], rc["reveals"], rc["type"], b.events.pending.is_empty(), b.events.current_search == null],
		[M.K_CLOSED, 0, "search", true, true], "closed: passed through, nothing opened, type kept")
	t.eq([String(b.map.get_node(5).content["resolved_type"]), String(b.map.get_node(5).content.get("event", "")), rc["dropped"]],
		["search", String(a.map.get_node(5).content.get("event", "")), "search_default"], "type and event restored; leftover search screen dropped")
	t.check(not a.events.pending.is_empty(), "control (on) pops the search event again (%s)" % JSON.stringify(a.events.pending))
	t.eq(b.travel.clock.total, a.travel.clock.total, "same clock")


static func run_load(t: TestCase) -> void:
	t.begin("MOD-142 · 揭成宝箱后两轮存读：预查、首次记录不变；再进不重抽，与同样存读的原版一致")
	var c := T06._content()
	var a := _run(c)
	var b := _run(c)
	a.travel.current_id = 19
	b.travel.current_id = 19
	var desk := _desk(b)
	t.check(desk.go(20, "l1")["ok"] and a.step_to(20), "reveal 20")
	t.check(desk.go(19, "l2")["ok"] and a.step_to(19), "leave")
	var p0 := desk.peek(20)
	var rec := desk.reveal_of(20).duplicate(true)
	var book := desk.book
	var ch := T06._ch("free_mode")
	for i in 2:
		a = RunState.from_dict(a.to_dict(), ch, c.items, c.enemies, c.sets)
		b = RunState.from_dict(b.to_dict(), ch, c.items, c.enemies, c.sets)
		a.event_defs = EventPlacer.load_all()
		b.event_defs = EventPlacer.load_all()
		book = Run.restore(Run.save(book))
	var d2 := _desk(b, {}, book)
	t.eq([d2.peek(20), d2.reveal_of(20)], [p0, rec], "two loads: peek and record same")
	t.eq(d2.go(20, "l1")["why"], M.X_REPLAY, "receipt survives load")
	var r := d2.go(20, "l3")
	t.check(a.step_to(20), "original after the same loads")
	t.eq([r["receipt"]["kind"], r["receipt"]["reveals"], r["receipt"]["type"], _state(b, 20)], [M.K_REVISIT, 0, "chest", _state(a, 20)],
		"after loads: no re-roll, same as original")
	t.eq(Run.restore({}), M.fresh_book(), "old save: empty book")
