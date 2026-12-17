## P07-T18 take two, keep seven in ten (core): the start (E1, 48 / 40, 3 chances, 01S5 held); the card's six rows (two
## one-cell goods no probe 60; probe 1 then two 70 met, either order; probe 2 / 3 70 but over time; probe 1 one good 85
## too few; probe 1 one good and a short sword 55; probe 1 two goods at 58 60 burdened); an estimate while picking; no
## probe after the first act and none from the shared chances; the real try (69 lands, 70 does not, the same plan two
## ways); cancel costs nothing; resend and read-back never roll again; a drop lowers the weight not the cells; a new
## encounter counts only its own cells, old items still weigh, the probe is not paid again; zero chances still try; no
## roll before a steal, while picking, after a miss or when the fight is blocked; 57/58 and 76/77 by the real levels;
## undo, retry; hints; the global stream and the item counter untouched.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_escape.gd")
const P := preload("res://core/run/faith/p07_escape_odds_practice.gd")
const TRY := preload("res://core/run/faith/p07_escape_odds_try.gd")
const O := preload("res://core/run/faith/p07_escape_odds.gd")


static func _go(t: Dictionary, acts: Array) -> Dictionary:
	for a in acts:
		var r: Dictionary
		match String(a[0]):
			"probe":
				r = T.probe(t, int(a[1]))
			"steal":
				r = T.steal(t, String(a[1]))
			"take":
				r = T.take(t)
			"drop":
				r = T.drop(t, String(a[1]))
			"miss":
				r = T.miss(t)
			"confirm":
				r = T.confirm(t)
			"resend":
				r = T.resend(t)
			"reload":
				r = T.read_back(t)
			"face":
				r = T.face(t)
			"zero":
				r = T.zero(t)
			"block":
				r = T.block(t)
		if not bool(r["ok"]):
			return {"ok": false, "why": String(r["why"]), "trial": t}
		t = r["trial"]
	return {"ok": true, "why": "", "trial": t}


const TWO := [["steal", T.SALVE], ["take"], ["steal", T.BANDAGE], ["take"]]


static func run_start(t) -> void:
	var p := T.copy_of(T.fresh())
	t.eq([p.enc_no, p.stage, p.left, p.weight(), P.CAP, p.card, p.probe], [1, "page", 3, 40, 48, true, 0], "E1 faced: 48 / 40, 3 chances, 01S5 held, no probe")
	var r := T.result(T.fresh())
	t.eq([r["state"], r["cells"], r["odds_why"]], [T.ST_NONE, 0, O.X_NONE], "nothing stolen: no verdict")


static func run_card_rows(t) -> void:
	var rows := [
		["two, no probe", [], TWO, 60, T.ST_NOT_YET, [T.G_PCT]],
		["probe 1, two", [["probe", 1]], TWO, 70, T.ST_MET, []],
		["probe 1, two, other order", [["probe", 1]], [["steal", T.BANDAGE], ["take"], ["steal", T.SALVE], ["take"]], 70, T.ST_MET, []],
		["probe 2, two", [["probe", 2]], TWO, 70, T.ST_NOT_YET, [T.G_TIME]],
		["probe 3, two", [["probe", 3]], TWO, 70, T.ST_NOT_YET, [T.G_TIME]],
		["probe 1, one", [["probe", 1]], [["steal", T.SALVE], ["take"]], 85, T.ST_NOT_YET, [T.G_TWO]],
		["probe 1, one + sword", [["probe", 1]], [["steal", T.SALVE], ["take"], ["steal", T.SWORD_A], ["take"]], 55, T.ST_NOT_YET, [T.G_PCT]],
	]
	for row in rows:
		var r := T.result(_go(T.fresh(), (row[1] as Array) + (row[2] as Array))["trial"])
		t.eq([r["pct"], r["state"], r["gaps"]], [row[3], row[4], row[5]], String(row[0]))
	var h := T.result(_go(T.fresh(T.S_W58), [["probe", 1]] + TWO)["trial"])
	t.eq([h["weight"], h["row"], h["base"], h["bonus"], h["pct"], h["state"], h["short"]], [58, O.LOAD_STRAIN, 50, 10, 60, T.ST_NOT_YET, 10], "probe 1, two at 58: burdened, 60, 10 short")
	var s := T.result(_go(T.fresh(), [["probe", 1], ["steal", T.SALVE], ["take"], ["steal", T.SWORD_A], ["take"]])["trial"])
	t.eq([s["cells"], s["weight"], s["short"]], [4, 50, 15], "one + sword: 4 cells, 50, 15 short")
	t.eq(T.result(_go(T.fresh(), [["probe", 1]] + TWO)["trial"])["plain"]["pct"], 60, "the plain way on the same start: 60")


