## P07-T15 get there light, carry enough (core): the start (64 capacity, 31 on the body, goods of 21 at C and D);
## the card's three rows (take at C: 4 time, 16 shield, the store kept; take at D: 3 time, 16 shield, the fourth step
## cashes; take nothing: 3 time, 0 shield); D goods of 20 (51 of 64 is below 80%: 8 shield) and 22 (16); at most one
## good; the fight only at D; before the fight a preview only; the A2 samples (fewer than three normal nodes, exactly
## half load, a return, a portal, a free step, 03S2 against a normal cut, base 1, too little gold, a cancel); undo,
## retry, sample switch restore goods, gold and store; hints; the global stream and the item counter untouched.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_brutus.gd")
const ROAD := preload("res://core/run/faith/p07_trial_brutus_road.gd")
const R := preload("res://core/run/faith/p07_brutus_load.gd")


static func _go(t: Dictionary, acts: Array) -> Dictionary:
	for a in acts:
		var r: Dictionary
		match String(a[0]):
			"step":
				r = T.step(t, int(a[1]))
			"pick":
				r = T.pick(t, String(a[1]))
			"fight":
				r = T.fight(t)
			"arm":
				r = T.arm(t)
			"disarm":
				r = T.disarm(t)
		if not bool(r["ok"]):
			return {"ok": false, "why": String(r["why"]), "trial": t}
		t = r["trial"]
	return {"ok": true, "why": "", "trial": t}


const WALK := [["step", 1], ["step", 2], ["step", 3]]


static func run_start(t) -> void:
	var p := ROAD.make(ROAD.S_ROAD)
	t.eq([p.cap(), p.body(), p.weight(), p.light(), p.held(), p.gold(), int(p.p2()["stored"]), p.cashed()],
		[64, 31, 31, true, ["03P1", "03P2"], 0, 0, 0], "64 capacity (Brutus's real one), 31 on the body, light, 03P1 + 03P2, nothing stored")
	t.eq([p.ground_of(3), p.ground_of(4), p.good_weight("c_crate"), p.good_weight("d_crate")], [["c_crate"], ["d_crate"], 21, 21], "a good of 21 at C and at D")
	var r := T.result(T.fresh())
	t.eq([r["state"], r["time"], r["preview"], r["gaps"]], [T.ST_NONE, 0, 0, [T.G_END, T.G_SHIELD]], "nothing done: no verdict")


static func run_card_rows(t) -> void:
	var c := _go(T.fresh(), WALK + [["pick", "c_crate"], ["step", 4], ["fight"]])
	var r := T.result(c["trial"])
	var last: Dictionary = (r["rows"] as Array).filter(func(x): return x["act"] == "step").back()
	t.eq([last["weight"], r["time"], r["shield"], r["stored"], last["p2"], r["state"], r["gaps"]],
		[52, 4, 16, 1, R.P_NOT_LIGHT, T.ST_NOT_YET, [T.G_TIME]], "take at C: leaves C at 52, 4 time, 16 shield, the store still there: over time")
	var d := _go(T.fresh(), WALK + [["step", 4], ["pick", "d_crate"], ["fight"]])
	r = T.result(d["trial"])
	last = (r["rows"] as Array).filter(func(x): return x["act"] == "step").back()
	t.eq([last["weight"], last["time"], last["p2"], r["time"], r["shield"], r["fight_weight"], r["stored"], r["state"]],
		[31, 0, R.P_OK, 3, 16, 52, 0, T.ST_MET], "take at D: leaves C at 31, the fourth step cashes the cut, 3 time, 16 shield at 52: met")
	t.eq([r["earlier"], r["shield_diff"]], [1, 0], "against the original: 1 earlier, the same shield")
	var n := _go(T.fresh(), WALK + [["step", 4], ["fight"]])
	r = T.result(n["trial"])
	t.eq([r["time"], r["shield"], r["state"], r["gaps"]], [3, 0, T.ST_NOT_YET, [T.G_SHIELD]], "take nothing: 3 time, no shield")
	var counts: Array = (T.result(d["trial"])["rows"] as Array).filter(func(x): return x["act"] == "step").map(func(x): return [x["count"], x["stored"]])
	t.eq(counts, [[R.C_OK, 0], [R.C_OK, 0], [R.C_OK, 1], [R.C_SPECIAL, 0]], "A, B, C count, the third stores the cut; D is the end, not a normal node")


