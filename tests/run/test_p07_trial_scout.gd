## P07-T08 scouting challenge (core): the card's five rows on the two-way map, judged only after a settle; quote before
## paying; Peek then detour; no way in; a non-adjacent step; passing the same place again; a second Peek refused; undo
## of a payment; retry; leaving before reaching the foe; other samples; hints never pick a place or a payment.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_scout.gd")
const SC := preload("res://core/run/faith/p07_andreus_combos_scout.gd")


## Walk / peek through [param steps] (strings = places, ints = quote then confirm); stops at the first refusal
static func _go(t: Dictionary, steps: Array) -> Dictionary:
	for s in steps:
		var r: Dictionary
		if s is int:
			r = T.quote(t, int(s))
			if bool(r["ok"]):
				r = T.confirm(r["trial"])
		else:
			r = T.walk(t, String(s))
		if not bool(r["ok"]):
			return {"ok": false, "why": String(r["why"]), "trial": t, "at": s}
		t = r["trial"]
	return {"ok": true, "why": "", "trial": t}


static func _settled(steps: Array, sample := "two_ways") -> Dictionary:
	var g := _go(T.fresh(sample), steps)
	var r := T.settle(g["trial"])
	return r["res"] if bool(r["ok"]) else {}


static func run_card_rows(t) -> void:
	# [route, extra, left, foe first move, state]
	var rows := [
		[["A", "E"], 0, 130, 16, T.NOT_YET],
		[["A", 2, "E"], 2, 130, 24, T.NOT_YET],
		[["A", 3, "E"], 3, 130, 28, T.MET],
		[["A", "C", "B", 2, "E"], 4, 120, 28, T.MET],
		[["A", "C", "B", 3, "E"], 5, 120, 32, T.NOT_YET],
	]
	for row in rows:
		var r := _settled(row[0])
		var mine: Dictionary = r.get("mine", {})
		t.eq([mine.get("extra"), mine.get("left"), mine.get("foe"), mine.get("me"), r.get("state")], [row[1], row[2], row[3], 24, row[4]],
			"two ways %s: extra / left / foe / me / verdict" % str(row[0]))
		var base: Dictionary = r.get("base", {})
		t.eq([base.get("extra"), base.get("left"), base.get("foe"), base.get("steps"), base.get("paid")], [0, 130, 16, 2, 0],
			"direct with the same cards beside it %s" % str(row[0]))
	var same := _settled(["A", 2, "E"])
	t.eq((same["gaps"] as Array).map(func(g): return g["key"]), [T.G_SAME], "Peek 2 straight in: same second only")
	var over := _settled(["A", "C", "B", 3, "E"])
	t.eq((over["gaps"] as Array).map(func(g): return [g["key"], g["have"], g["need"]]), [[T.G_BUDGET, 5, 4]], "detour + Peek 3: over by one")
	var early := _settled(["A", "E"])
	t.eq((early["gaps"] as Array).map(func(g): return g["key"]), [T.G_LATE], "straight in: the foe moves earlier")


static func run_judged_by_events(t) -> void:
	var g := _go(T.fresh("two_ways"), ["A", 3])
	t.eq(T.verdict(g["trial"]), T.NONE, "standing beside it with Peek 3: nothing judged before arriving and settling")
	var r := T.settle(g["trial"])
	t.eq([r["ok"], r["why"]], [false, T.X_NOT_AT], "settle away from the foe refused")
	var at := T.walk(g["trial"], "E")["trial"] as Dictionary
	t.eq(T.verdict(at), T.NONE, "arrived but not settled: still nothing")
	var done := T.settle(at)["trial"] as Dictionary
	t.eq(T.verdict(done), T.MET, "arrived and settled: met")
	t.eq([T.walk(done, "A")["why"], T.quote(done, 1)["why"], T.settle(done)["why"]], [T.X_SETTLED, T.X_SETTLED, T.X_SETTLED],
		"after the settle nothing more moves until undo or retry")
	# same moves in another order give the same result: judged by the record, not by a route name
	var a := _settled(["A", "C", "B", 2, "E"])
	var b := _settled(["A", "C", "A", "C", "B", 2, "E"])
	t.eq([b["mine"]["extra"], b["state"]], [6, T.NOT_YET], "going back and forth costs steps (extra 6): not met")
	t.eq([a["mine"]["marks"], b["mine"]["marks"]], [2, 2], "passing A and C again gives no further Mark")


