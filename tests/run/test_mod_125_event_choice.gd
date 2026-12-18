## MOD-125 普通地图事件的选项与结果交接（[Mod125Choice] [Mod125Run]），真实 RunState 与事件表（free_mode 种子 7）：
## 21 号补给包、11 号陌生人（要钱的选项）、8 号裂开的铸炉（耗时选项）。两项同名、选项过期、换点、重复点击、
## 挂起后读档与回调重入；对照原 choose 的消耗、产物、随机位置与结束次数；停普通事件不派新事件、已交结果照旧。
extends RefCounted

const T06 := preload("res://tests/run/test_mod_06_switches.gd")
const M := preload("res://core/run/mod_125/mod125_choice.gd")
const Run := preload("res://core/run/mod_125/mod125_run.gd")

const SEED := 7
const BUNDLE := 21
const STRANGER := 11
const FOUNDRY := 8


static func _run(c: Dictionary, raw: Dictionary = {}) -> RunState:
	var res := Mod06Run.start(T06._ch("free_mode"), SEED, c.items, c.enemies, c.sets, Mod06Config.from(raw))
	var run: RunState = res.run
	run.event_defs = EventPlacer.load_all()
	run.pick_spawn(run.map.entry_ids[0])
	return run


static func _enter(run: RunState, id: int) -> void:
	run.travel.current_id = id
	run.events.handle(run.map.get_node(id))


static func _desk(run: RunState, raw: Dictionary = {}, save: String = "S1", book: Dictionary = {}) -> Mod125Choice:
	return M.new(run, Mod06Config.from(raw), save, book)


## 道具 uid 来自全局计数（两局先后建），对照只看种类
static func _strip(f: Dictionary) -> Dictionary:
	var out := f.duplicate(true)
	out["items"] = (f["items"] as Array).map(func(x: Array) -> String: return String(x[1]))
	return out


static func run_parity(t: TestCase) -> void:
	t.begin("MOD-125 · 预览不动；提交只调一次原 choose：钱、物、时钟、随机位置、阶段与原版一致；耗时选项同样")
	var c := T06._content()
	for opt in [1, 0]:
		var a := _run(c)
		var b := _run(c)
		_enter(a, BUNDLE)
		_enter(b, BUNDLE)
		var desk := _desk(b)
		var f0 := desk._facts()
		var v := desk.look()
		t.eq([v["why"], v["event"], (v["options"] as Array).size(), desk._facts()], ["", "event_supply_bundle", 3, f0], "option %d: preview moves nothing" % opt)
		var r := desk.go(desk.pick(v, opt), "r1")
		t.check(a.events.choose(opt), "original chooses %d" % opt)
		var da := M.new(a, null, "S1")
		t.eq([r["ok"], _strip(r["receipt"]["after"]), b.map.get_node(BUNDLE).is_visited(), b.events.pending], [true, _strip(da._facts()), a.map.get_node(BUNDLE).is_visited(), a.events.pending],
			"option %d same as original" % opt)
		t.eq(r["receipt"]["state"], M.ST_DONE, "done at once")
	var x := _run(c)
	_enter(x, BUNDLE)
	var dx := _desk(x)
	var clock0 := x.travel.clock.total
	var rx := dx.go(dx.pick(dx.look(), 0), "t1")
	t.check(int(rx["receipt"]["after"]["clock"]) > clock0, "time option spends the clock (%d → %d)" % [clock0, rx["receipt"]["after"]["clock"]])


static func run_lock_and_twins(t: TestCase) -> void:
	t.begin("MOD-125 · 锁定原因照原 option_state；预览后资格没了重查拒；两项同名靠内容摘要分开，序号换了拒")
	var c := T06._content()
	var run := _run(c)
	_enter(run, STRANGER)
	var desk := _desk(run)
	var v := desk.look()
	var tk := desk.pick(v, 0)
	t.eq([tk["why"], tk["lock"] == run.events.option_state(0)["why"], desk.go(tk, "l1")["why"]], [M.X_LOCKED, true, M.X_LOCKED], "no money: locked by original reason")
	run.wallet.balance = 100
	var tk2 := desk.pick(desk.look(), 0)
	t.eq(tk2["why"], "", "with money: open")
	run.wallet.balance = 0
	var r := desk.go(tk2, "l2")
	t.eq([r["why"], r.get("lock", "") != "", run.events.pending.is_empty()], [M.X_LOCKED, true, false], "money gone after preview: rechecked, refused, event kept")
	# 两项同名：复制补给包，第二项的文字改成和第一项一样
	var src: EventDef = run.events.def_by_id(&"event_supply_bundle")
	var twin := src.duplicate(true) as EventDef
	twin.id = &"mod125_twin"
	(twin.options[1] as EventOption).label = (twin.options[0] as EventOption).label
	(twin.options[1] as EventOption).labels = (twin.options[0] as EventOption).labels.duplicate()
	run.event_defs[twin.id] = twin
	run.events.event_defs[twin.id] = twin
	run.travel.current_id = BUNDLE
	run.events.set_pending(run.map.get_node(BUNDLE), twin, &"event")
	var tv := desk.look()
	t.eq([tv["options"][0]["label"] == tv["options"][1]["label"], tv["options"][0]["digest"] != tv["options"][1]["digest"]], [true, true], "same label, different digest")
	var bad := desk.pick(tv, 0)
	bad["i"] = 1
	t.eq([desk.go(bad, "w1")["why"], run.events.pending.is_empty()], [M.X_OPTION, false], "index swapped to a same-named option: refused")
	t.eq(desk.go(desk.pick(tv, 1), "w2")["ok"], true, "the named one goes")