static func run_weights(t) -> void:
	var acts := WALK + [["step", 4], ["pick", "d_crate"], ["fight"]]
	var r20 := T.result(_go(T.fresh(ROAD.S_D20), acts)["trial"])
	t.eq([r20["fight_weight"], r20["shield"], r20["state"]], [51, 8, T.ST_NOT_YET], "D of 20: 51 of 64 shows 80% but is below: 8 shield")
	t.eq([R.tier_of(51, 64), roundi(51.0 * 100.0 / 64.0)], [1, 80], "51 rounds to 80% on a panel, the tier is still the 50% one")
	var r22 := T.result(_go(T.fresh(ROAD.S_D22), acts)["trial"])
	t.eq([r22["fight_weight"], r22["shield"], r22["state"]], [53, 16, T.ST_MET], "D of 22: 53, 16 shield: met by the weight, not by a key")


static func run_refusals(t) -> void:
	var c := _go(T.fresh(), WALK + [["pick", "c_crate"], ["step", 4]])
	var again := T.pick(c["trial"], "d_crate")
	t.eq([again["ok"], again["why"], again["trial"]["acts"]], [false, T.W_ONE_ONLY, c["trial"]["acts"]], "a second good is refused, nothing changes")
	t.eq(String(T.fight(_go(T.fresh(), WALK)["trial"])["why"]), T.W_NOT_END, "the fight starts only at D")
	t.eq(String(T.step(T.fresh(), 2)["why"]), P07BrutusLoadPractice.X_NO_ROAD, "no road from the start to B")
	t.eq(String(T.pick(T.fresh(), "c_crate")["why"]), P07BrutusLoadPractice.X_NOT_HERE, "C's good is not here")
	var f := _go(T.fresh(), WALK + [["step", 4], ["fight"]])
	t.eq([String(T.step(f["trial"], 3)["why"]), String(T.pick(f["trial"], "d_crate")["why"]), String(T.fight(f["trial"])["why"])],
		[T.W_FOUGHT, T.W_FOUGHT, T.W_FOUGHT], "after the fight nothing moves")
	var pv := T.result(_go(T.fresh(), WALK + [["step", 4], ["pick", "d_crate"]])["trial"])
	t.eq([pv["state"], pv["preview"], pv["shield"]], [T.ST_PREVIEW, 16, -1], "at D with the good, not fought: a preview (16), no verdict")
	var q := T.quote(_go(T.fresh(), WALK)["trial"], 4)
	t.eq([q["time"], String(q["p2"]["why"])], [0, R.P_OK], "a quote of the fourth step: 0, the cut would be cashed; nothing moved")


static func run_samples(t) -> void:
	var walk4 := WALK + [["step", 4]]
	var s := T.result(_go(T.fresh(ROAD.S_SHORT), walk4)["trial"])
	t.eq([s["time"], s["stored"], s["counted"], (s["rows"] as Array)[1]["count"]], [4, 0, 2, R.C_SPECIAL], "B a shop: two normal nodes, nothing stored, 4 time")
	var h := T.result(_go(T.fresh(ROAD.S_HALF), walk4)["trial"])
	t.eq([h["time"], h["stored"], h["counted"], (h["rows"] as Array)[0]["count"]], [4, 0, 0, R.C_NOT_LIGHT], "exactly half load (32 of 64): nothing counts")
	var b := T.result(_go(T.fresh(), [["step", 1], ["step", 2], ["step", 1], ["step", 2], ["step", 3]])["trial"])
	t.eq((b["rows"] as Array).map(func(x): return x["count"]), [R.C_OK, R.C_OK, R.C_SEEN, R.C_SEEN, R.C_OK], "a return to A and B does not count again")
	var po := T.result(_go(T.fresh(ROAD.S_PORTAL), walk4)["trial"])
	t.eq([(po["rows"] as Array)[1]["kind"], (po["rows"] as Array)[1]["count"], po["stored"], po["time"]], ["teleport", R.C_NOT_WALK, 0, 4], "a portal to B: not walked, does not count, no cut")
	var fr := T.result(_go(T.fresh(ROAD.S_FREE), walk4)["trial"])
	t.eq([(fr["rows"] as Array)[3]["p2"], fr["stored"], fr["time"]], [R.P_ZERO, 1, 3], "a free step keeps the store")


