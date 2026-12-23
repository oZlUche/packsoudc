## P07-T31 give up the first results and appraise another piece (core): 08S3, three bone broadswords of one name (A, B,
## C with their own ids) and a chain mail that does not fit in the trunk; the original takes A 0 at once; the ways
## (take the first, keep and end, give up and take on C, refuse twice) and the verdict from the module's record and the
## final pieces; the two items of what is left; A2: 08S1 + 08S2 first look, then C 0 on the original weights and the
## second round's own seed; switching before a refusal, the same piece, the mail, no 08S3, no other qualified piece, a
## resend after the switch, ending a refusal; read back and chapter change give nothing back; older callbacks; undo,
## retry, samples, hints; the global stream and the item counter untouched.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_redraw.gd")
const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")
const R := preload("res://core/run/faith/p07_appraiser_check.gd")


static func _pick(t: Dictionary, key: String, slot: int) -> Dictionary:
	return T.pick_slot(T.choose(t, key)["trial"], slot)["trial"]


static func _first(sample := T.SM_MAIN) -> Dictionary:
	return T.appraise(_pick(T.fresh(sample), T.FIRST, 0))["trial"]


static func _refused(sample := T.SM_MAIN) -> Dictionary:
	return T.take(_first(sample), -1)["trial"]


static func run_start(t) -> void:
	var r := T.result(T.fresh())
	t.eq([r["state"], r["left"], r["held"], r["state_a"]], [T.ST_NONE, {"used": false, "other": false}, ["08S3"], A.ST_IDLE],
		"start: no verdict, appraisal unused, 08S3 held")
	var by := {}
	for p in r["pieces"]:
		by[String(p["key"])] = p
	t.eq([by["sw_a"]["id"], by["sw_b"]["id"], by["sw_c"]["id"]], ["bone_broadsword", "bone_broadsword", "bone_broadsword"], "three swords of one name")
	t.check(int(by["sw_a"]["uid"]) != int(by["sw_b"]["uid"]) and int(by["sw_b"]["uid"]) != int(by["sw_c"]["uid"]), "told apart by ids")
	t.eq(by["mail"]["why"], A.X_TRUNK, "the chain mail does not fit in the trunk")
	var o: Dictionary = r["original"]
	t.eq([(o["changed"] as Array).size(), o["changed"][0]["key"], o["left"]["used"], o["a"]["state"]], [1, "sw_a", true, A.ST_DONE],
		"original: A 0 taken at once, only A changed, appraisal used")


static func run_flow(t) -> void:
	var f := _first()
	var r := T.result(f)
	t.eq([r["state_a"], (r["record"]["first"]["drawn"] as Array).size(), r["left"]["used"], r["left"]["other"]], [A.ST_SHOWN, 1, true, false],
		"A 0 shown: one result, appraisal used, no switch yet")
	t.eq(T.other(_pick(f, "sw_c", 0))["why"], A.X_NOT_REFUSED, "switching before a refusal is refused")
	var x := _refused()
	r = T.result(x)
	t.eq([r["state_a"], r["left"]["other"], (r["others"] as Array).size()], [A.ST_REFUSED, true, 2], "refused with 08S3: B and C may be looked at")
	t.eq(T.other(_pick(x, "sw_a", 0))["why"], A.X_SAME, "the same piece is refused")
	t.eq(T.other(_pick(x, "mail", 0))["why"], A.X_TRUNK, "the mail is refused")
	var pv := T.preview(_pick(x, "sw_c", 0))
	t.eq([pv["why"], pv["kind"], pv["n"]], ["", "other", 1], "preview of C 0: one result by the original weights, nothing drawn")
	t.eq(T.result(_pick(x, "sw_c", 0))["state_a"], A.ST_REFUSED, "a preview commits nothing")
	var o := T.other(_pick(x, "sw_c", 0))
	var row: Dictionary = o["res"]
	var rec: Dictionary = T.result(o["trial"])["record"]
	t.eq([o["ok"], rec["round"], rec["gave_up"], (A.shown({"appraise": rec}) as Array).size(), row["agree"]],
		[true, 2, rec["first"]["drawn"], 1, true], "C 0: every first result given up, exactly one new result, the draw agrees")
	t.eq(T.result(o["trial"])["changed"], [], "A unchanged while C is shown")


