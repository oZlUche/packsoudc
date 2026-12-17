## P07-T28 challenge again on the spot (core): the fixed start (theft lands, take, tidy, slip: 1 left, countdown 3, 0
## steps, still on E, the enemy stays); the card's three ways (straight to B; A, back to E, free escape, B; again on E,
## free escape, B) and the verdict from the module's state, not from the keys; A2: read back still on E with the item
## and the pool's gap, a re-challenge takes no step, the new encounter starts empty, the free escape is back, the next
## hand previews 70 %; a swapped enemy is not the original; a dropped first item never meets; walking before escaping,
## re-challenging away from E, A straight to B, a zero countdown, a resend and a stale page all change nothing; zero
## chances and nothing stolen still escape for free; Marcus' failed escape is a fight at once and no walking; undo,
## retry and sample switches replay from the fixed state; hints; the global stream and item counter untouched.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_revisit.gd")
const R := preload("res://core/run/faith/p07_action_choice.gd")


static func _go(t: Dictionary, acts: Array) -> Dictionary:
	for a in acts:
		var r := T.act(t, a)
		if not bool(r["ok"]):
			return {"ok": false, "why": String(r["why"]), "trial": t, "res": r["res"]}
		t = r["trial"]
	return {"ok": true, "why": "", "trial": t}


static func _r(acts: Array, sample := T.SM_MAIN) -> Dictionary:
	return T.result(_go(T.fresh(sample), acts)["trial"])


static func run_start(t) -> void:
	var o := T.origin(T.SM_MAIN)
	t.eq([o["pos"], o["left"], o["countdown"], o["steps"], o["enc"], o["inst"], o["stay"], o["carried"]], ["E", 1, 3, 0, 1, 1, true, [o["got"]]],
		"after the slip: on E, 1 left, countdown 3, 0 steps, encounter 1, enemy 1, carrying the first item")
	t.check(String(o["got"]) != "", "the first theft landed on an item")
	var r := T.result(T.fresh())
	t.eq([r["state"], r["original"]["pos"], r["original"]["steps"], r["original"]["countdown"], r["original"]["new_enc"]],
		[T.ST_NONE, "B", 1, 2, 0], "nothing done yet: no verdict; the original walked straight to B (1 step, 2 left), no new encounter")
	var p := T.base(T.SM_MAIN)
	t.eq([(p.st["enemy"]["pool"] as Array).size(), p.st["enemy"]["hands"]], [2, 1], "read back: the pool keeps its gap, one hand spent")


static func run_routes(t) -> void:
	var d := T.route("direct")
	t.eq([d["pos"], d["steps"], d["countdown"], d["new_enc"], d["verdict"]["gaps"]], ["B", 1, 2, 0, [T.G_MEET]], "straight to B: 1 step, 2 left, not met again")
	var x := T.route("detour")
	t.eq([x["pos"], x["steps"], x["countdown"], x["new_enc"], x["verdict"]["gaps"]], ["B", 3, 0, 1, [T.G_STEPS]], "A, E, free escape, B: met again but 3 steps, 0 left")
	var a := T.route("again")
	t.eq([a["pos"], a["steps"], a["countdown"], a["new_enc"], a["got_kept"], a["left"], a["same_enemy"], a["verdict"]["state"]],
		["B", 1, 2, 1, true, 1, true, T.ST_MET], "again on E, free escape, B: 1 step, same enemy, item kept, 1 left: met")


static func run_verdict(t) -> void:
	var g := _r([["again"], ["req", R.A_FREE], ["walk", "B"]])
	t.eq([g["state"], g["gaps"]], [T.ST_MET, []], "the player's own way: met")
	var h := _r([["again"], ["req", R.A_FREE], ["save"], ["walk", "B"]])
	t.eq(h["state"], T.ST_MET, "a read back in the middle: still met (no automatic route)")
	var s := _r([["swap"], ["req", R.A_FREE], ["walk", "B"]])
	t.eq([s["state"], s["gaps"], s["mine"]["inst"]], [T.ST_NOT_YET, [T.G_ENEMY], 2], "a swapped enemy on E is not the original")
	var w := _r([["walk", "A"], ["walk", "E"], ["req", R.A_FREE], ["walk", "B"]])
	t.eq(w["gaps"], [T.G_STEPS], "the way round: too many steps")
	var e := _r([["again"], ["req", R.A_FREE]])
	t.eq(e["gaps"], [T.G_WHERE], "still on E: not on B")


static func run_a2_page(t) -> void:
	var g := _go(T.fresh(), [["again"]])
	var m: Dictionary = T.result(g["trial"])["mine"]
	t.eq([m["pos"], m["steps"], m["countdown"], m["enc"], m["hits"], m["cells"], m["stay"], m["got_kept"]], ["E", 0, 3, 2, 0, 0, false, true],
		"re-challenge: no step, no time, encounter 2, nothing stolen this time, the item kept")
	t.eq([m["steal_pct"], m["left"]], [70, 1], "the same enemy's next hand previews 70 %, 1 left")
	var rows := {}
	for r in m["rows"]:
		rows[String(r["id"])] = r
	t.eq([rows.has(R.A_FREE), String(rows[R.A_FREE]["why"]), int(rows[R.A_FREE]["cost"]), rows.has(R.A_SLIP)], [true, "", 0, false], "the free escape is back")