static func run_picking(t) -> void:
	var g := _go(T.fresh(), [["probe", 1], ["steal", T.SALVE], ["take"], ["steal", T.BANDAGE]])
	var r := T.result(g["trial"])
	t.eq([r["state"], r["estimate"], r["pct"], r["gaps"].has(T.G_BUSY)], [T.ST_PICKING, true, 70, true], "picking: an estimate (70), no verdict")
	t.eq(String(T.quote(g["trial"])["why"]), TRY.X_BUSY, "no try while picking")
	t.eq(String(T.probe(_go(T.fresh(), [["steal", T.SALVE]])["trial"], 1)["why"]), "acted", "no probe after the first act")
	var p := T.copy_of(_go(T.fresh(), [["probe", 3]])["trial"])
	t.eq([p.left, p.probe], [3, 3], "the probe takes no shared chance")
	t.eq(String(T.probe(_go(T.fresh(), [["probe", 1]])["trial"], 1)["why"]), "paid", "one probe only")


static func run_try(t) -> void:
	var ok := _go(T.fresh(T.S_PLAIN, "s69"), [["probe", 1]] + TWO + [["confirm"]])
	var r := T.result(ok["trial"])
	t.eq([r["try"]["pct"], r["try"]["roll"], r["try"]["ok"], r["stage"], r["state"]], [70, 69, true, "escaped", T.ST_MET], "s69: 70% rolls 69: gets away, the items kept")
	var no := _go(T.fresh(T.S_PLAIN, "s70"), [["probe", 1]] + TWO + [["confirm"]])
	r = T.result(no["trial"])
	t.eq([r["try"]["pct"], r["try"]["roll"], r["try"]["ok"], r["stage"], r["state"]], [70, 70, false, "fight", T.ST_MET], "s70: 70% rolls 70: the fight starts; the plan still met")
	t.eq([TRY.lands(70, 69), TRY.lands(70, 70)], [true, false], "69 lands, 70 does not")
	var lucky := _go(T.fresh(), TWO + [["confirm"]])
	r = T.result(lucky["trial"])
	t.eq([r["try"]["ok"], r["state"]], [true, T.ST_NOT_YET], "the practice seed gets away at 60: still not met (luck does not pass)")
	var a := T.ask(_go(T.fresh(), TWO)["trial"])
	var c := T.cancel(a["trial"])
	t.eq([a["res"]["pct"], c["trial"]["asking"], c["trial"]["acts"].size(), T.copy_of(c["trial"]).left, TRY.tried(T.copy_of(c["trial"]).try_state, 1)],
		[60, false, 4, 1, false], "ask then cancel: nothing rolled or spent")
	var re := _go(ok["trial"], [["resend"]])
	t.eq([re["ok"], T.copy_of(re["trial"]).try_state["ver"], T.result(re["trial"])["try"]["roll"]], [true, 1, 69], "resend: the first result back, no new roll")
	var rl := _go(ok["trial"], [["reload"]])
	t.eq([T.result(rl["trial"])["try"]["ok"], T.result(rl["trial"])["stage"]], [true, "escaped"], "read back: the same result")
	t.eq(String(T.confirm(ok["trial"])["why"]), TRY.X_TRIED, "a second try in the same encounter is refused")