static func run_routes(t) -> void:
	var a := T.route("take_first")
	t.eq([a["state"], a["gaps"]], [T.ST_NOT_YET, [T.G_KEEP, T.G_GIVE, T.G_TAKE]], "take the first: A changed")
	var k := T.route("keep")
	t.eq([k["state"], k["gaps"], k["state_a"], k["left"]], [T.ST_NOT_YET, [T.G_GIVE, T.G_TAKE], A.ST_DONE, {"used": true, "other": false}],
		"keep and end: nothing changed, no switch left")
	var m := T.route("redraw")
	t.eq([m["state"], m["gaps"], m["state_a"]], [T.ST_MET, [], A.ST_DONE], "give up, take on C: met")
	t.eq([(m["changed"] as Array).size(), m["changed"][0]["key"]], [1, "sw_c"], "only C changed, A and B kept")
	var c := T.result(T.route_trial("redraw"))
	var hist: Array = []
	for p in c["pieces"]:
		if String(p["key"]) == "sw_c":
			hist = p["hist"]
	t.eq([hist.size(), hist[0]["by"], hist[0]["slot"]], [1, "appraise", 0], "C's history: one appraisal on slot 0")
	var z := T.route("refuse_twice")
	t.eq([z["state"], z["gaps"], z["state_a"], z["changed"]], [T.ST_NOT_YET, [T.G_TAKE], A.ST_DONE, []], "refused twice: the end, nothing back")
	var back := T.take(T.route_trial("refuse_twice"), 0)
	t.eq(back["why"], A.X_NOT_SHOWN, "the first results cannot be taken back")


static func run_samples(t) -> void:
	var f := _first(T.SM_FULL)
	var rec: Dictionary = T.result(f)["record"]
	t.eq([(rec["first"]["drawn"] as Array).size(), rec["first"]["s1"], rec["first"]["s2"]], [2, "space", true], "full: 08S1 on space and two results")
	var x: Dictionary = T.take(f, -1)["trial"]
	var o := T.other(_pick(x, "sw_c", 0))
	var row: Dictionary = o["res"]
	var r2: Dictionary = T.result(o["trial"])["record"]
	t.eq([(r2["second"]["drawn"] as Array).size(), r2["second"]["s1"], r2["second"]["s2"], row["agree"], (r2["gave_up"] as Array).size()],
		[1, "", false, true, 2], "after both first results are given up: one result, no boost, no second draw")
	var plain: Array = row["plain"]
	t.check(is_equal_approx(float(plain[0]["p"]), 40.0 / 65.0), "C 0 reads the original weights (numeric 40 of 65)")
	var n: Dictionary = T.take(_first(T.SM_NO_S3), -1)["trial"]
	var rn := T.result(n)
	t.eq([rn["state_a"], rn["left"]], [A.ST_DONE, {"used": true, "other": false}], "no 08S3: a refusal ends it")
	t.eq(T.other(_pick(n, "sw_c", 0))["why"], A.X_NOT_REFUSED, "no 08S3: no switch")
	var al := T.result(_refused(T.SM_ALONE))
	t.eq([al["state_a"], al["others"], al["left"]["other"]], [A.ST_REFUSED, [], false], "no other qualified piece: nothing to switch to")
	t.eq(T.result(_refused(T.SM_ALONE))["state"], T.ST_COMPARE, "A2 samples compare only")


