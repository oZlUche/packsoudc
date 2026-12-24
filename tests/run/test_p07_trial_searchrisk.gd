## P07-T29 three prechecks lower the search's encounter chance (core): chapter 1, 08P4, three prechecks left; the card's
## rows (nothing 10 %; A 0, B 0, B 1 → 8 %; A 0, A 0 again, B 1 → 8 % with one left; A 0, B 1, kite 1 → 7 %, met); the
## kite's slot 0 is refused with nothing spent; the verdict crosses p4_cut, the counted pieces and the real fall; A2: the
## order and k change nothing of the count; 08P2 with 08P4 counts one piece for two slots; no 08P4 never lowers; a look
## again with no checks left; the next chapter restores the checks and the cut, old slots are a look again; a copy with
## only B 0 in chapter 1 then counts B 1 in chapter 2; cancel spends nothing; a resend and an old confirm count nothing;
## undo, retry, samples, hints; the global stream and the item counter untouched.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_searchrisk.gd")


static func _pick(t: Dictionary, key: String, slots: Array) -> Dictionary:
	t = T.choose(t, key)["trial"]
	for s in slots:
		t = T.toggle_slot(t, int(s))["trial"]
	return t


static func _do(t: Dictionary, steps: Array) -> Dictionary:
	for st in steps:
		var r := T.confirm(_pick(t, String(st[0]), st[1]))
		if not bool(r["ok"]):
			return {"ok": false, "why": String(r["why"]), "trial": t}
		t = r["trial"]
	return {"ok": true, "why": "", "trial": t}


static func run_start(t) -> void:
	var r := T.result(T.fresh())
	t.eq([r["state"], r["left"], r["ch"], r["held"], r["risk"]["was"], r["risk"]["now"]], [T.ST_NONE, 3, 1, ["08P4"], 10.0, 10.0],
		"start: no verdict, 3 left, chapter 1, 08P4, 10 % both sides")
	var ps: Array = r["pieces"]
	var keys: Array = []
	var uids: Array = []
	for p in ps:
		keys.append(String(p["key"]))
		uids.append(int(p["uid"]))
	t.eq(keys, ["sw_a", "sw_b", "kite"], "three pieces: two bone broadswords and the kite")
	t.check(uids[0] != uids[1], "the two swords of one name have different ids")
	t.eq(T.risk(T.SM_MAIN, [], 1)["was"], float(T.R.curve()[1]), "k reads the real curve")


static func run_routes(t) -> void:
	var a := T.route("none")
	t.eq([a["risk"]["now"], a["risk"]["cut"], a["left"], a["state"]], [10.0, 0, 3, T.ST_NOT_YET], "nothing: 10 %, not met")
	var b := T.route("a0_b0_b1")
	t.eq([b["risk"]["now"], b["risk"]["cut"], (b["risk"]["counted"] as Array).size(), b["left"], b["state"], b["agree"]],
		[8.0, 2, 2, 0, T.ST_NOT_YET, true], "A 0, B 0, B 1: B counts once, 8 %, no checks left")
	var c := T.route("a0_a0_b1")
	t.eq([c["risk"]["now"], c["risk"]["cut"], c["left"], c["state"]], [8.0, 2, 1, T.ST_NOT_YET], "A 0, A 0 again, B 1: the look again is free, 8 %, one left")
	var d := T.route("a0_b1_k1")
	t.eq([d["risk"]["now"], d["risk"]["fall"], d["risk"]["cut"], d["left"], d["state"], d["gaps"], d["agree"]],
		[7.0, 3.0, 3, 0, T.ST_MET, [], true], "A 0, B 1, kite 1: three pieces, 7 %, met")
	t.eq(d["short"], 0.0, "nothing short")
	t.eq(snappedf(float(d["risk"]["rel"]), 0.1), 30.0, "points and percent differ: 3 points = 30 % of 10")


