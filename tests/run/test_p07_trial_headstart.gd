## P07-T23 block the first blow (core): the start (Head Start, one Seeing Through, insight 1 or 2, no Wait, no Feint);
## the card's table (insight 1: +3, blocks 6, loses 2, Head Start over, no more; insight 2: +3, blocks 8, loses 0,
## +6, 9 in all); the verdict from the receipts (absorbed, real loss, Seeing Through used, insight unchanged, both
## sources), not from the total; the guess never judged; step by step or all at once; a re-pick replays the same events;
## A2: a self loss after the first hit or before it, a blow fully held (0) keeps Seeing Through, a counter or a miss does
## not advance the count, a multi-segment hit counts once, a trailing blow of 1 is not seen through; a resend shows the
## gain once; undo, retry and scene switches carry nothing over; hints; the global stream and the item counter untouched.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_headstart.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")


static func _go(t: Dictionary, acts: Array) -> Dictionary:
	for a in acts:
		var r: Dictionary
		match String(a[0]):
			"pick":
				r = T.pick(t, int(a[1]))
			"guess":
				r = T.guess(t, int(a[1]))
			"step":
				r = T.step(t)
			"all":
				r = T.reveal_all(t)
			"resend":
				r = T.resend(t)
			"scene":
				r = T.switch_scene(t, String(a[1]))
		if not bool(r["ok"]):
			return {"ok": false, "why": String(r["why"]), "trial": t}
		t = r["trial"]
	return {"ok": true, "why": "", "trial": t}


static func _r(acts: Array, scene := T.SC_MAIN) -> Dictionary:
	return T.result(_go(T.fresh(scene), acts)["trial"])


static func run_start(t) -> void:
	var s := T.start(2)
	t.eq([s["head"], s["see"], s["insight"], s["wait"], s["sure"], s["layers"]], [true, 1, 2, 0, 0, 1], "a copy: Head Start, one Seeing Through, insight 2, no Wait, no Feint")
	var r := T.result(T.fresh())
	t.eq([r["state"], r["shown"], r["count"], r["mine"]], [T.ST_NONE, 0, 3, {}], "nothing picked or shown: no verdict")


static func run_card_rows(t) -> void:
	var one: Dictionary = _r([["pick", 1], ["all"]])["mine"]
	t.eq([one["gains"], one["blows"][0]["absorbed"], one["blows"][0]["loss"], one["head_over"], one["total"]], [[3, 0], 6, 2, true, 3],
		"insight 1: +3, blocks 6, loses 2, Head Start over, 3 in all")
	var two := _r([["pick", 2], ["all"]])
	var m: Dictionary = two["mine"]
	t.eq([m["gains"], m["blows"][0]["absorbed"], m["blows"][0]["loss"], m["head_over"], m["total"], m["see_used"], m["insight_after"]],
		[[3, 6], 8, 0, false, 9, true, 2], "insight 2: +3, blocks 8, loses 0, +6, 9 in all; Seeing Through used, insight kept")
	t.eq([two["state"], two["gaps"]], [T.ST_MET, []], "insight 2 meets the goal")
	var o := _r([["pick", 1], ["all"]])
	t.eq([o["state"], o["gaps"]], [T.ST_NOT_YET, [T.G_BLOCK, T.G_LOSS, T.G_SECOND]], "insight 1: the blow got through, life lost, no second gain")
	t.eq(two["original"]["gains"], [3, 0], "the original column stays insight 1 on the same events")
	t.eq([(m["lines"] as Array).map(func(x): return x["id"]), (two["original"]["lines"] as Array).map(func(x): return x["id"])],
		[["m1", "f1", "m2"], ["m1", "f1", "m2"]], "both columns run the same event ids")
	var blow: Dictionary = m["lines"][1]
	t.eq([blow["roll"], blow["src"]], [99, D.SRC_ROLL_MISS], "roll 99: no chance dodge")


static func run_guess(t) -> void:
	var g := _r([["pick", 2], ["guess", 3], ["all"]])
	t.eq([g["state"], g["second"], g["guess_right"]], [T.ST_MET, 6, false], "a wrong guess: still met")
	var h := _r([["pick", 1], ["guess", 0], ["all"]])
	t.eq([h["second"], h["guess_right"], h["state"]], [0, true, T.ST_NOT_YET], "a right guess: still not met")
	t.eq(String(_go(T.fresh(), [["guess", 5]])["why"]), T.W_BAD, "only the listed guesses")


