## MOD-138 多种资源点的选项与本次搜索（[Mod138Kind] [Mod138Config] [Mod138Run]），真实 RunState（free_mode 种子 7）：
## 7 号资源点能搜 矿脉 / 林地 / 遗骸；合并关了的同一图只剩原来那一种。逐项与原 choose 对照：种类、标签、混入比例、抽取次数、随机状态。
extends RefCounted

const T06 := preload("res://tests/run/test_mod_06_switches.gd")
const M := preload("res://core/run/mod_138/mod138_kind.gd")
const Run := preload("res://core/run/mod_138/mod138_run.gd")

const SEED := 7
const NODE := 7


static func _run(c: Dictionary, host_pick: bool, raw: Dictionary = {}) -> RunState:
	var res := Mod06Run.start(T06._ch("free_mode"), SEED, c.items, c.enemies, c.sets, Mod06Config.from(raw))
	var run: RunState = res.run
	run.event_defs = EventPlacer.load_all()
	run.pick_spawn(run.map.entry_ids[0])
	run.set_resource_pick(host_pick)
	return run


static func _open(run: RunState, id: int = NODE) -> MapNode:
	var n := run.map.get_node(id)
	n.content["search_curve"] = [0.0]     # 不遭遇，专看种类
	run.travel.current_id = id
	run.events.set_pending(n, run.events.def_by_id(&"search_default"), &"search")
	return n


static func _desk(run: RunState, raw: Dictionary = {}, book: Dictionary = {}) -> Mod138Kind:
	return M.new(run, Mod138Config.from(raw), "S1", book)


## 原版那一边此刻的事实（同一套取法）
static func _facts(run: RunState, id: int = NODE) -> Dictionary:
	return M.new(run, null, "S1").facts(run.map.get_node(id))


static func _same(rc: Dictionary, f: Dictionary) -> Array:
	return [rc["kind"], rc["tags"], rc["other_share"], rc["searches_after"], rc["rng_after"], rc["found"]] \
		if not rc.is_empty() else [f["kind"], f["tags"], f["other_share"], f["searches"], f["rng"], f["found"]]


static func _back(run: RunState, c: Dictionary) -> RunState:
	var b := RunState.from_dict(run.to_dict(), T06._ch("free_mode"), c.items, c.enemies, c.sets)
	b.event_defs = EventPlacer.load_all()
	return b


static func run_pick(t: TestCase) -> void:
	t.begin("MOD-138 · 手选开：原分项；预览不动随机；选哪种搜哪种，与原 choose 一致；搜前换种以最后提交为准，旧凭据过期；下次再搜换一种")
	var c := T06._content()
	var a := _run(c, true)
	var b := _run(c, true)
	var na := _open(a)
	var nb := _open(b)
	var desk := _desk(b)
	var snap := JSON.stringify(nb.content)
	var v := desk.look()
	var kinds: Array = v["kinds"]
	t.eq([v["why"], v["mode"], kinds, (v["options"] as Array).size(), JSON.stringify(nb.content)],
		["", M.M_PICK, ["mine", "grove", "remains"], 4, snap], "three kinds split, look touches nothing")
	t.eq((v["options"] as Array).map(func(o: Dictionary) -> String: return String(o["kind"])), ["mine", "grove", "remains", ""], "one option per kind + leave")
	t.eq(String(v["shown"]), String(b.events.pending["event"]), "shown = original split")
	var t_mine := desk.pick(v, 0)
	var t_grove := desk.pick(v, 1)
	var r := desk.go(t_grove, "p1")
	t.check(a.events.choose(1), "original chooses grove")
	var fa := _facts(a)
	t.eq(_same(r["receipt"], {}), _same({}, fa), "grove: kind/tags/share/count/rng/found same as original")
	t.eq([r["receipt"]["kind"], r["receipt"]["draws"], r["receipt"]["searches_before"]], ["grove", 1, 0], "grove, one draw")
	t.eq(r["receipt"]["tags"], ["plant", "beast_part"], "grove tags")
	t.eq(desk.go(t_mine, "p2")["why"], M.X_STALE, "switched before search: the other ticket is now stale")
	t.eq(int(nb.content["searches"]), 1, "stale ticket searched nothing")
	t.check(a.events.pause_search() and b.events.pause_search(), "both back to search-again")
	var v2 := desk.look()
	t.eq([v2["mode"], v2["searches"], String(v2["shown"]) == String(b.events.pending["event"])], [M.M_PICK, 1, true], "again screen split too, number 1")
	var r2 := desk.go(desk.pick(v2, 2), "p3")
	t.check(a.events.choose(2), "original remains")
	t.eq(_same(r2["receipt"], {}), _same({}, _facts(a)), "next search remains same as original")
	t.eq([r2["receipt"]["kind"], r2["receipt"]["searches_after"]], ["remains", 2], "switched kind on next search")
	t.check(na != null, "control node")


