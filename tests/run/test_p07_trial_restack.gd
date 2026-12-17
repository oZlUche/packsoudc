## P07-T25 trial core ([P07TrialRestack]): the first wave (three paid own attacks, the second a miss, the third three
## segments: 1 → 4 stacks, cooldown to 40), the attack at 15 (20%, sample 0: dodged, 2 left); "attack now" (39 in the
## cooldown, 2 counted, still 2) against "wait 0.1 s" (three counted, 5 stacks); the attack at 51 (sample 20: 10%
## missed, lost 6 / 25% dodged), both end at 2; the judge by the second refill and the last receipt; the 40 replaced by
## unpaid / call / extra / counter (no count) or a paid miss (counts); resend changes nothing; one copy, near 8, four
## refills in a row; last sample 9; undo, retry and restart rebuild from their start; hidden goal; isolation.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_restack.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")


static func _run(which: String, route: String, v: String = "paid") -> P07TrialRestack:
	var t := T.open(which)
	t.choose(route)
	if v != "paid":
		t.set_variant(v)
	t.run_all()
	return t


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func run_first_wave(t: TestCase) -> void:
	var tr0 := T.open("base")
	var r: Array = tr0.receipts
	t.eq(r.slice(0, 3).map(func(x): return [bool(x["res"]["counted"]), int(x["res"]["layers_after"])]), [[true, 1], [true, 1], [true, 4]], "first wave: three counted (the miss too), 1 → 4 stacks")
	t.eq([int(tr0.state["rat_cool"]), int(r[2]["res"]["segments"]), int(r[1]["ev"]["weapon"]), int(r[2]["ev"]["weapon"])], [40, 3, 2, 1], "cooldown to 40; the third is one event with three segments; weapons alternate")
	t.eq([r[3]["res"]["pct"], r[3]["res"]["roll"], r[3]["res"]["src"], r[3]["res"]["layers_after"]], [20, 0, D.SRC_CHANCE, 2], "15: 20%, sample 0, dodged, 2 stacks left")
	t.eq([tr0.route, tr0.cursor, tr0.done()], ["", 4, false], "the next wave waits for the player's choice")
	t.eq(tr0.step()["why"], T.X_ROUTE, "no step before a choice")


static func run_routes(t: TestCase) -> void:
	var now := _run("base", T.ROUTE_NOW)
	var wait := _run("base", T.ROUTE_WAIT)
	t.eq(now.receipts.slice(4, 7).map(func(x): return bool(x["res"]["counted"])), [false, true, true], "attack now: 39 in the cooldown, 45 and 50 counted")
	t.eq([now.receipts[6]["res"]["layers_after"], now.verdict["fired"], now.verdict["missed"]], [2, ["w10"], ["w39"]], "attack now: still 2 stacks, no second refill")
	t.eq(wait.receipts.slice(4, 7).map(func(x): return bool(x["res"]["counted"])), [true, true, true], "wait: three counted")
	t.eq([wait.receipts[6]["res"]["rat_fired"], wait.receipts[6]["res"]["layers_after"], wait.verdict["fired"]], [true, 5, ["w10", "w50"]], "wait: refilled to 5 at 50")
	var a: Dictionary = now.receipts[7]["res"]
	var b: Dictionary = wait.receipts[7]["res"]
	t.eq([a["pct"], a["roll"], a["src"], a["loss"], a["layers_after"]], [10, 20, D.SRC_ROLL_MISS, T.LOSS, 2], "51 after attack now: 10%, 20 missed, lost 6, 2 stacks")
	t.eq([b["pct"], b["roll"], b["src"], b["loss"], b["layers_after"]], [25, 20, D.SRC_CHANCE, 0, 2], "51 after waiting: 25%, 20 dodged, 5 → 2 stacks")
	t.eq([now.verdict["ok"], now.verdict["gaps"], wait.verdict["ok"], wait.verdict["gaps"]], [false, [T.G_SECOND, T.G_LAST], true, []], "both end at 2 stacks: judged by the second refill and the last receipt, not the stacks")
	t.eq(T.hint_lines(now.verdict), [T.text("h_missed") % "3.9", T.text("h_last")] as Array[String], "first hint: which attack was not counted")
	t.check(T.deep_lines(now.verdict)[0] == T.text("h2_cool") % "4.0", "second hint: compare the cooldown's end at 4.0 s")
	t.eq(now.receipts.map(func(x): return String(x["res"]["id"])), now.events.map(func(e): return String(e["id"])), "one receipt per event id, in order")


