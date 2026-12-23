## P07-T34 reach node 6 with two waymarks (core): FULL map, start 0, two changes, 04P2 and 04S2; the card's five rows
## (6 then 9, 9 then 6, only 6, only 1, only 6 walking away and back) read from step_to's receipts and the clock; the
## original (same seed, choices and route, no 04P2) pays every step; A2: 04S3 keeping the old type spends and locks
## but gives no waymark; 9 without 04S2, 8 with progress and a cross-road step to 6 are refused with nothing spent;
## read back before and after the first step; a second confirm and an older callback; standing still; unused
## waymarks lapse at a chapter change; after two are used no further step is cheaper; undo, retry, hints; the global
## stream and the item counter untouched.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_waymark.gd")
const R := preload("res://core/run/faith/p07_star_reroll.gd")


static func _ch(t: Dictionary, id: int, far := false) -> Dictionary:
	return T.confirm(T.set_far(T.choose(t, id)["trial"], far)["trial"])


static func _steps(r: Dictionary) -> Array:
	var out: Array = []
	for row in r["rows"]:
		if String(row["kind"]) == "step":
			out.append([int(row["to"]), int(row["time"]), int(row["marker"])])
	return out


static func run_start(t) -> void:
	var r := T.result(T.fresh())
	t.eq([r["state"], r["here"], r["left"], r["clock"], r["markers"], r["held"]], [T.ST_NONE, 0, 2, 0, [], ["04P2", "04S2"]],
		"start: at 0, two changes, no waymark, held 04P2 and 04S2")
	var by := {}
	for row in r["targets"]:
		by[int(row["id"])] = row
	t.eq([by[1]["dist"], by[5]["dist"], by[6]["dist"], by[9]["dist"]], [1, 2, 2, 3], "1, 5, 6 and 9 with their edges")
	t.eq([by[9]["why"], by[9]["why_far"], by[8]["why"]], [R.N_NEEDS_FAR, "", R.N_PROGRESS], "9 needs 04S2; 8 has progress")
	var pv := T.preview(T.choose(T.fresh(), 6)["trial"])
	t.check(pv["why"] == "" and not (pv["chances"] as Array).is_empty() and not pv.has("types"), "preview: chances only, no result")


static func run_rows(t) -> void:
	var a := T.route("six_nine")
	t.eq([_steps(a), a["here"], a["clock"], a["state"]], [[[3, 0, 6], [6, 0, 9]], 6, 0, T.ST_MET], "6 then 9, 0→3→6: first step uses 6's, second 9's, both 0")
	var b := T.route("nine_six")
	t.eq([_steps(b), b["state"]], [[[3, 0, 9], [6, 0, 6]], T.ST_MET], "9 then 6: 9's first, then 6's, met")
	var c := T.route("six_only")
	t.eq([_steps(c), c["gaps"]], [[[3, 0, 6], [6, 1, -1]], [T.G_MARKS, T.G_TIME]], "only 6: 0 then 1, one waymark short")
	var d := T.route("one_only")
	t.eq([_steps(d), d["markers"], d["gaps"]], [[[3, 1, -1], [6, 1, -1]], [], [T.G_MARKS, T.G_TIME]], "only 1: one edge gives no waymark, 2 in all")
	var e := T.route("six_back")
	t.eq([_steps(e), e["here"], e["gaps"]], [[[2, 1, -1], [0, 0, 6]], 0, [T.G_WHERE, T.G_MARKS, T.G_TIME]], "only 6, 0→2→0: away pays, back uses it, not there")
	var o: Dictionary = a["original"]
	t.eq([o["here"], o["clock"], o["walk"]["used"]], [6, 2, []], "original without 04P2: same route, 2 time")


static func run_refusals(t) -> void:
	var t0 := T.fresh()
	var n9 := _ch(t0, 9, false)
	t.eq([n9["ok"], n9["why"], T.result(n9["trial"])["left"]], [false, R.N_NEEDS_FAR, 2], "9 without 04S2 on: refused, nothing spent")
	var p8 := _ch(t0, 8, true)
	t.eq([p8["why"], T.result(p8["trial"])["left"]], [R.N_PROGRESS, 2], "8 with progress: refused")
	var s6 := T.step(_ch(t0, 6)["trial"], 6)
	t.eq([s6["ok"], T.result(s6["trial"])["markers"].size(), T.result(s6["trial"])["clock"]], [false, 1, 0], "0 straight to 6: no road, the waymark stays")
	t.eq(T.step(t0, 0)["why"], T.W_STAY, "a step to where you stand moves nothing")
	t.eq(T.confirm(t0)["why"], T.W_NO_PICK, "nothing chosen")
	var cn: Dictionary = T.cancel(T.set_far(T.choose(t0, 9)["trial"], true)["trial"])["trial"]
	t.eq([cn["target"], cn["far"], T.result(cn)["left"]], [-1, false, 2], "cancel: nothing spent")