static func run_refusals(t) -> void:
	var t0 := T.fresh()
	var k := T.confirm(_pick(t0, "kite", [0]))
	t.eq([k["ok"], k["why"], (k["trial"]["acts"] as Array).size()], [false, "slot_empty", 0], "kite slot 0: refused, nothing recorded")
	t.eq(T.result(k["trial"])["left"], 3, "kite slot 0: nothing spent")
	t.eq(T.confirm(t0)["why"], T.W_NO_PICK, "confirm with nothing chosen")
	t.eq(T.toggle_slot(t0, 0)["why"], T.W_NO_PICK, "a slot with no piece")
	t.eq([T.choose(t0, "x")["why"], T.look(t0, 9)["why"], T.switch_sample(t0, "x")["why"]], [T.W_BAD, T.W_BAD, T.W_BAD], "bad keys")
	var c: Dictionary = T.cancel(_pick(t0, "sw_a", [0]))["trial"]
	t.eq([c["key"], c["slots"], T.result(c)["left"], (c["acts"] as Array).size()], ["", [], 3, 0], "cancel: nothing spent")
	var pv := T.preview(_pick(t0, "sw_a", [0]))
	t.eq([pv["why"], pv["cost"], pv["again"]], ["", 1, false], "preview shows the cost only")
	t.check(not (pv as Dictionary).has("cut"), "the preview tells no result")


static func run_order_and_k(t) -> void:
	var x: Dictionary = _do(T.fresh(), [["kite", [1]], ["sw_b", [1]], ["sw_a", [0]]])["trial"]
	t.eq(T.result(T.look(x, 0)["trial"])["state"], T.ST_MET, "order swapped: still met")
	for k in T.KS:
		var r := T.result(T.look(x, k)["trial"])
		t.eq([r["risk"]["fall"], r["state"]], [3.0, T.ST_MET], "k %d: the fall stays 3 points" % k)
	t.eq(T.result(x)["gaps"], [T.G_LOOK], "not looked yet: the verdict waits for the look")


static func run_samples(t) -> void:
	var b: Dictionary = _do(T.fresh(T.SM_BOTH), [["sw_b", [0, 1]]])["trial"]
	var rb := T.result(T.look(b, 0)["trial"])
	t.eq([rb["risk"]["cut"], (rb["risk"]["counted"] as Array).size(), rb["state"]], [1, 1, T.ST_COMPARE], "08P2 + 08P4: B with both slots counts one piece")
	var n: Dictionary = _do(T.fresh(T.SM_NONE), [["sw_a", [0]], ["sw_b", [1]], ["kite", [1]]])["trial"]
	var rn := T.result(T.look(n, 0)["trial"])
	t.eq([rn["risk"]["cut"], rn["risk"]["now"], rn["state"]], [0, 10.0, T.ST_COMPARE], "no 08P4: three pieces lower nothing")
	var cy := T.result(T.fresh(T.SM_CARRY))
	t.eq([cy["ch"], cy["left"], cy["risk"]["cut"]], [2, 3, 0], "carry: chapter 2, three left, no cut carried")
	var c2: Dictionary = _do(T.fresh(T.SM_CARRY), [["sw_b", [1]]])["trial"]
	var rc := T.result(c2)
	t.eq([rc["risk"]["cut"], rc["left"]], [1, 2], "carry: B 1 in chapter 2 counts and costs one")


static func run_chapter(t) -> void:
	var x: Dictionary = _do(T.fresh(), [["sw_a", [0]], ["sw_b", [1]], ["kite", [1]]])["trial"]
	var y: Dictionary = T.next_chapter(x)["trial"]
	var r := T.result(T.look(y, 0)["trial"])
	t.eq([r["ch"], r["left"], r["risk"]["cut"], r["risk"]["now"]], [2, 3, 0, 10.0], "next chapter: three left, cut back to 0")
	var pv := T.preview(_pick(y, "sw_a", [0]))
	t.eq([pv["cost"], pv["again"]], [0, true], "old slots are a look again in the new chapter")
	var z: Dictionary = _do(y, [["sw_a", [0]]])["trial"]
	t.eq([T.result(z)["risk"]["cut"], T.result(z)["left"]], [0, 3], "a look again counts nothing and costs nothing")