static func run_random(t: TestCase) -> void:
	t.begin("MOD-138 · 手选关（含非布尔）：原随机路径，预告与实际一致、与宿主没开手选的原版一致；非搜索选项照旧；下次再搜按新序号")
	var c := T06._content()
	for raw in [{"map.resource_pick": false}, {"map.resource_pick": "no"}]:
		var a := _run(c, false)
		var b := _run(c, true)
		_open(a)
		var nb := _open(b)
		var desk := _desk(b, raw)
		var q := desk.cfg.query()
		var snap := JSON.stringify(nb.content)
		var v := desk.look()
		t.eq([v["mode"], (v["options"] as Array).size(), String(v["shown"]), JSON.stringify(nb.content)],
			[M.M_RANDOM, 2, "search_default", snap], "%s: unsplit original shown, look touches nothing (%s)" % [raw, q["reason"]])
		t.eq([(v["options"] as Array)[1]["opens"], (v["options"] as Array)[1]["ok"]], [false, true], "non-search option kept")
		var r := desk.go(desk.pick(v, 0), "r1")
		t.check(a.events.choose(0), "original random")
		t.eq(_same(r["receipt"], {}), _same({}, _facts(a)), "%s: same as original random" % [raw])
		t.eq([r["receipt"]["kind"], b.events.resource_pick], [v["expect"], true], "expected kind came out; host flag restored")
		t.check(a.events.pause_search() and b.events.pause_search(), "again")
		t.check(String(b.events.pending["event"]).contains(NodeEvents.RESOURCE_SUFFIX), "host still splits its own again screen")
		var v2 := desk.look()
		t.eq([v2["mode"], v2["shown"], v2["expect"]], [M.M_RANDOM, "search_again", M.expected_random(nb, 1)], "again unsplit, expect by number 1")
		var r2 := desk.go(desk.pick(v2, 0), "r2")
		t.check(a.events.choose(0), "original again")
		t.eq(_same(r2["receipt"], {}), _same({}, _facts(a)), "next search same as original")
		t.eq(r2["receipt"]["kind"], v2["expect"], "expected again")
	t.eq(Mod138Config.from({"map.resource_pick": "no"}).query()["reason"], "invalid", "non-bool stops only this item")
	t.eq(Mod138Config.from({"map.resource_pick": "no"}).search_on(), true, "search stays on")


static func run_single_and_other(t: TestCase) -> void:
	t.begin("MOD-138 · 真单种（合并关）：不拆，按原来那一种；不是资源点不归本卡")
	var c := T06._content()
	var raw := {"map.resource_merge": false}
	var a := _run(c, true, raw)
	var b := _run(c, true, raw)
	_open(a)
	_open(b)
	var desk := _desk(b, raw)
	var v := desk.look()
	t.eq([v["mode"], v["kinds"], v["shown"], v["expect"]], [M.M_SINGLE, ["grove"], "search_default", ""], "single kind: unsplit")
	var r := desk.go(desk.pick(v, 0), "s1")
	t.check(a.events.choose(0), "original")
	t.eq(_same(r["receipt"], {}), _same({}, _facts(a)), "single same as original")
	t.eq(r["receipt"]["kind"], "grove", "own kind")
	var x := _run(c, true)
	var plain := x.map.get_node(x.map.entry_ids[0])
	x.events.set_pending(plain, x.events.def_by_id(&"search_default"), &"search")
	t.eq(_desk(x).look()["why"], M.X_NOT_RESOURCE, "not a resource point: not mine")
	var y := _run(c, true)
	t.eq(_desk(y).look()["why"], M.X_NO_PENDING, "nothing pending")


