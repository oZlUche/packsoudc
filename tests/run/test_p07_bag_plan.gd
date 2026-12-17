## MOD-02 A1 ([P07BagPlan]): intents are kept, cleaned and read back; each ability resolves from the visible facts
## (the bag's valid intent, else the original rule) with a reason and a source; nothing is paid; no battle = intent only.
extends RefCounted

const B := preload("res://core/run/p07/p07_bag_plan.gd")


static func facts(battle: String = "n3|1", sun_why: String = "", hunt_reason: String = "ok") -> Dictionary:
	return {"battle": battle,
		"sun": {"on": true, "why": sun_why, "rows": [
			{"uid": 11, "id": "shortsword", "name": "制式短剑", "why": ""},
			{"uid": 12, "id": "shortsword", "name": "制式短剑", "why": ""},
			{"uid": 13, "id": "crossbow", "name": "弩", "why": "receiver_gone"}]},
		"hunt": {"on": true, "reason": hunt_reason, "rec": "armor", "mains": ["armor", "regen", "tempo"],
			"options": {"armor": ["regen", "tempo"], "regen": ["armor", "tempo"], "tempo": ["armor", "regen"]}}}


static func _use(rows: Array, a: String) -> Array:
	var r := B.row_of(rows, a)
	return [r["use"], r["value"], r["why"], r["source"]]


static func run_intents(t: TestCase) -> void:
	var i := B.empty_intents()
	t.eq(i, {"sun": {}, "hunt": {}}, "empty: nothing chosen")
	var j := B.set_hunt(i, ["regen", "regen", "exposed", "nope"], ["tempo"])
	t.eq(j["hunt"], {"mains": ["regen"], "seconds": ["tempo"]}, "marks deduped; exposed and unknown dropped")
	t.eq(i, B.empty_intents(), "editing never changes the given intents")
	j = B.set_sun(j, 12, "shortsword", "制式短剑")
	t.eq(B.intents_of(JSON.parse_string(JSON.stringify(j))), j, "read back from JSON: the same intents")
	t.eq(B.intents_of("broken"), B.empty_intents(), "a broken save = no intent")
	t.eq(B.intents_of({"sun": {"uid": "x"}, "hunt": {"mains": 3}}), B.empty_intents(), "wrong types = no intent")
	t.eq(B.clear(j, "sun")["sun"], {}, "clear one")
	t.eq(B.clear(j), B.empty_intents(), "clear all")
	t.eq(B.set_sun(i, 0)["sun"], {}, "uid 0 = not chosen")


static func run_default(t: TestCase) -> void:
	var rows := B.evaluate(facts(), B.empty_intents())
	t.eq([_use(rows, "sun"), _use(rows, "hunt")], [[false, {}, B.W_NONE, B.SRC_RULE], [false, {}, B.W_NONE, B.SRC_RULE]],
		"no intent: nothing used, the original rule")
	for r in rows:
		t.eq(int(r["cost"]), 0, "nothing paid (%s)" % r["ability"])


static func run_sun(t: TestCase) -> void:
	var i := B.set_sun(B.empty_intents(), 12, "shortsword", "制式短剑")
	t.eq(_use(B.evaluate(facts(), i), "sun"), [true, {"uid": 12, "name": "制式短剑"}, B.W_OK, B.SRC_BAG], "the chosen instance receives it")
	var f := facts()
	(f["sun"]["rows"] as Array).remove_at(1)
	t.eq(_use(B.evaluate(f, i), "sun"), [false, {}, B.W_GONE, B.SRC_RULE], "sold or swapped: another same-named sword is not taken")
	t.eq(B.row_of(B.evaluate(facts("n3|1", "always_day"), i), "sun")["why"], "always_day", "the fight's own refusal passes through")
	t.eq(B.row_of(B.evaluate(facts(), B.set_sun(i, 13)), "sun")["why"], "receiver_gone", "a weapon that can't receive here: its reason")
	var off := facts()
	off["sun"]["on"] = false
	var r := B.row_of(B.evaluate(off, i), "sun")
	t.eq([r["why"], r["kept"], r["use"]], [B.W_LOCKED, true, false], "not active this trip (faith changed): kept, not used")


static func run_hunt(t: TestCase) -> void:
	var i := B.set_hunt(B.empty_intents(), [], ["tempo", "regen"])
	t.eq(_use(B.evaluate(facts(), i), "hunt"), [true, {"main": "armor", "second": "tempo"}, B.W_OK, B.SRC_BAG], "no main preference: the recommendation, first preferred second")
	i = B.set_hunt(B.empty_intents(), ["tempo", "regen"], ["tempo", "armor"])
	t.eq(B.row_of(B.evaluate(facts(), i), "hunt")["value"], {"main": "tempo", "second": "armor"}, "the preferred main; the same mark skipped as second")
	var f := facts()
	f["hunt"]["mains"] = ["regen"]
	f["hunt"]["rec"] = "regen"
	f["hunt"]["options"] = {"regen": ["armor"]}
	t.eq(B.row_of(B.evaluate(f, B.set_hunt(B.empty_intents(), ["tempo"], ["armor"])), "hunt")["why"], B.W_NO_MARK, "the foe lacks the preferred main: the original rule")
	t.eq(B.row_of(B.evaluate(f, B.set_hunt(B.empty_intents(), [], ["tempo"])), "hunt")["why"], B.W_NO_MARK, "no preferred second on the foe")
	t.eq(B.row_of(B.evaluate(facts("n3|1", "", "only_one"), i), "hunt")["why"], "only_one", "a foe with one ability: its reason")
	t.eq(B.row_of(B.evaluate(facts(), B.set_hunt(B.empty_intents(), ["regen"], [])), "hunt")["why"], B.W_NONE, "a main alone is no split")


static func run_no_battle(t: TestCase) -> void:
	var i := B.set_hunt(B.set_sun(B.empty_intents(), 12), [], ["tempo"])
	var rows := B.evaluate(facts(""), i)
	for r in rows:
		t.eq([r["use"], r["why"], r["battle"], r["kept"]], [false, B.W_NO_BATTLE, "", true], "no foe yet: the intent is kept only, no battle id (%s)" % r["ability"])


static func run_lines(t: TestCase) -> void:
	var keep := UiText.lang
	UiText.lang = "zh"
	var i := B.set_hunt(B.set_sun(B.empty_intents(), 12), [], ["tempo"])
	var rows := B.evaluate(facts(), i)
	t.eq(B.line(B.row_of(rows, "sun")), "制式短剑 接收借明", "sun line")
	t.check(B.line(B.row_of(rows, "hunt")).begins_with("主目标"), "hunt line")
	t.eq(B.line(B.row_of(B.evaluate(facts(), B.empty_intents()), "sun")), "没有指定，照原规则", "no intent line")
	t.eq(B.submit_args(B.row_of(rows, "hunt")), {"hunt": ["tempo", "armor"]}, "what the host would submit (second, main)")
	t.eq(B.submit_args(B.row_of(rows, "sun")), {"sun": 12}, "sun submit args")
	UiText.lang = keep
