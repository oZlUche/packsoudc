## P07-T26 ambush cut or first hit (core): the fixed numbers from L2-17 Scout.compare (plain 140 / foe 1.2 s / me 2.4 s,
## rush 160 / me 0.9 s / foe 1.2 s); the copy (Wait 1); events in time order, the ambush not sent to the module; the card
## table (plain: +4 then +0; rush: +8 then +0); the verdict from the receipts; the guess never judged; A2: a missed first
## hit, a dodged blow, damage over time only, extra and counter hits, start time 10, the 12-12 tie in both orders; a resend
## counts once; undo, retry and scene switches rebuild the hit marks; hints; the global stream and item counter untouched.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_initiative.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")


static func _go(t: Dictionary, acts: Array) -> Dictionary:
	for a in acts:
		var r: Dictionary
		match String(a[0]):
			"pick":
				r = T.pick(t, String(a[1]))
			"guess":
				r = T.guess(t, String(a[1]))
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


static func _ids(scene: String, which: String) -> Array:
	var out: Array = []
	for ev in T.events(scene, which):
		out.append("%s@%d" % [String(ev["id"]), int(ev["t"])])
	return out


static func run_numbers(t) -> void:
	var p := T.numbers(T.SC_MAIN, T.PICK_PLAIN)
	var q := T.numbers(T.SC_MAIN, T.PICK_RUSH)
	t.eq([p["left"], p["foe"], p["me"], p["insight"]], [140, 12, 24, 0], "plain: 140 left, foe 1.2 s, me 2.4 s, no insight")
	t.eq([q["left"], q["foe"], q["me"]], [160, 12, 9], "rush: 160 left, me 0.9 s, foe 1.2 s")
	var s := T.start()
	t.eq([s["wait"], s["wait_done"], s["foe_acted"], s["head"], s["see"]], [1, false, false, false, 0], "a copy: one Wait, nothing else")
	t.eq(_ids(T.SC_MAIN, T.PICK_PLAIN), ["a1@0", "f1@12", "m1@24", "m2@45"], "plain order: ambush, foe, me, me")
	t.eq(_ids(T.SC_MAIN, T.PICK_RUSH), ["a1@0", "m1@9", "f1@12", "m2@30"], "rush order: ambush, me, foe, me at 3.0 s")
	t.eq([T.first_actor(T.SC_MAIN, T.PICK_PLAIN), T.first_actor(T.SC_MAIN, T.PICK_RUSH)], ["foe", "me"], "who acts first")
	var r := T.result(T.fresh())
	t.eq([r["state"], r["mine"]], [T.ST_NONE, {}], "nothing picked: no verdict")
	t.eq(String(T.step(T.fresh())["why"]), T.W_NO_PICK, "nothing to reveal before a pick")


static func run_card_rows(t) -> void:
	var a := _r([["pick", "plain"], ["all"]])
	var p: Dictionary = a["mine"]
	t.eq([p["left"], p["waits"], p["first_me"], p["first_foe"], p["foe_acted"]], [140, [4, 0], 24, 12, true], "plain: +4, then +0")
	t.eq([a["state"], a["gaps"]], [T.ST_NOT_YET, [T.G_ORDER, T.G_WAIT]], "plain: the foe acted first, only 4")
	var b := _r([["pick", "rush"], ["all"]])
	var q: Dictionary = b["mine"]
	t.eq([q["left"], q["waits"], q["first_me"], q["first_foe"]], [160, [8, 0], 9, 12], "rush: +8, then +0")
	t.eq([b["state"], b["gaps"]], [T.ST_MET, []], "rush: met")
	t.eq(b["diff"], {"left": 20, "lead": 15, "wait": 4}, "rush against plain: 20 less cut, 1.5 s earlier, 4 more")
	t.eq([b["original"]["waits"], b["original"]["left"]], [[4, 0], 140], "the original column stays plain")
	var raid: Dictionary = q["lines"][0]
	t.eq([raid["side"], raid["left"], raid["wait"]], ["raid", 160, 0], "the ambush is no own hit and takes no Wait")


static func run_steps(t) -> void:
	var g := _go(T.fresh(), [["pick", "rush"], ["guess", "foe"], ["step"], ["step"]])
	var r := T.result(g["trial"])
	t.eq([r["shown"], r["mine"]["waits"], r["state"], r["gaps"]], [2, [8], T.ST_NOT_YET, [T.G_SHOW]], "two steps: +8 shown, two to go")
	t.eq([r["first"], r["guess_right"]], ["me", false], "a wrong guess is shown, never judged")
	var all := T.reveal_all(g["trial"])
	t.eq(T.result(all["trial"])["state"], T.ST_MET, "the rest at once: met, even with the wrong guess")
	t.eq(String(T.step(all["trial"])["why"]), T.W_ALL, "nothing left to show")
	var re := T.pick(all["trial"], "plain")
	t.eq(T.result(re["trial"])["mine"]["waits"], [4, 0], "a re-pick replays the same acts on the plain copy")
	t.eq(String(T.guess(g["trial"], "x")["why"]), T.W_BAD, "a bad guess is refused")