static func run_expired_moved_reentry(t: TestCase) -> void:
	t.begin("MOD-125 · 重复点击回原回执；旧凭据换号拒（事件已过）；换点拒；回调里重入忙；不归这里的事件；停普通事件")
	var c := T06._content()
	var run := _run(c)
	_enter(run, BUNDLE)
	var desk := _desk(run)
	var tk := desk.pick(desk.look(), 2)
	var r := desk.go(tk, "e1")
	var f1 := desk._facts()
	t.eq([desk.go(tk, "e1")["why"], desk._facts()], [M.X_REPLAY, f1], "double click: replay, nothing more")
	t.eq(desk.go(tk, "e2")["why"], M.X_EXPIRED, "old ticket, new req: event gone")
	_enter(run, FOUNDRY)
	var tf := desk.pick(desk.look(), 2)
	run.travel.current_id = 9
	t.eq([desk.go(tf, "m1")["why"], run.events.pending.is_empty()], [M.X_MOVED, false], "moved away: refused, event kept")
	run.travel.current_id = FOUNDRY
	var inner: Array = []
	run.events.option_chosen.connect(func(_n: MapNode, _o: EventOption) -> void: inner.append(desk.go(tf, "m2")["why"]))
	var rr := desk.go(tf, "m2")
	t.eq([rr["ok"], inner], [true, [M.X_BUSY]], "reentry from the callback: busy")
	t.eq(r["ok"], true, "first one done")
	var node := run.map.get_node(BUNDLE)
	run.events.set_pending(node, run.events.def_by_id(&"event_supply_bundle"), &"event", {"hunter": 3})
	run.travel.current_id = BUNDLE
	t.eq(desk.look()["why"], M.X_NOT_MINE, "hunter event: not mine")
	run.events.set_pending(node, run.events.def_by_id(&"event_supply_bundle"), &"battle")
	t.eq(desk.look()["why"], M.X_NOT_MINE, "battle event: not mine")
	run.events.pending = {}
	var off := _run(c, {"map.events": false})
	_enter(off, BUNDLE)
	var d_off := _desk(off, {"map.events": false}, "S1", desk.book)
	t.eq([d_off.look()["why"], off.events.pending.is_empty()], [M.X_OFF, true], "events off: nothing dispatched")
	t.eq(d_off.go(tk, "e1")["why"], M.X_REPLAY, "events off: committed result still answers")


static func run_held_and_load(t: TestCase) -> void:
	t.begin("MOD-125 · 耗时那几步猎手追上：原 choose 挂起剩下的事；存读后只经原 resume_held_option 续做一次；与原版一致")
	var c := T06._content()
	var a := _run(c)
	var b := _run(c)
	for run in [a, b]:
		var rs := run as RunState
		_enter(rs, FOUNDRY)
		rs.events.waited.connect(func(_n: MapNode, _k: int) -> void:
			rs.events.pending = {"node": FOUNDRY, "event": "event_cracked_foundry", "type": "event", "hunter": 1})
	var desk := _desk(b)
	var r := desk.go(desk.pick(desk.look(), 0), "h1")
	t.check(a.events.choose(0), "original holds too")
	t.eq([r["receipt"]["state"], b.events.held_option.is_empty(), JSON.stringify(b.events.held_option)], [M.ST_HELD, false, JSON.stringify(a.events.held_option)], "held like original")
	t.eq(desk.resume("h1")["why"], M.X_REFUSED, "hunter still pending: original refuses, nothing done")
	t.eq(b.events.held_option.is_empty(), false, "hold kept")
	# 猎手那一场了结（清掉待选），存读一次
	a.events.pending = {}
	b.events.pending = {}
	var ch := T06._ch("free_mode")
	var back := RunState.from_dict(b.to_dict(), ch, c.items, c.enemies, c.sets)
	back.event_defs = EventPlacer.load_all()
	var book := Run.restore(Run.save(desk.book))
	var d2 := M.new(back, Mod06Config.from({}), "S1", book)
	var kept := not back.events.held_option.is_empty()
	t.eq([kept, d2.resume("h1")["why"], back.events.held_option.is_empty()], [true, "", true], "after load: hold kept, resumed once")
	t.check(a.events.resume_held_option(), "original resumes")
	t.eq(d2.resume("h1")["why"], M.X_REPLAY, "second resume: replay")
	var da := M.new(a, null, "S1")
	t.eq([_strip(d2._facts())["items"], d2._facts()["clock"]], [_strip(da._facts())["items"], da._facts()["clock"]], "resumed result same as original")
	t.eq(Run.restore({}), M.fresh_book(), "old save: empty book")
