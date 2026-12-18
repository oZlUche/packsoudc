## MOD-113 出发中断后恢复备饭和本趟状态（[Mod113Receiver] [Mod113Store]），真实食堂 + 可存读的接收端替身：
## 出发前、暂存后、写盘前、写盘后、回调前逐点断电，各重启两次；对照趟号、锅、上次吃饭、效果与回执；
## 未写还原、已写只回放、不明留待核并禁止再出发；失败不自动改空腹，一趟已出发不再补吃。
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const Support := preload("res://tests/run/flow_support.gd")
const T105 := preload("res://tests/run/test_mod_105_meal_launch.gd")
const T98 := preload("res://tests/run/test_mod_98_meal_depart.gd")
const L := preload("res://core/run/mod_105/mod105_launch.gd")
const R := preload("res://core/run/mod_113/mod113_receiver.gd")
const SAVE := "slot1"


static func _setup(c: TestSupport.Content, tag: String) -> Array:
	ItemInstance.reset_uid_counter()
	var f := T105._flow(c, "113" + tag)
	T105._meal(f)
	var store := Mod113Store.new()
	R.save_world(f, store, L.fresh_book())
	return [f, store]


static func _n(v: Variant) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(v)))


static func _restart(f: GameFlow, store: Mod113Store) -> Array:
	var book := R.load_world(f, store)
	var rv := Mod113Receiver.new(store, SAVE)
	return [rv, rv.recover(f), book]


static func run_normal(t: TestCase) -> void:
	t.begin("MOD-113 · 正常出发：落盘后才交进局；重启后无待核；同趟再出发不补吃")
	var c := TestSupport.load_content("free_mode")
	var s := _setup(c, "ok")
	var f: GameFlow = s[0]
	var store: Mod113Store = s[1]
	var ticket := L.quote(f, T105.on(), c.chapter, SAVE, "S1#1")
	var rv := Mod113Receiver.new(store, SAVE)
	var r := rv.launch(f, T105.on(), c.chapter, L.fresh_book(), ticket)
	t.eq([r["ok"], _n(rv.live["effect"]), rv.can_launch()], [true, _n(ticket["meal"]), true], "live effect = ticket meal, no pending")
	for i in 2:
		var x := _restart(f, store)
		t.eq([x[1]["kind"], f.meta.canteen.pot.item_count(), (x[2]["reqs"] as Dictionary).has(String(ticket["req"]))], [R.R_NONE, 0, true], "restart %d: nothing pending, eaten once" % i)
	var again := Mod113Receiver.new(store, SAVE).launch(f, T105.on(), c.chapter, R.load_world(f, store), ticket)
	t.eq([again["ok"], again["why"], f.meta.canteen.pot.item_count()], [false, L.X_DONE, 0], "same trip again: no second meal")
	Support.cleanup(T105.PREFIX + "113ok")


static func run_crash_points(t: TestCase) -> void:
	t.begin("MOD-113 · 逐点断电各重启两次：未写还原，已写只回放，回放不再吃")
	var c := TestSupport.load_content("free_mode")
	var cases := [["before_depart", R.R_UNWRITTEN], ["after_stage", R.R_UNWRITTEN], ["before_write", R.R_UNWRITTEN],
		["after_write", R.R_REPLAY], ["before_finish", R.R_REPLAY]]
	for row in cases:
		var s := _setup(c, row[0])
		var f: GameFlow = s[0]
		var store: Mod113Store = s[1]
		var keep := T98._canteen(f)
		var ticket := L.quote(f, T105.on(), c.chapter, SAVE, "S1#1")
		var rv := Mod113Receiver.new(store, SAVE)
		rv.crash = row[0]
		var r := rv.launch(f, T105.on(), c.chapter, L.fresh_book(), ticket)
		t.eq([r["ok"], rv.live], [false, {}], "%s: nothing live before restart" % row[0])
		var x := _restart(f, store)
		t.eq(x[1]["kind"], row[1], "%s: restart 1 -> %s" % [row[0], row[1]])
		if row[1] == R.R_UNWRITTEN:
			t.eq([T98._canteen(f), x[1]["live"], (x[2]["reqs"] as Dictionary).size()], [keep, {}, 0], "%s: pot, last and book as before, no effect" % row[0])
		else:
			t.eq([_n(x[1]["live"]["effect"]), String(x[1]["live"]["trip"]), f.meta.canteen.pot.item_count()], [_n(ticket["meal"]), "S1#1", 0], "%s: replay effect and trip; pot eaten once" % row[0])
			t.eq(String(x[1]["live"]["receipt"]["req"]), String(ticket["req"]), "%s: receipt replayed" % row[0])
		var y := _restart(f, store)
		t.eq([y[1]["kind"], (y[0] as Mod113Receiver).can_launch()], [R.R_NONE, true], "%s: restart 2 -> none" % row[0])
		var q := L.quote(f, T105.on(), c.chapter, SAVE, "S1#1")
		var again := Mod113Receiver.new(store, SAVE).launch(f, T105.on(), c.chapter, y[2], q)
		if row[1] == R.R_UNWRITTEN:
			t.eq([again["ok"], bool(q["has_meal"]), f.meta.canteen.pot.item_count()], [true, true, 0], "%s: not turned hungry, relaunch eats once" % row[0])
		else:
			t.eq([again["ok"], f.meta.canteen.pot.item_count()], [false, 0], "%s: already departed, no second meal" % row[0])
		Support.cleanup(T105.PREFIX + "113" + row[0])


