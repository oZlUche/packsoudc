## P07-T22 trial core ([P07TrialDodge]): the four fixed events on the plain fight and the feint (receipts, sources,
## stamina, stacks, the two sample rolls fixed at 99 and never drawn for sure dodges or skipped events); the judge by
## receipts; A and B swapped, C last; B split in three (the sure dodges run out on B1 and B2, D no longer sure); E
## added after D at sample 4 and 5; starting at 6/10; resend gives nothing twice; one step back replays the prefix with
## the same ids and rolls; switching plan or sample clears the old conclusion; guesses are only compared; isolation.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_dodge.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")


static func _run(which: String, plan: String) -> P07TrialDodge:
	var t := T.open(which)
	t.choose(plan)
	t.run_all()
	return t


static func _src(t: P07TrialDodge) -> Array:
	return t.receipts.map(func(r): return String(r["mine"]["src"]))


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func run_base(t: TestCase) -> void:
	var p := _run("base", T.PLAN_PLAIN)
	t.eq(_src(p), [D.SRC_SKIP, D.SRC_ROLL_MISS, D.SRC_SKIP, D.SRC_ROLL_MISS], "plain fight: A and C not judged, B and D rolled at 5% with 99 and missed")
	t.eq(p.receipts.map(func(r): return int(r["mine"]["loss"])), [2, 9, 4, 6], "plain fight: loses 2, 9, 4, 6")
	t.eq(p.receipts.map(func(r): return int(r["mine"]["roll"])), [-1, 99, -1, 99], "only the two qualifying attacks are rolled, both at the fixed 99")
	t.eq([p.verdict["ok"], p.verdict["gaps"], p.verdict["missed"], p.verdict["short"]], [false, [T.G_NOT_SURE, T.G_REGAIN], ["B", "D"], 6], "plain fight: B and D not dodged, Lean 6 short")
	var f := _run("base", T.PLAN_FEINT)
	t.eq(_src(f), [D.SRC_SKIP, D.SRC_SURE, D.SRC_SKIP, D.SRC_SURE], "feint: B and D sure dodges")
	t.eq(f.receipts.map(func(r): return [int(r["mine"]["loss"]), int(r["mine"]["sure_after"]), int(r["mine"]["stamina"])]), [[2, 2, 0], [0, 1, 3], [4, 1, 0], [0, 0, 3]],
		"feint: A lost 2 (2 sure left), B dodged whole (1 left, +3), C lost 4, D dodged (0 left, +3)")
	t.eq(f.receipts.map(func(r): return int(r["mine"]["roll"])), [-1, -1, -1, -1], "sure dodges and skipped events never roll")
	t.eq([f.verdict["ok"], f.verdict["regain"], f.verdict["layers"], f.mine["stamina"], f.verdict["lost"], f.verdict["lost_plain"]], [true, 6, 1, 10, 6, 21], "feint: done; 4 → 10 stamina, 1 stack, 6 against 21")
	t.eq(f.verdict["diff"].map(func(x): return x["name"]), ["B", "D"], "the difference from the plain fight: only B and D")
	var ids := f.receipts.map(func(r): return String(r["id"]))
	t.eq(ids, ["T22-A", "T22-B", "T22-C", "T22-D"], "one receipt per unique event id")


static func run_orders(t: TestCase) -> void:
	for which in ["swap_ab", "c_last"]:
		var f := _run(which, T.PLAN_FEINT)
		t.eq([f.verdict["ok"], f.verdict["dodged"]], [true, ["B", "D"]], "%s: the two sure dodges still go to the qualifying attacks" % which)
	var s := _run("split_b", T.PLAN_FEINT)
	t.eq(s.receipts.map(func(r): return [String(r["name"]), String(r["mine"]["src"])]), [["A", D.SRC_SKIP], ["B1", D.SRC_SURE], ["B2", D.SRC_SURE], ["B3", D.SRC_ROLL_MISS], ["C", D.SRC_SKIP], ["D", D.SRC_ROLL_MISS]],
		"B split in three: B1 and B2 use the sure dodges, B3 and D are rolled and missed")
	t.eq([s.compare_only(), s.verdict["ok"], s.verdict["lost"]], [true, false, 15], "split: comparison only, no pass prompt; loses 15")
	t.eq(T.hint_lines(s.verdict).size() > 0 and s.next_hint() == 0, true, "split: no hint levels for a comparison sample")