static func run_boundaries(t) -> void:
	var d := _go(T.fresh(), [["probe", 1]] + TWO + [["drop", T.SALVE]])
	var r := T.result(d["trial"])
	t.eq([r["cells"], r["weight"], r["kept"].size(), r["pct"], r["state"]], [2, 41, 1, 70, T.ST_NOT_YET], "drop one: the weight drops, the cells stay, one kept: too few")
	var e := _go(T.fresh(), [["probe", 1]] + TWO + [["confirm"], ["face"], ["steal", T.SWORD_A], ["take"]])
	r = T.result(e["trial"])
	t.eq([r["enc"], r["cells"], r["weight"], r["probe"], r["pct"], r["kept"]], [2, 3, 51, 1, 70, [T.SWORD_A]], "a new encounter: its own 3 cells, the old goods still weigh (51), the probe kept unpaid")
	var z := _go(T.fresh(), TWO + [["zero"]])
	t.eq([T.copy_of(z["trial"]).left, T.quote(z["trial"])["why"]], [0, TRY.X_OK], "no chances left: the try is still open")
	t.eq(String(T.quote(T.fresh())["why"]), TRY.X_NONE, "nothing stolen: no try")
	t.eq(String(T.quote(_go(T.fresh(), [["miss"]])["trial"])["why"]), TRY.X_FORCED, "a miss: only the fight")
	t.eq(String(T.quote(_go(T.fresh(), TWO + [["block"]])["trial"])["why"]), TRY.X_BLOCK, "the fight is blocked: no roll")
	var lv := {}
	for s in [T.S_W57, T.S_W58, T.S_W76, T.S_W77]:
		var rr := T.result(_go(T.fresh(s), TWO)["trial"])
		lv[s] = [rr["weight"], rr["level"]]
	t.eq(lv, {T.S_W57: [57, 0], T.S_W58: [58, 1], T.S_W76: [76, 1], T.S_W77: [77, 2]}, "57 / 58 and 76 / 77 by the real levels")


static func run_undo(t) -> void:
	var g := _go(T.fresh(), [["probe", 1]] + TWO)
	var u := T.undo(g["trial"])
	var p := T.copy_of(u["trial"])
	t.eq([p.stage, p.left, p.bag.size(), String(p.candidate.get("key", ""))], ["picking", 1, 1, T.BANDAGE], "undo the tidy: back to picking the bandage")
	var re := T.retry(g["trial"])
	t.eq([re["trial"]["acts"], T.copy_of(re["trial"]).left], [[], 3], "retry: the same start")
	var sw := T.switch_sample(g["trial"], T.S_W58)
	t.eq([sw["trial"]["sample"], sw["trial"]["acts"]], [T.S_W58, []], "switch sample: fresh")
	t.eq(String(T.undo(T.fresh())["why"]), T.W_NO_ACT, "nothing to undo")
	t.eq(String(T.steal(_go(T.fresh(), [["steal", T.SALVE], ["take"]])["trial"], T.SALVE)["why"]), "taken", "the same item twice is refused")


static func run_hints(t) -> void:
	var g := _go(T.fresh(), TWO)
	var h := T.hint(g["trial"])
	t.eq((h["res"] as Array).map(func(x): return x[0]), ["h_pct"], "first hint: what is missing")
	var h2 := T.hint(h["trial"])
	t.eq((h2["res"] as Array).map(func(x): return x[0]), ["h_pct", "h_cells", "h_load", "h_probe"], "second hint: cells and load each")
	t.eq(String(T.hint(h2["trial"])["why"]), T.W_HINTS, "two hints at most")
	t.eq(h2["trial"]["acts"], g["trial"]["acts"], "hints pick nothing")


static func run_untouched(t) -> void:
	seed(4242)
	var before := randi()
	seed(4242)
	var uid := ItemInstance._next_uid
	for s in T.SEED_KEYS:
		T.snapshot(_go(T.fresh(T.S_PLAIN, s), [["probe", 1]] + TWO + [["confirm"]])["trial"])
	t.eq([randi(), ItemInstance._next_uid], [before, uid], "the global stream and the item counter are untouched")