static func run_dash(t) -> void:
	var cut := T.result(_go(T.fresh(ROAD.S_DASH), WALK + [["step", 4]])["trial"])
	var row: Dictionary = (cut["rows"] as Array)[3]
	t.eq([row["base"], row["time"], row["p2"], cut["stored"], cut["gold"]], [2, 1, R.P_OK, 0, 3], "the long road (2) with a normal cut: 1, the store spent, gold kept")
	var dash := T.result(_go(T.fresh(ROAD.S_DASH), WALK + [["arm"], ["step", 4]])["trial"])
	row = (dash["rows"] as Array)[3]
	t.eq([row["time"], row["s2_cut"], row["p2"], dash["stored"], dash["gold"], cut["time"], dash["time"]], [1, 1, R.P_S2, 1, 0, 4, 4], "03S2: 3 gold, 2 → 1, the store kept")
	var one := _go(T.fresh(ROAD.S_DASH1), WALK + [["arm"]])
	var r1 := T.step(one["trial"], 4)
	t.eq([r1["ok"], r1["why"], T.copy_of(one["trial"]).gold()], [false, R.W_NO_GAIN, 3], "base 1: nothing to gain, refused, no gold taken")
	var poor := _go(T.fresh(ROAD.S_POOR), WALK + [["arm"]])
	var rp := T.step(poor["trial"], 4)
	t.eq([rp["ok"], rp["why"], T.copy_of(poor["trial"]).gold()], [false, R.W_NO_GOLD, 2], "2 gold: refused, nothing taken")
	var can := _go(T.fresh(ROAD.S_DASH), WALK + [["arm"], ["disarm"], ["step", 4]])
	var rc := T.result(can["trial"])
	t.eq([rc["gold"], rc["stored"], (rc["rows"] as Array)[3]["dash"]], [3, 0, false], "a cancelled dash costs nothing")
	t.eq(String(T.arm(T.fresh())["why"]), T.W_NO_DASH, "without 03S2 there is no dash")
	t.eq(String(T.disarm(T.fresh(ROAD.S_DASH))["why"]), T.W_NOT_ARMED, "nothing to cancel")


static func run_undo(t) -> void:
	var c := _go(T.fresh(), WALK + [["pick", "c_crate"]])
	var u := T.undo(c["trial"])
	var p := T.copy_of(u["trial"])
	t.eq([p.carried(), p.ground_of(3), p.weight(), int(p.p2()["stored"]), p.clock()], [[], ["c_crate"], 31, 1, 3], "undo the pickup: the good back on C's ground, 31, the store kept")
	var u2 := T.undo(u["trial"])
	p = T.copy_of(u2["trial"])
	t.eq([p.here(), int(p.p2()["stored"]), int(p.p2()["count"]), p.clock()], [2, 0, 2, 2], "undo the arrival at C: back on B, count 2, no store")
	var d := _go(T.fresh(ROAD.S_DASH), WALK + [["arm"], ["step", 4]])
	p = T.copy_of(T.undo(d["trial"])["trial"])
	t.eq([p.gold(), int(p.p2()["stored"]), p.here()], [3, 1, 3], "undo a dash: gold and store back")
	var re := T.retry(d["trial"])
	t.eq([re["trial"]["acts"], re["trial"]["sample"], T.copy_of(re["trial"]).gold()], [[], ROAD.S_DASH, 3], "retry: the same sample from the start")
	var sw := T.switch_sample(d["trial"], ROAD.S_ROAD)
	t.eq([sw["trial"]["acts"], T.copy_of(sw["trial"]).held()], [[], ["03P1", "03P2"]], "switch: a fresh road")
	t.eq(String(T.undo(T.fresh())["why"]), T.W_NO_ACT, "nothing to undo")
	var goods: Array = T.goods(_go(T.fresh(), WALK + [["step", 4], ["pick", "d_crate"]])["trial"])
	t.eq(goods.map(func(x): return [x["key"], x["where"]]), [["c_crate", "ground"], ["d_crate", "carried"]], "goods keep their names, nothing copied")


static func run_hints(t) -> void:
	var c := _go(T.fresh(), WALK + [["pick", "c_crate"], ["step", 4], ["fight"]])
	var h := T.hint(c["trial"])
	t.eq((h["res"] as Array).map(func(x): return x[0]), ["h_diff", "h_time"], "first hint: against the original, what is missing")
	var h2 := T.hint(h["trial"])
	t.eq((h2["res"] as Array).map(func(x): return x[0]), ["h_diff", "h_time", "h_rule", "h_step", "h_step", "h_step", "h_step"], "second hint: the rule and each step")
	t.eq(String(T.hint(h2["trial"])["why"]), T.W_HINTS, "two hints at most")
	t.eq(h2["trial"]["acts"], c["trial"]["acts"], "hints move nothing")


static func run_untouched(t) -> void:
	seed(4242)
	var before := randi()
	seed(4242)
	var uid := ItemInstance._next_uid
	for s in ROAD.SAMPLE_KEYS:
		T.snapshot(_go(T.fresh(s), WALK + [["step", 4], ["pick", "d_crate"], ["fight"]])["trial"])
	t.eq([randi(), ItemInstance._next_uid], [before, uid], "the global stream and the item counter are untouched")
