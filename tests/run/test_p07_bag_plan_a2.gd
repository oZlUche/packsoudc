## MOD-02 A2 ([P07BagPlan.resolve] on [P07BagPlanPractice] and on a real run): this fight's override first, the bag's
## valid intent next, the original rule last; an override for another fight never counts; three fights set up once,
## the third starts straight away with its targets gone; same-named swap, sale, faith change, another foe, undo,
## reorder and read back all resolve again; no plan = the original rule; the adapter only reads the run.
extends RefCounted

const B := preload("res://core/run/p07/p07_bag_plan.gd")
const R := preload("res://core/run/p07/p07_bag_plan_practice.gd")
const G := preload("res://tests/run/test_god_cards_388.gd")

const S1 := R.UID_FIRST + 1
const S2 := R.UID_FIRST + 2


static func _row(s: Dictionary, a: String) -> Dictionary:
	return B.row_of(R.resolved(s), a)


static func _src(s: Dictionary, a: String) -> Array:
	var r := _row(s, a)
	return [r["use"], r["source"], r["why"]]


static func run_order(t: TestCase) -> void:
	var s: Dictionary = R.want_sun(R.fresh(), S2)["state"]
	s = R.meet(s)["state"]
	t.eq(_src(s, R.SUN), [true, B.SRC_BAG, B.W_OK], "the bag's intent")
	s = R.override(s, R.SUN, {"uid": S1})["state"]
	t.eq([_row(s, R.SUN)["value"]["uid"], _row(s, R.SUN)["source"]], [S1, B.SRC_OVERRIDE], "this fight's change comes first")
	s = R.override(s, R.SUN, {"off": true})["state"]
	t.eq(_src(s, R.SUN), [false, B.SRC_OVERRIDE, B.W_OFF], "off for this fight: the original rule")
	s = R.override(s, R.SUN, {"uid": R.UID_FIRST + 3})["state"]
	var r := _row(s, R.SUN)
	t.eq([r["use"], r["source"], r["override_why"]], [true, B.SRC_BAG, "receiver_gone"], "an override that can't hold falls to the bag")
	s = R.override(s, R.SUN, {})["state"]
	t.eq(s["override"], {}, "taking the change back")
	s = R.override(s, R.SUN, {"uid": S1})["state"]
	var started: Dictionary = R.start(s)
	t.eq([started["res"]["rows"][0]["source"], started["state"]["override"], started["res"]["clicks"]], [B.SRC_OVERRIDE, {}, 1], "the start locks it and clears the change; one confirm")
	var nxt: Dictionary = R.meet(started["state"])["state"]
	t.eq(_src(nxt, R.SUN), [true, B.SRC_BAG, B.W_OK], "the next fight: back to the bag's intent")
	var f := R.facts(nxt)
	var old := {"battle": "1|wolves", "sun": {"uid": S1}}
	var rows := B.resolve(f, nxt["intents"], old)
	t.eq([B.row_of(rows, R.SUN)["source"], B.row_of(rows, R.SUN).get("stale", false)], [B.SRC_BAG, true], "an override for another fight does not count")


static func run_three(t: TestCase) -> void:
	for faith in [R.SUN, R.HUNT]:
		var s := R.fresh(faith)
		s = R.want_sun(s, S2)["state"]
		s = R.toggle_mark(s, "tempo", true)["state"]
		var clicks := 0
		for _k in 3:
			s = R.meet(s)["state"]
			var st := R.start(s)
			clicks += int(st["res"]["clicks"])
			s = st["state"]
		var log_: Array = s["log"]
		var used: Array = log_.map(func(e): return B.row_of(e["rows"], faith)["use"])
		t.eq([used, clicks, R.meet(s)["why"]], [[true, true, false], 3, R.X_DONE], "%s: set once, three fights, the third falls back and starts at once" % faith)
		var third: Dictionary = B.row_of(log_[2]["rows"], faith)
		t.eq(third["why"], "always_day" if faith == R.SUN else "only_one", "%s: the third fight's reason" % faith)
		var other := R.HUNT if faith == R.SUN else R.SUN
		t.check(log_.all(func(e): return B.row_of(e["rows"], other)["why"] == B.W_LOCKED), "%s: the other god's plan is kept, not used" % faith)
		t.check(log_.all(func(e): return (e["rows"] as Array).all(func(x): return int(x["cost"]) == 0)), "%s: nothing paid" % faith)


static func run_none(t: TestCase) -> void:
	var s := R.fresh()
	for _k in 3:
		s = R.meet(s)["state"]
		s = R.start(s)["state"]
	t.check((s["log"] as Array).all(func(e): return (e["rows"] as Array).all(func(x): return not x["use"] and x["source"] == B.SRC_RULE)),
		"no plan: every fight the original rule, as before")