static func run_quote_and_refusals(t) -> void:
	var t0 := _go(T.fresh("two_ways"), ["A"])["trial"] as Dictionary
	var q := T.quote(t0, 2)
	t.eq([q["ok"], q["res"]["pay"], q["res"]["insight"], q["res"]["foe"], q["res"]["extra"]], [true, 2, 3, 24, 1], "quote: pay 2 → insight 3, foe 2.4 s, extra 1")
	t.eq([int(t0["rec"]["paid"]), int(q["trial"]["rec"]["paid"])], [0, 0], "quoting pays nothing")
	var skipped := T.skip(q["trial"])["trial"] as Dictionary
	t.eq([int(skipped["quote"]), T.confirm(skipped)["why"]], [0, T.X_QUOTE], "give up the Peek: nothing to confirm")
	var paid := T.confirm(q["trial"])["trial"] as Dictionary
	t.eq(int(paid["rec"]["paid"]), 2, "confirm pays 2")
	t.eq(T.quote(paid, 1)["why"], SC.X_PROBED, "a second Peek is refused")
	var back := T.undo(paid)["trial"] as Dictionary
	t.eq([int(back["rec"]["paid"]), int(back["rec"]["probe"]), T.quote(back, 3)["ok"]], [0, 0, true], "undo the payment: Peek open again")
	t.eq(T.quote(T.fresh("two_ways"), 1)["why"], SC.X_NOT_BESIDE, "Peek only beside the foe")
	t.eq(T.quote(t0, 4)["why"], SC.X_RANGE, "Peek 1 to 3 only")
	t.eq(T.walk(T.fresh("two_ways"), "E")["why"], SC.X_NOT_NEXT, "no jump across a link that isn't there (S → E)")
	t.eq(T.walk(t0, "B")["why"], SC.X_NOT_NEXT, "A → B is not a link")
	t.eq(T.undo(T.fresh("two_ways"))["why"], T.X_NOTHING, "nothing to undo at the start")
	# peek first, then detour: B can't peek again
	var pd := _go(T.fresh("two_ways"), ["A", 3, "C", "B"])
	t.eq(T.quote(pd["trial"], 2)["why"], SC.X_PROBED, "peeked at A, then at B: refused")
	var pdr := T.settle(T.walk(pd["trial"], "E")["trial"])["res"] as Dictionary
	t.eq([pdr["mine"]["extra"], pdr["mine"]["foe"], pdr["state"]], [5, 32, T.NOT_YET], "peek 3 then detour: extra 5, over the budget")


static func run_retry_and_leave(t) -> void:
	var g := _go(T.fresh("two_ways"), ["A", "C", "B", 2, "E"])
	var done := T.settle(T.set_goal(g["trial"], true)["trial"])["trial"] as Dictionary
	var again := T.retry(done)["trial"] as Dictionary
	t.eq([again["rec"]["at"], int(again["rec"]["steps"]), (again["undo"] as Array).size(), T.verdict(again), again["goal"]],
		["S", 0, 0, T.NONE, true], "retry: same conditions from the start, goal kept open, no result")
	var undone := T.undo(done)["trial"] as Dictionary
	t.eq([undone["rec"]["at"], T.verdict(undone)], ["B", T.NONE], "undo after a settle: back before E, the result goes")
	var left := _go(T.fresh("two_ways"), ["A", 3])["trial"] as Dictionary
	t.eq([T.verdict(left), (left["settled"] as Dictionary).is_empty()], [T.NONE, true], "leaving before the foe: nothing recorded as a result")
	var folded := T.set_goal(T.hint(done)["trial"], false)["trial"] as Dictionary
	t.eq([int(folded["hint"]), T.verdict(folded)], [0, T.MET], "fold the goal: hints go, the result stays")


static func run_samples(t) -> void:
	var nw := T.fresh("no_way")
	t.eq([T.verdict(nw), T.walk(nw, "A")["ok"], T.walk(T.walk(nw, "A")["trial"], "E")["why"]], [T.NO_ROUTE, true, SC.X_NOT_NEXT],
		"no way in: no comparable route, E can't be reached")
	t.eq(T.hints(nw, 1).map(func(h): return h["key"]), ["h_no_way"], "no way in: the hint says so, no made-up result")
	var de := _settled(["A", 3, "E"], "dead_end")
	t.eq([de["mine"]["extra"], de["mine"]["left"], de["mine"]["foe"], de["state"]], [3, 130, 28, T.MET], "dead end: A, Peek 3 meets it")
	var be := _settled(["X", 3, "E"], "bad_entry")
	t.eq([be["mine"]["marks"], be["mine"]["left"], be["mine"]["foe"], be["state"]], [0, 140, 24, T.NOT_YET], "bad entry: no Mark, 140 left, same second")
	t.eq((be["gaps"] as Array).map(func(g): return g["key"]), [T.G_LEFT, T.G_SAME], "bad entry: Health and same second")
	var sp := _settled(["A", 3, "E"], "second_past")
	t.eq(sp["state"], T.MET, "second past: A, Peek 3 meets it")
	var sw := T.change_sample(T.set_goal(T.fresh("two_ways"), true)["trial"], "dead_end")["trial"] as Dictionary
	t.eq([sw["sample"], sw["goal"], sw["rec"]["at"]], ["dead_end", true, "S"], "switching sample: fresh, goal kept")


static func run_hints(t) -> void:
	var nt := T.fresh("two_ways")
	t.eq(T.hints(nt, 1).map(func(h): return h["key"]), ["h_settle_first"], "before a settle: settle first")
	var r := T.settle(_go(T.fresh("two_ways"), ["A", "C", "B", 3, "E"])["trial"])["trial"] as Dictionary
	var h1 := T.hints(r, 1)
	t.eq(h1.map(func(h): return h["key"]), ["h_road", "h_paid", "h_gap_budget"], "level 1: road, Peek paid, the unmet goal")
	t.eq([h1[0]["n"], h1[1]["n"], h1[2]["have"], h1[2]["need"]], [2, 3, 5, 4], "level 1 numbers: 2 more steps, 3 paid, 5 > 4")
	var h2 := T.hints(r, 2)
	t.eq(h2.slice(3).map(func(h): return h["key"]), ["h_sides", "h_together"], "level 2: sides and Peek together move the first strike")
	t.eq([h2[3]["n"], h2[3]["step"]], [2, 4], "this map gives at most 2 Marks; each layer 0.4 s")
	for h in h2:
		t.check(not h.has("to") and not h.has("pay"), "hint %s names no place and no payment" % h["key"])
	t.eq(int(T.hint(T.hint(T.hint(r)["trial"])["trial"])["trial"]["hint"]), 2, "two levels at most")