static func run_unknown(t: TestCase) -> void:
	t.begin("MOD-113 · 结果不明：留待核记录，禁止再出发；核过放行")
	var c := TestSupport.load_content("free_mode")
	# a. 记录读不出
	var s := _setup(c, "ua")
	var f: GameFlow = s[0]
	var store: Mod113Store = s[1]
	var ticket := L.quote(f, T105.on(), c.chapter, SAVE, "S1#1")
	var rv := Mod113Receiver.new(store, SAVE)
	rv.crash = "after_stage"
	rv.launch(f, T105.on(), c.chapter, L.fresh_book(), ticket)
	store.unreadable.append(R.J)
	for i in 2:
		var x := _restart(f, store)
		t.eq([x[1]["kind"], (x[0] as Mod113Receiver).can_launch()], [R.R_UNKNOWN, false], "journal unreadable, restart %d: unknown, blocked" % i)
	t.eq(Mod113Receiver.new(store, SAVE).launch(f, T105.on(), c.chapter, L.fresh_book(), ticket)["why"], "blocked", "launch refused")
	t.eq(f.meta.canteen.pot.item_count(), 2, "pot kept")
	store.unreadable.clear()
	t.eq(Mod113Receiver.new(store, SAVE).pending()["phase"], R.P_UNKNOWN, "record kept as unknown")
	t.check(Mod113Receiver.new(store, SAVE).resolve(), "resolved by hand")
	t.check(Mod113Receiver.new(store, SAVE).can_launch(), "then allowed")
	Support.cleanup(T105.PREFIX + "113ua")
	# b. 回执与暂存对不上
	s = _setup(c, "ub")
	f = s[0]
	store = s[1]
	ticket = L.quote(f, T105.on(), c.chapter, SAVE, "S1#1")
	rv = Mod113Receiver.new(store, SAVE)
	rv.crash = "after_write"
	rv.launch(f, T105.on(), c.chapter, L.fresh_book(), ticket)
	var j := rv.pending()
	(j["staged"] as Dictionary)["effect_hash"] = "x"
	store.write(R.J, j)
	var x2 := _restart(f, store)
	t.eq([x2[1]["kind"], x2[1]["live"], (x2[0] as Mod113Receiver).can_launch()], [R.R_UNKNOWN, {}, false], "receipt vs staged mismatch: unknown, no replay")
	Support.cleanup(T105.PREFIX + "113ub")
	# c. 没有回执，但盘上的锅已不是出发前的
	s = _setup(c, "uc")
	f = s[0]
	store = s[1]
	ticket = L.quote(f, T105.on(), c.chapter, SAVE, "S1#1")
	rv = Mod113Receiver.new(store, SAVE)
	rv.crash = "after_stage"
	rv.launch(f, T105.on(), c.chapter, L.fresh_book(), ticket)
	var w: Dictionary = store.read(R.W)
	f.meta = MetaState.from_dict(w["meta"], f.items, f.meta.rules, f.tech_defs)
	f.meta.canteen.pot.clear()
	R.save_world(f, store, L.fresh_book())
	var x3 := _restart(f, store)
	t.eq([x3[1]["kind"], (x3[0] as Mod113Receiver).can_launch()], [R.R_UNKNOWN, false], "pot changed without receipt: unknown")
	# d. 存档读不出
	store.unreadable.append(R.W)
	t.eq(Mod113Receiver.new(store, SAVE).recover(f)["kind"], R.R_UNKNOWN, "world unreadable: unknown")
	Support.cleanup(T105.PREFIX + "113uc")


static func run_write_fail(t: TestCase) -> void:
	t.begin("MOD-113 · 写盘失败（没断电）：撤回、清记录、原料留着，可再出发一次")
	var c := TestSupport.load_content("free_mode")
	var s := _setup(c, "wf")
	var f: GameFlow = s[0]
	var store: Mod113Store = s[1]
	var keep := T98._canteen(f)
	var ticket := L.quote(f, T105.on(), c.chapter, SAVE, "S1#1")
	store.fail_writes.append(R.W)
	var rv := Mod113Receiver.new(store, SAVE)
	var r := rv.launch(f, T105.on(), c.chapter, L.fresh_book(), ticket)
	t.eq([r["ok"], r["why"], rv.live, rv.can_launch(), T98._canteen(f)], [false, L.X_WRITE, {}, true, keep], "write failed: nothing live, no pending, pot kept")
	var again := rv.launch(f, T105.on(), c.chapter, L.fresh_book(), L.quote(f, T105.on(), c.chapter, SAVE, "S1#1"))
	t.eq([again["ok"], f.meta.canteen.pot.item_count()], [true, 0], "retry: eaten once")
	Support.cleanup(T105.PREFIX + "113wf")