static func run_a2(t) -> void:
	var m := _r([["pick", "rush"], ["all"]], T.SC_MISS)
	t.eq([m["mine"]["waits"], m["mine"]["first_me"], m["state"]], [[4], 9, T.ST_COMPARE], "rush, first hit misses: 3.0 s only +4")
	t.eq(_ids(T.SC_MISS, "rush"), ["a1@0", "m1@9", "f1@12", "m2@30"], "the miss scene: re-hit at 3.0 s")
	var d := _r([["pick", "plain"], ["all"]], T.SC_DODGED)
	t.eq([d["mine"]["waits"], d["mine"]["lines"][1]["dodged"]], [[4, 0], true], "the foe acts first and is dodged: still +4")
	var o := _r([["pick", "plain"], ["all"]], T.SC_DOT)
	t.eq([o["mine"]["waits"], o["mine"]["first_foe"], o["mine"]["foe_acted"]], [[8, 0], -1, false], "only damage over time: +8")
	var e := _r([["pick", "plain"], ["all"]], T.SC_EXTRA)
	t.eq([e["mine"]["waits"], e["mine"]["lines"][1]["wait"], e["mine"]["lines"][3]["wait"]], [[4, 0], 0, 0], "extra and counter take no Wait (plain +4)")
	var e2 := _r([["pick", "rush"], ["all"]], T.SC_EXTRA)
	t.eq(e2["mine"]["waits"], [8, 0], "extra before, counter after: rush still +8")
	var y := T.numbers(T.SC_EARLY, "rush")
	t.eq([y["me"], T.numbers(T.SC_EARLY, "plain")["me"]], [0, 10], "start 10: rush at 0 at the earliest")
	t.eq(_r([["pick", "plain"], ["all"]], T.SC_EARLY)["mine"]["waits"], [8, 0], "start 10 plain: before the foe, +8")
	var tf := _r([["pick", "rush"], ["all"]], T.SC_TIE_FOE)
	var tm := _r([["pick", "rush"], ["all"]], T.SC_TIE_ME)
	t.eq([T.numbers(T.SC_TIE_FOE, "rush")["me"], tf["mine"]["waits"], tm["mine"]["waits"]], [12, [4, 0], [8, 0]], "12 against 12: input order decides (+4 / +8)")
	t.eq([tf["state"], tm["state"]], [T.ST_COMPARE, T.ST_COMPARE], "the tie is compared only")


static func run_resend(t) -> void:
	var g := _go(T.fresh(), [["pick", "rush"], ["step"], ["step"], ["resend"], ["resend"]])
	var r := T.result(g["trial"])
	t.eq([r["mine"]["waits"], r["mine"]["wait_total"], r["shown"]], [[8], 8, 2], "resending m1 twice: +8 once")
	var lines: Array = r["mine"]["lines"]
	t.eq([lines.size(), lines[2]["replay"], lines[3]["replay"]], [4, true, true], "the resends are marked as replays")
	t.eq(String(T.resend(T.pick(T.fresh(), "rush")["trial"])["why"]), T.W_NONE, "nothing shown yet to send again")
	var a := _go(T.fresh(), [["pick", "rush"], ["step"], ["resend"]])
	t.eq(T.result(a["trial"])["mine"]["lines"][1]["left"], 160, "resending the ambush shows the same cut")


static func run_undo(t) -> void:
	var g := _go(T.fresh(), [["pick", "rush"], ["all"]])
	var u := T.undo(g["trial"])
	var ur := T.result(u["trial"])
	t.eq([ur["shown"], ur["mine"]["wait_done"]], [0, false], "undo: from the start again, Wait not used")
	var s := T.switch_scene(g["trial"], T.SC_MISS)
	t.eq([s["trial"]["acts"], s["trial"]["pick"], s["trial"]["hint"]], [[], "", 0], "a scene switch carries nothing over")
	var re := T.retry(T.hint(T.show_goal(g["trial"])["trial"])["trial"])
	t.eq([re["trial"]["acts"], re["trial"]["hint"], re["trial"]["goal"]], [[], 0, true], "retry: no old hint, goal kept")
	t.eq(String(T.undo(T.fresh())["why"]), T.W_NO_ACT, "nothing to undo")


static func run_hints(t) -> void:
	var g := _go(T.fresh(), [["pick", "plain"], ["all"]])
	var h := T.hint(g["trial"])
	t.eq(h["res"], [["h_who", [12, 24]]], "first hint: who acts first (foe 1.2 s, me 2.4 s)")
	var h2 := T.hint(h["trial"])
	t.eq(h2["res"], [["h_who", [12, 24]], ["h_rush", [15, 24, 9, 12]]], "second hint: rush is 1.5 s earlier")
	t.eq(String(T.hint(h2["trial"])["why"]), T.W_HINTS, "two hints at most")
	var m := T.hint(_go(T.fresh(), [["pick", "rush"], ["all"]])["trial"])
	t.eq(m["res"][0], ["h_met", []], "met: the first hint says so")


static func run_untouched(t) -> void:
	seed(4242)
	var before := randi()
	seed(4242)
	var uid := ItemInstance._next_uid
	for sc in T.SCENES:
		for p in T.PICKS:
			T.snapshot(_go(T.fresh(sc), [["pick", p], ["all"], ["resend"]])["trial"])
	t.eq([randi(), ItemInstance._next_uid], [before, uid], "the global stream and the item counter are untouched")