static func run_steps(t) -> void:
	var a := _r([["pick", 2], ["step"]])
	t.eq([a["shown"], a["mine"]["gains"], a["state"], a["gaps"]], [1, [3], T.ST_NOT_YET, [T.G_SHOW]], "one step: +3 so far, not all shown")
	var b := _r([["pick", 2], ["step"], ["step"], ["step"]])
	var c := _r([["pick", 2], ["all"]])
	t.eq([b["mine"]["gains"], b["state"]], [c["mine"]["gains"], c["state"]], "step by step = all at once")
	t.eq(String(_go(T.fresh(), [["all"], ["step"]])["why"]), T.W_ALL, "nothing left to show")
	var p := _go(T.fresh(), [["pick", 1], ["all"], ["pick", 2]])
	t.eq(T.result(p["trial"])["mine"]["gains"], [3, 6], "a re-pick replays the same events on the new copy")


static func run_a2(t) -> void:
	var rows := [
		[T.SC_SELF, [3, 0], 1, true, "a self loss of 1 after the first hit: no second gain even though Seeing Through holds"],
		[T.SC_PREFIX, [0, 0], 1, true, "a lost point before: neither hit gains"],
		[T.SC_ZERO, [3, 6], 0, false, "a blow fully held by the original defence (0): Seeing Through unused, +6"],
		[T.SC_COUNTER, [3, 6], 0, true, "a counter does not advance the count; the next own hit +6"],
		[T.SC_MISS, [3, 6], 0, true, "an own miss does not advance the count; the next own hit +6"],
		[T.SC_MULTI, [3, 6], 0, true, "a three-segment hit counts once"],
	]
	for row in rows:
		var r := _r([["pick", 2], ["all"]], row[0])
		var m: Dictionary = r["mine"]
		t.eq([m["gains"], m["lost"], m["see_used"], r["state"]], [row[1], row[2], row[3], T.ST_COMPARE], row[4])
	var tail: Dictionary = _r([["pick", 2], ["all"]], T.SC_TAIL)["mine"]
	t.eq([tail["blows"][1]["absorbed"], tail["blows"][1]["loss"], tail["gains"]], [0, 1, [3, 6]], "a trailing blow of 1: Seeing Through is spent, 1 lost")


static func run_resend(t) -> void:
	var r := _r([["pick", 2], ["step"], ["resend"], ["step"], ["step"], ["resend"]])
	var m: Dictionary = r["mine"]
	t.eq([m["gains"], (m["lines"] as Array).map(func(x): return x["replay"]), m["total"]], [[3, 6], [false, true, false, false, true], 9],
		"a resend comes back as the first answer: the gain shows once")
	t.eq(String(_go(T.fresh(), [["resend"]])["why"]), T.W_NONE, "nothing to send again")


static func run_undo(t) -> void:
	var g := _go(T.fresh(), [["pick", 2], ["all"]])
	var u := T.undo(g["trial"])
	t.eq([T.result(u["trial"])["shown"], T.result(u["trial"])["mine"]["see_used"]], [0, false], "undo: from the start again, Seeing Through back")
	var s := T.switch_scene(g["trial"], T.SC_SELF)
	t.eq([s["trial"]["acts"], s["trial"]["pick"], s["trial"]["hint"]], [[], 0, 0], "a scene switch carries nothing over")
	var re := T.retry(T.hint(T.show_goal(g["trial"])["trial"])["trial"])
	t.eq([re["trial"]["acts"], re["trial"]["hint"]], [[], 0], "retry: no old hint")
	t.eq(String(T.undo(T.fresh())["why"]), T.W_NO_ACT, "nothing to undo")


static func run_hints(t) -> void:
	var g := _go(T.fresh(), [["pick", 1], ["all"]])
	var h := T.hint(g["trial"])
	t.eq(h["res"], [["h_break", ["f1", 2]]], "first hint: the blow broke it, 2 lost")
	var h2 := T.hint(h["trial"])
	t.eq(h2["res"], [["h_break", ["f1", 2]], ["h_see", [4, 2, 1, 6, 8, 2]]], "second hint: 4 + 2 per insight = 6 against 8, 2 missing")
	t.eq(String(T.hint(h2["trial"])["why"]), T.W_HINTS, "two hints at most")
	var x := _go(T.fresh(T.SC_SELF), [["pick", 2], ["all"]])
	t.eq(T.hint(x["trial"])["res"], [["h_break", ["x1", 1]]], "a self loss: the first hint names it")


static func run_untouched(t) -> void:
	seed(4242)
	var before := randi()
	seed(4242)
	var uid := ItemInstance._next_uid
	for sc in T.SCENES:
		T.snapshot(_go(T.fresh(sc), [["pick", 2], ["all"], ["resend"]])["trial"])
	t.eq([randi(), ItemInstance._next_uid], [before, uid], "the global stream and the item counter are untouched")