static func run_search_off(t: TestCase) -> void:
	t.begin("MOD-138 · 搜索关：资源选项不能借来开搜，拒且不动；非搜索选项照旧；手选跟着关")
	var c := T06._content()
	var b := _run(c, true)
	var nb := _open(b)
	var raw := {"map.search": false}
	var desk := _desk(b, raw)
	t.eq(desk.cfg.query()["reason"], "requires:map.search", "pick off because search off")
	var v := desk.look()
	var opts: Array = v["options"]
	t.eq(opts.map(func(o: Dictionary) -> Array: return [o["opens"], o["why"]]),
		[[true, M.X_SEARCH_OFF], [false, ""]], "search option locked, leave open")
	var snap := JSON.stringify(nb.content)
	var pend := JSON.stringify(b.events.pending)
	var r := desk.go(desk.pick(v, 0), "o1")
	t.eq([r["ok"], r["why"], JSON.stringify(nb.content), JSON.stringify(b.events.pending), b.events.current_search == null],
		[false, M.X_SEARCH_OFF, snap, pend, true], "refused, nothing moved")
	var r2 := desk.go(desk.pick(desk.look(), 1), "o2")
	t.eq([r2["ok"], r2["receipt"]["opens"], int(nb.content.get("searches", 0))], [true, false, 0], "leave works, no search")


static func run_replay_and_load(t: TestCase) -> void:
	t.begin("MOD-138 · 同次重放不再搜；请求号换凭据拒；旧选项过期；两轮读档后选项、stamp 与提交结果与同样读档的原版一致")
	var c := T06._content()
	for host in [true, false]:
		var a := _run(c, host)
		var b := _run(c, host)
		_open(a)
		_open(b)
		var desk := _desk(b)
		var v := desk.look()
		var tk := desk.pick(v, 0)
		var r := desk.go(tk, "q1")
		t.check(a.events.choose(0), "original first")
		var again := desk.go(tk, "q1")
		t.eq([again["why"], int(b.map.get_node(NODE).content["searches"]), again["receipt"] == r["receipt"]], [M.X_REPLAY, 1, true], "host %s: replay, no second search" % host)
		t.eq(desk.go(desk.pick(v, 1), "q1")["why"], M.X_REQ_REUSED, "same req other ticket refused")
		t.eq(desk.go(desk.pick(v, 1), "q2")["why"], M.X_STALE, "searching now: old option has no screen = stale")
		t.check(a.events.pause_search() and b.events.pause_search(), "again")
		t.eq(desk.go(tk, "q3")["why"], M.X_STALE, "first-screen ticket on again screen: stale")
		var look0 := desk.look()
		var ab := a
		var bb := b
		var book := desk.book
		for round_i in 2:
			ab = _back(ab, c)
			bb = _back(bb, c)
			book = Run.restore(Run.save(book))
		var d2 := M.new(bb, Mod138Config.from({}), "S1", book)
		var look2 := d2.look()
		t.eq([look2["stamp"], look2["shown"], look2["expect"]], [look0["stamp"], look0["shown"], look0["expect"]], "host %s: two loads, same screen" % host)
		t.eq(d2.go(tk, "q1")["why"], M.X_REPLAY, "receipt survives load")
		var last := (look2["options"] as Array).size() - 2
		var r2 := d2.go(d2.pick(look2, last), "q4")
		t.check(ab.events.choose(last), "original after the same loads")
		t.eq(_same(r2["receipt"], {}), _same({}, _facts(ab)), "host %s: after loads same as original" % host)
	t.eq(Run.restore({}), M.fresh_book(), "old save: empty book")