static func run_a2_refusals(t) -> void:
	var g := _go(T.fresh(), [["again"]])
	t.eq(String(T.act(g["trial"], ["walk", "B"])["why"]), P07ActionChoicePractice.X_NO_STAGE, "walking before escaping: refused")
	var b := _go(T.fresh(), [["walk", "B"]])
	t.eq(String(T.act(b["trial"], ["again"])["why"]), P07ActionChoicePractice.X_NO_STAGE, "re-challenging away from E: refused")
	var a := _go(T.fresh(), [["walk", "A"]])
	t.eq(String(T.act(a["trial"], ["walk", "B"])["why"]), P07ActionChoicePractice.X_BAD, "A straight to B: refused")
	var z := _go(T.fresh(), [["walk", "A"], ["walk", "E"], ["req", R.A_FREE], ["walk", "A"]])
	t.eq([T.result(z["trial"])["mine"]["countdown"], String(T.act(z["trial"], ["walk", "E"])["why"])], [0, P07ActionChoicePractice.X_TIME], "countdown 0: no more walking")
	var q := _go(T.fresh(), [["again"], ["req", R.A_STEAL]])
	var before: Dictionary = T.result(q["trial"])["mine"]
	var rs := T.act(q["trial"], ["resend"])
	t.eq([rs["ok"], rs["why"], rs["res"]["res"]["replay"]], [false, T.W_REPLAY, true], "the same request again: the first answer, marked as a replay")
	t.eq([T.result(rs["trial"])["mine"]["left"], T.result(rs["trial"])["mine"]["hands"]], [before["left"], before["hands"]], "no second payment, no second hand")
	var st := T.act(_go(T.fresh(), [["again"]])["trial"], ["stale", R.A_FREE])
	t.eq([st["why"], T.result(st["trial"])["mine"]["stay"]], [P07ActionChoicePractice.X_STALE, false], "an old page version: refused, nothing changes")
	var old := _go(T.fresh(), [["again"], ["req", R.A_FREE], ["walk", "A"], ["walk", "E"]])
	t.eq(String(T.act(old["trial"], ["resend"])["why"]), P07ActionChoicePractice.X_STALE, "a request from an earlier encounter cannot open anything again")
	t.eq(String(T.act(T.fresh(), ["resend"])["why"]), T.W_NONE, "nothing confirmed yet to send again")


static func run_a2_samples(t) -> void:
	var o := T.origin(T.SM_ZERO)
	t.eq(o["left"], 0, "zero sample: no chance left after the slip")
	var z := _r([["again"], ["req", R.A_FREE], ["walk", "B"]], T.SM_ZERO)
	t.eq([z["mine"]["pos"], z["mine"]["left"], z["state"]], ["B", 0, T.ST_COMPARE], "zero chances, nothing stolen this time: the free escape still works")
	var d := _r([["again"], ["req", R.A_FREE], ["walk", "B"]], T.SM_DROP)
	t.eq([d["mine"]["got_kept"], T.judge(d["mine"])["gaps"]], [false, [T.G_ITEM]], "the first item dropped: never met")
	var p := T.origin(T.SM_PLAIN)
	t.eq([p["stay"], p["stage"], p["pos"]], [false, R.ST_DONE, "E"], "Marcus: the escape roll failed, the fight started")
	t.eq(String(T.act(T.fresh(T.SM_PLAIN), ["walk", "B"])["why"]), P07ActionChoicePractice.X_NO_STAGE, "after a failed escape: no walking")


static func run_undo(t) -> void:
	var g := _go(T.fresh(), [["again"], ["req", R.A_FREE], ["walk", "B"]])
	var u := T.undo(g["trial"])
	t.eq([T.result(u["trial"])["mine"]["pos"], T.result(u["trial"])["mine"]["stay"]], ["E", true], "undo: back on E after the free escape")
	var s := T.switch_sample(g["trial"], T.SM_ZERO)
	t.eq([s["trial"]["acts"], s["trial"]["hint"], s["trial"]["sample"]], [[], 0, T.SM_ZERO], "a sample switch carries nothing over")
	var re := T.retry(T.hint(T.show_goal(g["trial"])["trial"])["trial"])
	t.eq([re["trial"]["acts"], re["trial"]["hint"], re["trial"]["goal"]], [[], 0, true], "retry: no old hint, goal kept")
	t.eq(String(T.undo(T.fresh())["why"]), T.W_NO_ACT, "nothing to undo")


static func run_hints(t) -> void:
	var g := _go(T.fresh(), [["walk", "B"]])
	var h := T.hint(g["trial"])
	t.eq(h["res"], [["h_meet", [0]]], "first hint: not met again")
	var h2 := T.hint(h["trial"])
	t.eq(h2["res"], [["h_meet", [0]], ["h_again", []]], "second hint: a new encounter is not a new enemy")
	t.eq(String(T.hint(h2["trial"])["why"]), T.W_HINTS, "two hints at most")
	var w := T.hint(_go(T.fresh(), [["walk", "A"], ["walk", "E"], ["req", R.A_FREE], ["walk", "B"]])["trial"])
	t.eq(w["res"], [["h_steps", [3]]], "the way round: the steps are short")
	var m := T.hint(_go(T.fresh(), [["again"], ["req", R.A_FREE], ["walk", "B"]])["trial"])
	t.eq(m["res"], [["h_met", []]], "met: the hint says so")


static func run_untouched(t) -> void:
	seed(4242)
	var before := randi()
	seed(4242)
	var uid := ItemInstance._next_uid
	for sm in T.SAMPLES:
		for id in T.ROUTE_ORDER:
			T.snapshot(_go(T.fresh(sm), T.ROUTES[id])["trial"])
	t.eq([randi(), ItemInstance._next_uid], [before, uid], "the global stream and the item counter are untouched")