static func run_regret(t) -> void:
	var t0 := T.fresh(T.SM_REGRET)
	var c := _ch(t0, 6)
	var r := T.result(c["trial"])
	t.eq([c["ok"], (r["pending"] as Dictionary).is_empty(), r["markers"], r["left"]], [true, false, [], 1], "04S3: the result waits, nothing given yet")
	var k := T.keep(c["trial"])
	var rk := T.result(k["trial"])
	t.eq([rk["markers"], rk["left"]], [[], 1], "keep the old type: spent, no waymark")
	t.eq(_ch(k["trial"], 6)["why"], R.N_CHANGED, "and 6 is locked this chapter")
	var ad := T.result(T.adopt(c["trial"])["trial"])
	t.eq((ad["markers"] as Array).size(), 1, "adopt: one waymark")
	t.eq(T.route("six_nine", T.SM_REGRET)["state"], T.ST_COMPARE, "the regret sample compares only")


static func run_back_and_again(t) -> void:
	var two: Dictionary = _ch(_ch(T.fresh(), 6)["trial"], 9, true)["trial"]
	var s0: Dictionary = T.save(two)["trial"]
	t.eq(T.result(s0)["markers"].size(), 2, "read back before the first step: both waymarks")
	var s1: Dictionary = T.save(T.step(s0, 3)["trial"])["trial"]
	var r1 := T.result(s1)
	t.eq([r1["here"], r1["markers"].size(), r1["clock"]], [3, 1, 0], "read back after the first step: at 3, one left, 0 time")
	t.eq(T.result(T.step(s1, 6)["trial"])["state"], T.ST_MET, "and the second step still uses it")
	var again := T.resend(two)
	t.eq([again["why"], T.result(again["trial"])["left"]], [T.W_REPLAY, 0], "a second confirm: nothing spent again")
	t.eq(T.resend(T.fresh())["why"], T.W_NONE, "nothing to resend")
	var y: Dictionary = T.retry(two)["trial"]
	var cb := T.callback(y, int(two["gen"]), func(tt): return T.step(tt, 3))
	t.eq([cb["why"], (cb["trial"]["acts"] as Array).size()], [T.W_STALE, 0], "an older copy's callback cannot touch the new one")
	var lapse: Dictionary = T.next_chapter(two)["trial"]
	var rl := T.result(lapse)
	t.eq([rl["ch"], rl["markers"], rl["left"]], [2, [], 2], "chapter change: unused waymarks lapse")
	t.eq(int(T.step(lapse, 3)["res"]["time"]), 1, "the new chapter's first step pays")
	var met := T.route_trial("six_nine")
	var on: Dictionary = T.step(met, 9)["res"]
	t.eq([int(on["time"]), int(on["marker"])], [1, -1], "after two are used, nearing again costs as usual")


static func run_undo_hints(t) -> void:
	var m := T.route_trial("six_nine")
	var u: Dictionary = T.undo(m)["trial"]
	t.eq([T.result(u)["here"], T.result(u)["markers"].size()], [3, 1], "undo: back at 3 with one waymark")
	var rt: Dictionary = T.retry(T.show_goal(m)["trial"])["trial"]
	t.eq([(rt["acts"] as Array).size(), rt["goal"]], [0, true], "retry: fresh, goal kept")
	t.eq(T.undo(T.fresh())["why"], T.W_NO_ACT, "nothing to undo")
	var h := T.hint(T.route_trial("six_only"))
	t.eq(h["res"], [["h_short", [6, 2, 1, 1]]], "level 1: at 6, 2 steps, 1 time, 1 waymark")
	var h2 := T.hint(h["trial"])
	t.eq((h2["res"] as Array).back(), ["h_dist", [[1, 6, 2, 1]]], "level 2: step 1 brought 6 from 2 to 1")
	t.eq(T.hint(m)["res"], [["h_met", []]], "met")
	t.eq(T.hint(T.fresh(T.SM_REGRET))["res"], [["h_compare", []]], "the regret sample")
	t.eq(T.hint(h2["trial"])["why"], T.W_HINTS, "two levels only")


static func run_untouched(t) -> void:
	seed(4242)
	var before := randi()
	seed(4242)
	var uid := ItemInstance._next_uid
	for sm in T.SAMPLES:
		for id in T.ROUTE_ORDER:
			T.snapshot(T.route_trial(id, sm))
	t.eq([randi(), ItemInstance._next_uid], [before, uid], "the global stream and the item counter are untouched")