static func run_end_and_back(t) -> void:
	var x := _refused()
	var e := T.end(x)
	t.eq([e["ok"], T.result(e["trial"])["state_a"], T.other(_pick(e["trial"], "sw_c", 0))["why"]], [true, A.ST_DONE, A.X_NOT_REFUSED],
		"ending a refusal: no switch after")
	var s: Dictionary = T.save(x)["trial"]
	var rs := T.result(s)
	t.eq([rs["state_a"], rs["left"]], [A.ST_REFUSED, {"used": true, "other": true}], "read back while refused: the same choice, nothing new")
	var c: Dictionary = T.next_chapter(x)["trial"]
	var rc := T.result(c)
	t.eq([rc["ch"], rc["state_a"], rc["left"]], [2, A.ST_DONE, {"used": true, "other": false}], "chapter change closes the refusal, no new appraisal")
	t.eq(T.appraise(_pick(c, "sw_b", 0))["why"], A.X_USED, "the trip's appraisal stays used")
	var sm: Dictionary = T.save(T.take(_first(), -1)["trial"])["trial"]
	t.eq(T.result(T.other(_pick(sm, "sw_c", 0))["trial"])["record"]["round"], 2, "the switch still works after a read back")


static func run_replay(t) -> void:
	var x: Dictionary = T.other(_pick(_refused(), "sw_c", 0))["trial"]
	var r := T.resend(x)
	t.eq([r["ok"], r["why"], (r["trial"]["acts"] as Array).size()], [false, T.W_REPLAY, 3], "a resend after the switch: nothing recorded")
	t.eq(T.resend(T.fresh())["why"], T.W_NONE, "nothing to resend")
	var y: Dictionary = T.retry(x)["trial"]
	var cb := T.callback(y, int(x["gen"]), func(tt): return T.take(tt, 0))
	t.eq([cb["why"], (cb["trial"]["acts"] as Array).size()], [T.W_STALE, 0], "an older copy's callback cannot touch the new copy")
	var ok := T.callback(x, int(x["gen"]), func(tt): return T.take(tt, 0))
	t.check(bool(ok["ok"]), "the copy's own callback works")
	var run := T.run(T.SM_MAIN, [["appraise", "sw_a", 0, "c1"], ["appraise", "sw_a", 0, "c1"]])
	t.eq((run["rows"] as Array).size(), 1, "the same id twice: one row")


static func run_undo(t) -> void:
	var m := T.route_trial("redraw")
	var u: Dictionary = T.undo(m)["trial"]
	t.eq(T.result(u)["state_a"], A.ST_SHOWN, "undo: C's result shown again")
	t.eq(T.result(u)["record"]["second"]["drawn"], T.result(m)["record"]["second"]["drawn"], "the same draw again")
	var rt: Dictionary = T.retry(T.show_goal(m)["trial"])["trial"]
	t.eq([(rt["acts"] as Array).size(), rt["goal"], int(rt["gen"]) > int(m["gen"])], [0, true, true], "retry: fresh copy, goal kept")
	t.eq(T.undo(T.fresh())["why"], T.W_NO_ACT, "nothing to undo")
	t.eq([T.choose(m, "x")["why"], T.switch_sample(m, "x")["why"], T.appraise(T.fresh())["why"]], [T.W_BAD, T.W_BAD, T.W_NO_PICK], "bad keys")


static func run_hints(t) -> void:
	var k := T.hint(T.route_trial("keep"))
	t.eq(k["res"], [["h_give", []]], "level 1: it stopped before giving up for another piece")
	t.eq(T.hint(k["trial"])["res"], [["h_give", []], ["h_id", []]], "level 2: another piece by its id")
	t.eq(T.hint(T.route_trial("take_first"))["res"], [["h_keep", []]], "took the first: A did not stay")
	t.eq(T.hint(T.route_trial("refuse_twice"))["res"], [["h_take", []]], "refused twice: nothing new taken")
	t.eq(T.hint(T.route_trial("redraw"))["res"], [["h_met", []]], "met")
	t.eq(T.hint(T.fresh(T.SM_FULL))["res"], [["h_compare", []]], "A2 samples")
	t.eq(T.hint(T.hint(T.hint(T.fresh())["trial"])["trial"])["why"], T.W_HINTS, "two levels only")


static func run_untouched(t) -> void:
	seed(4242)
	var before := randi()
	seed(4242)
	var uid := ItemInstance._next_uid
	for sm in T.SAMPLES:
		for id in T.ROUTE_ORDER:
			T.snapshot(T.route_trial(id, sm))
	t.eq([randi(), ItemInstance._next_uid], [before, uid], "the global stream and the item counter are untouched")