static func run_third(t: TestCase) -> void:
	var e4 := _run("third_4", T.PLAN_FEINT)
	var r4: Dictionary = e4.receipts[4]["mine"]
	t.eq([r4["src"], r4["pct"], r4["roll"], r4["layers_before"], r4["layers_after"], r4["stamina"]], [D.SRC_CHANCE, 5, 4, 1, 0, 0], "E at 4: dodged at 5%, 1 → 0 stacks, full stamina gives 0")
	var e5 := _run("third_5", T.PLAN_FEINT)
	var r5: Dictionary = e5.receipts[4]["mine"]
	t.eq([r5["src"], r5["layers_after"], r5["loss"]], [D.SRC_ROLL_MISS, 1, T.E_LOSS], "E at 5: not dodged, still 1 stack")
	t.eq([e4.receipts.slice(0, 4).map(func(r): return r["mine"]), e4.compare_only()], [e5.receipts.slice(0, 4).map(func(r): return r["mine"]), true], "the same state up to D on both")
	var low := _run("low_stamina", T.PLAN_FEINT)
	t.eq([low.receipts[1]["mine"]["stamina"], low.receipts[3]["mine"]["stamina"], low.verdict["gaps"], low.verdict["short"]], [3, 1, [T.G_REGAIN], 2], "starting at 6/10: the sure dodges give 3 and 1, 2 short")
	t.eq(T.hint_lines(low.verdict), [T.text("h_regain") % [4, 2]] as Array[String], "the hint names the real gap")


static func run_replays(t: TestCase) -> void:
	var f := T.open("base")
	t.eq(f.step()["why"], T.X_PLAN, "no reveal before a plan")
	t.check(f.toggle_guess("B")["ok"] and f.toggle_guess("C")["ok"] and not f.toggle_guess("D")["ok"], "guess at most two")
	f.choose(T.PLAN_FEINT)
	f.step()
	f.step()
	var keep: Dictionary = f.mine.duplicate(true)
	var r := f.resend()
	t.eq([r["res"]["replay"], f.mine["sure"], f.mine["stamina"], f.mine["log"].size()], [true, keep["sure"], keep["stamina"], 2], "resending B: the first receipt, no second sure dodge or stamina")
	t.eq(f.toggle_guess("A")["why"], T.X_GUESS, "no new guess after the reveal started")
	f.back()
	t.eq([f.cursor, f.mine["sure"], f.mine["stamina"], f.receipts.size()], [1, 2, 4, 1], "one step back: the prefix replayed from the same start")
	f.run_all()
	t.eq([f.verdict["ok"], f.verdict["guess"], f.verdict["guess_hit"]], [true, ["B", "C"], 1], "guesses are only compared: 1 of 2 right, still done")
	t.eq([f.run_all()["why"], f.step()["why"]], [T.X_DONE, T.X_DONE], "nothing after all is revealed")
	f.next_hint()
	t.eq(f.hint_level, 0, "no hints when done")
	f.choose(T.PLAN_PLAIN)
	t.eq([f.cursor, f.verdict, f.mine["sure"]], [0, {}, 0], "changing the plan: the reveal starts over, the old verdict is gone")
	f.run_all()
	f.next_hint()
	f.next_hint()
	t.eq(f.hint_level, 2, "two hint levels on a miss")
	f.switch_to("c_last")
	t.eq([f.plan, f.cursor, f.hint_level, f.guess, f.events.map(func(e): return e["name"])], ["", 0, 0, [], ["A", "B", "D", "C"]], "switching samples clears everything")
	t.eq(f.switch_to("x")["why"], T.X_SAMPLE, "unknown sample refused")
	var a := T.open("base")
	a.choose(T.PLAN_FEINT)
	a.step()
	var b := T.open("base")
	t.eq([b.cursor, b.plan, a.cursor], [0, "", 1], "opening twice: two separate trials")


static func run_records(t: TestCase) -> void:
	var f := _run("base", T.PLAN_FEINT)
	(f.mine["log"] as Array).remove_at(2)
	t.check(f.judge()["gaps"].has(T.G_RECORD), "a receipt missing: no pass")
	f = _run("base", T.PLAN_FEINT)
	f.mine["stamina"] = 9
	t.check(f.judge()["gaps"].has(T.G_RECORD), "stamina not matching the receipts: no pass")
	f = _run("base", T.PLAN_FEINT)
	(f.mine["log"] as Array)[1]["id"] = "T22-A"
	t.check(f.judge()["gaps"].has(T.G_RECORD), "a duplicated event id: no pass")


static func run_clean(t: TestCase) -> void:
	var files := _user_files()
	var uid0 := ItemInstance._next_uid
	seed(20261222)
	var r0 := randi()
	seed(20261222)
	for which in T.SAMPLES:
		_run(which, T.PLAN_FEINT)
		_run(which, T.PLAN_PLAIN)
	t.eq(randi(), r0, "the global random stream is not drawn")
	t.eq(ItemInstance._next_uid, uid0, "no item uid is taken")
	t.eq(_user_files(), files, "nothing under user:// changes")