static func run_changes(t: TestCase) -> void:
	var s: Dictionary = R.meet(R.want_sun(R.fresh(), S2)["state"])["state"]
	t.eq(_row(s, R.SUN)["use"], true, "set")
	var sw: Dictionary = R.swap_same(s, S2)["state"]
	t.eq(_src(sw, R.SUN), [false, B.SRC_RULE, B.W_GONE], "swapped for a same-named sword: not used, said why")
	t.eq(_src(R.sell(s, S2)["state"], R.SUN), [false, B.SRC_RULE, B.W_GONE], "sold: not used")
	t.eq(_src(R.reorder(s)["state"], R.SUN), [true, B.SRC_BAG, B.W_OK], "reordered: the same")
	var hunt: Dictionary = R.change_faith(s, R.HUNT)["state"]
	t.eq([_src(hunt, R.SUN), hunt["intents"]["sun"]["uid"]], [[false, B.SRC_RULE, B.W_LOCKED], S2], "faith changed: kept, not used")
	t.eq(_src(R.change_faith(hunt, R.SUN)["state"], R.SUN), [true, B.SRC_BAG, B.W_OK], "back to the Sun: used again")
	t.eq(R.read_back(s)["state"], s, "saved and read back: the same")
	var u: Dictionary = R.clear(s, R.SUN)["state"]
	t.eq(_src(u, R.SUN)[0], false, "cleared")
	u = R.undo(u)["state"]
	t.eq(_row(u, R.SUN)["value"]["uid"], S2, "undo brings it back")
	t.eq(R.undo(R.fresh())["why"], R.X_NOTHING, "nothing to undo")
	var h := R.fresh(R.HUNT)
	h = R.toggle_mark(R.toggle_mark(h, "regen", false)["state"], "armor", true)["state"]
	h = R.meet(R.start(R.meet(h)["state"])["state"])["state"]
	t.eq(_row(h, R.HUNT)["why"], B.W_NO_MARK, "fight 2: no regen on the golem")
	h = R.override(h, R.HUNT, {"main": "armor", "second": "tempo"})["state"]
	t.eq(_row(h, R.HUNT)["value"], {"main": "armor", "second": "tempo"}, "changed for this fight")
	var alt: Dictionary = R.other_foe(h)["state"]
	var ra := _row(alt, R.HUNT)
	t.eq([ra["value"], ra["source"], ra["why"], ra.get("stale", false)], [{}, B.SRC_RULE, B.W_NO_MARK, true],
		"another foe: the change for the old foe no longer counts; the bag's marks are not on it, the original rule")
	t.eq(R.override(alt, R.HUNT, {"main": "regen", "second": "regen"})["state"]["override"]["hunt"], {"main": "regen", "second": "regen"}, "a same-mark change is kept as asked")
	t.eq(_row(R.override(alt, R.HUNT, {"main": "regen", "second": "regen"})["state"], R.HUNT)["override_why"], B.W_SAME, "but refused: second = main")


static func run_adapter(t: TestCase) -> void:
	var run := G._start(141, &"sun")
	if run == null or run.active_faith_id() != &"sun":
		t.check(false, "a Sun run")
		return
	var board := GridInventory.new(Vector2i(7, 7), RunState.BOARD_ID, false)
	board.place(ItemInstance.create(run.items.get_def(&"longsword")), Vector2i(0, 0))
	board.place(ItemInstance.create(run.items.get_def(&"longsword")), Vector2i(2, 0))
	run.board = board
	run._sync_faith_selection()
	P07SunRun.start(run)
	run.sun_run["trial_run"] = run.run_id
	var f0 := B.facts_of(run)
	t.eq([f0["battle"], f0["sun"]["on"], f0["hunt"]["on"]], ["", true, false], "no pending fight: no battle id; the Sun on, the Hunt off")
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"battle" and EnemyKit.has_enemy(n.content):
			run.events.pending_battle = {"node": n.id, "type": "battle", "content": n.content.duplicate(true)}
			break
	var before := JSON.stringify(run.to_dict())
	var uid0 := ItemInstance._next_uid
	seed(9)
	var r0 := randi()
	seed(9)
	var f := B.facts_of(run)
	t.eq([JSON.stringify(run.to_dict()) == before, ItemInstance._next_uid, randi()], [true, uid0, r0], "reading the facts changes nothing")
	var sword := int(f["sun"]["rows"][1]["uid"])
	var row := B.row_of(B.evaluate(f, B.set_sun(B.empty_intents(), sword)), B.SUN)
	t.eq([row["use"], row["battle"] == P07SunRun.pending_key(run)], [true, true], "the bag's sword for this fight")
	t.eq(P07SunRun.submit(run, int(B.submit_args(row)["sun"])), P07SunRun.REASON_SET, "what the host would submit is accepted by the module")
	t.eq(B.row_of(B.evaluate(f, B.set_sun(B.empty_intents(), 99999)), B.SUN)["why"], B.W_GONE, "a sword not in the bag")
	run.dispose()
	var hr := G._start(141, &"hunt")
	if hr == null or hr.active_faith_id() != &"hunt":
		t.check(false, "a Hunt run")
		return
	P07HuntRun.start(hr)
	hr.hunt_run["trial_run"] = hr.run_id
	for id in hr.map.node_ids():
		var n := hr.map.get_node(id)
		if n.type == &"battle" and EnemyKit.has_enemy(n.content):
			hr.events.pending_battle = {"node": n.id, "type": "battle", "content": n.content.duplicate(true)}
			break
	var hf := B.facts_of(hr)
	t.eq([hf["hunt"]["on"], hf["sun"]["on"], hf["battle"] != ""], [true, false, true], "a Hunt run: the Hunt's facts")
	var want: Array = ["armor", "regen", "tempo"]
	var hrow := B.row_of(B.evaluate(hf, B.set_hunt(B.empty_intents(), [], want)), B.HUNT)
	if String(hf["hunt"]["reason"]) == P07HuntRun.REASON_OK:
		var args: Array = B.submit_args(hrow)["hunt"]
		t.eq(P07HuntRun.submit(hr, String(args[0]), String(args[1])), P07HuntRun.REASON_SET, "the bag's split is accepted by the module")
	else:
		t.eq(hrow["why"], String(hf["hunt"]["reason"]), "this foe can't be split: its reason")
	hr.dispose()