static func run_variants(t: TestCase) -> void:
	for v in ["unpaid", D.M_CALL, D.M_EXTRA, D.M_COUNTER]:
		var x := _run("base", T.ROUTE_WAIT, v)
		t.eq([x.receipts[4]["res"]["counted"], x.verdict["fired"], x.verdict["ok"]], [false, ["w10"], false], "40 as %s: no count, no second refill" % v)
	var miss := _run("base", T.ROUTE_WAIT, "miss")
	t.eq([miss.receipts[4]["res"]["counted"], miss.verdict["fired"]], [true, ["w10", "w50"]], "40 as a paid miss: still counts")
	t.eq(T.receipt_line(_run("base", T.ROUTE_WAIT, D.M_CALL).receipts[4], true).contains(T.text("why_kind")), true, "the reason for a call shows after the end")
	var r := T.open("base")
	r.choose(T.ROUTE_WAIT)
	r.step()
	var keep := [r.state["rat_count"], r.state["rat_cool"], r.state["layers"], r.receipts.size()]
	t.check(bool(r.resend()["res"]["replay"]), "resend: the first receipt back")
	t.eq([r.state["rat_count"], r.state["rat_cool"], r.state["layers"], r.receipts.size()], keep, "resend: count, cooldown, stacks unchanged")
	r.run_all()
	var hurt := int(r.state["lost"])
	r.resend()
	t.eq([int(r.state["lost"]), r.state["layers"]], [hurt, 2], "resending the last attack: no second hurt or dodge")


static func run_samples(t: TestCase) -> void:
	var one := _run("rat1", T.ROUTE_WAIT)
	t.eq([one.receipts[2]["res"]["layers_after"], one.verdict["layers"], one.verdict["compare"], one.verdict["ok"]], [2, 2, true, false], "one copy: +1 per refill; comparison only")
	var near := _run("near8", T.ROUTE_WAIT)
	t.eq([near.receipts[2]["res"]["layers_before"], near.receipts[2]["res"]["layers_after"]], [7, 8], "near 8: 7 + 3 capped at 8, the rest dropped")
	var four := T.open("four")
	four.run_all()
	t.eq([four.verdict["fired"], four.state["layers"], four.choose(T.ROUTE_NOW)["why"]], [["w10", "w50", "w90", "w130"], 8, T.X_ROUTE], "four refills in a row, the fourth allowed; fixed route")
	var n9 := _run("roll9", T.ROUTE_NOW)
	var w9 := _run("roll9", T.ROUTE_WAIT)
	t.eq([n9.receipts[7]["res"]["src"], w9.receipts[7]["res"]["src"], n9.verdict["gaps"], w9.verdict["ok"]], [D.SRC_CHANCE, D.SRC_CHANCE, [T.G_SECOND], true], "last sample 9: both dodge, attack now still misses the second refill")


static func run_rebuild(t: TestCase) -> void:
	var x := _run("base", T.ROUTE_NOW)
	x.next_hint()
	t.eq(x.undo()["ok"], true, "undo the choice")
	t.eq([x.route, x.cursor, x.state["layers"], x.state["rat_cool"], x.receipts.size(), x.hint_level, x.verdict], ["", 4, 2, 40, 4, 0, {}], "undo: back to the snapshot after 15")
	x.choose(T.ROUTE_WAIT)
	x.run_all()
	t.eq(x.verdict["fired"], ["w10", "w50"], "the other choice from the same snapshot: three counted, not six")
	x.retry()
	t.eq([x.route, x.cursor, x.state["rat_count"], x.tries], [T.ROUTE_WAIT, 4, 0, 1], "retry: same choice, the last try's attacks not carried over")
	x.run_all()
	t.eq(x.verdict["ok"], true, "retry plays the same")
	x.restart()
	t.eq([x.route, x.cursor, x.tries], ["", 4, 0], "restart: from zero, the first wave replayed")
	x.toggle_goal()
	x.choose(T.ROUTE_NOW)
	x.run_all()
	t.eq([x.goal_shown, x.next_hint()], [false, 0], "goal hidden: free practice, no hints")
	t.eq(x.switch_to("x")["why"], T.X_SAMPLE, "unknown sample refused")
	var a := T.open("base")
	a.choose(T.ROUTE_WAIT)
	a.step()
	var b := T.open("base")
	t.eq([a.cursor, b.cursor, b.route], [5, 4, ""], "opening twice: two separate trials")


static func run_records(t: TestCase) -> void:
	var x := _run("base", T.ROUTE_WAIT)
	(x.state["log"] as Array).remove_at(5)
	t.check(x.judge()["gaps"].has(T.G_RECORD), "a receipt missing: no pass")
	x = _run("base", T.ROUTE_WAIT)
	x.state["rat_fired"] = 3
	t.check(x.judge()["gaps"].has(T.G_RECORD), "the refill count not matching: no pass")


static func run_clean(t: TestCase) -> void:
	var files := _user_files()
	var uid0 := ItemInstance._next_uid
	seed(20261225)
	var r0 := randi()
	seed(20261225)
	for which in T.SAMPLES:
		_run(which, T.ROUTE_NOW)
		_run(which, T.ROUTE_WAIT)
	t.eq(randi(), r0, "the global random stream is not drawn")
	t.eq(ItemInstance._next_uid, uid0, "no item uid is taken")
	t.eq(_user_files(), files, "nothing under user:// changes")