static func run_no_left(t) -> void:
	var x: Dictionary = _do(T.fresh(), [["sw_a", [0]], ["sw_b", [0]], ["sw_b", [1]]])["trial"]
	t.eq(T.result(x)["left"], 0, "no checks left")
	var a := T.confirm(_pick(x, "sw_a", [0]))
	t.eq([a["ok"], T.result(a["trial"])["left"]], [true, 0], "a look again still works with none left")
	var k := T.confirm(_pick(x, "kite", [1]))
	t.check(not bool(k["ok"]), "a new slot with none left is refused")
	t.eq((k["trial"]["acts"] as Array).size(), 3, "the refusal records nothing")


static func run_replay(t) -> void:
	var x: Dictionary = _do(T.fresh(), [["sw_a", [0]]])["trial"]
	var r := T.resend(x)
	t.eq([r["ok"], r["why"], (r["trial"]["acts"] as Array).size(), T.result(r["trial"])["left"]], [false, T.W_REPLAY, 1, 2],
		"a resend: the first answer, nothing counted twice")
	t.eq(T.resend(T.fresh())["why"], T.W_NONE, "nothing to resend")
	var y: Dictionary = T.next_chapter(x)["trial"]
	t.eq(T.resend(y)["why"], T.W_OLD, "a confirm from chapter 1 is refused in chapter 2")
	var run := T.run(T.SM_MAIN, [["check", "sw_a", [0], "c1"], ["check", "sw_b", [1], "c1"]])
	t.eq((run["rows"] as Array).size(), 1, "the same id twice: one row")


static func run_undo(t) -> void:
	var x: Dictionary = _do(T.fresh(), [["sw_a", [0]], ["sw_b", [1]], ["kite", [1]]])["trial"]
	var u: Dictionary = T.undo(x)["trial"]
	t.eq([T.result(u)["risk"]["cut"], T.result(u)["left"]], [2, 1], "undo: one act back")
	var rt: Dictionary = T.retry(T.show_goal(x)["trial"])["trial"]
	t.eq([(rt["acts"] as Array).size(), rt["goal"], T.result(rt)["left"]], [0, true, 3], "retry: from the start, goal kept")
	t.eq(T.undo(T.fresh())["why"], T.W_NO_ACT, "nothing to undo")
	var sw: Dictionary = T.switch_sample(x, T.SM_CARRY)["trial"]
	t.eq([sw["sample"], (sw["acts"] as Array).size()], [T.SM_CARRY, 0], "switch sample: fresh")


static func run_hints(t) -> void:
	var x: Dictionary = _do(T.fresh(), [["sw_a", [0]], ["sw_b", [0]]])["trial"]
	var h1 := T.hint(x)
	t.eq(h1["res"], [["h_short", [1.0, 1]]], "level 1: one point short, one check left")
	var h2 := T.hint(h1["trial"])
	t.eq(h2["res"], [["h_short", [1.0, 1]], ["h_piece", [3]]], "level 2: counted by piece in one chapter")
	t.eq(T.hint(h2["trial"])["why"], T.W_HINTS, "no third hint")
	var m: Dictionary = T.look(_do(T.fresh(), [["sw_a", [0]], ["sw_b", [1]], ["kite", [1]]])["trial"], 0)["trial"]
	t.eq(T.hint(m)["res"], [["h_met", []]], "met: the hint says so")
	t.eq(T.hint(T.fresh(T.SM_NONE))["res"], [["h_compare", []]], "other samples: compare only")


static func run_untouched(t) -> void:
	seed(4242)
	var before := randi()
	seed(4242)
	var uid := ItemInstance._next_uid
	for sm in T.SAMPLES:
		for id in T.ROUTE_ORDER:
			T.snapshot(T.look(_do(T.fresh(sm), T.ROUTES[id])["trial"], 0)["trial"])
	t.eq([randi(), ItemInstance._next_uid], [before, uid], "the global stream and the item counter are untouched")
