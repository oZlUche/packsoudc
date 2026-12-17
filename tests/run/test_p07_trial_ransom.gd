## P07-T20 keep the valuable one when begging (core): the start (asking 100, wallet 40, 1 Wits, A 40 / B 70, both cards);
## the card's four rows (B alone with or without Haggle 105 no change, B lost; A alone 60 pays 40; A alone with Haggle
## pays 0 and spends 1, met; both 145, Negotiation on B only, B lost); the original copy hands B alone; the preview
## books nothing; wallet 39 refuses A alone and keeps both items and the Wits, then a changed scale deals; zero Wits
## still deals B; asking 2: 40% rounds down to 0; 1 short: Haggle saves only 1; two equal values: only the first gets
## Negotiation, a swap moves it; empty scale; the same instance twice; off and on again; a stale quote; after the deal
## only a reopen; resend, read-back and a new request never deal twice; undo, retry, sample switch; hints; the global
## stream and the item counter untouched.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_ransom.gd")
const M := preload("res://core/run/faith/p07_escape_odds_ransom.gd")
const A := T.KEY_A
const B := T.KEY_B


static func _go(t: Dictionary, acts: Array) -> Dictionary:
	for a in acts:
		var r: Dictionary
		match String(a[0]):
			"put":
				r = T.put(t, String(a[1]))
			"off":
				r = T.take_off(t, String(a[1]))
			"swap":
				r = T.swap(t)
			"haggle":
				r = T.haggle(t)
			"ask":
				r = T.ask(t)
			"cancel":
				r = T.cancel(t)
			"confirm":
				r = T.confirm(t)
			"resend":
				r = T.resend(t)
			"reload":
				r = T.read_back(t)
			"new":
				r = T.send_new(t)
		if not bool(r["ok"]):
			return {"ok": false, "why": String(r["why"]), "trial": t}
		t = r["trial"]
	return {"ok": true, "why": "", "trial": t}


const DEAL := [["ask"], ["confirm"]]


static func _r(sample: String, acts: Array) -> Dictionary:
	return T.result(_go(T.fresh(sample), acts)["trial"])


static func run_start(t) -> void:
	var r := T.result(T.fresh())
	t.eq([r["price"], r["coins"], r["left"], r["tray"], r["dealt"], r["state"]], [100, 40, 1, [], false, T.ST_NONE], "the scale is open: 100 asked, 40 gold, 1 Wits, nothing on it")
	t.eq([r["original"]["given"], r["original"]["pay"], r["original"]["left"], r["original"]["credit"], r["original"]["state"]],
		[[B], 0, 1, 105, T.ST_NOT_YET], "the original copy: B alone counts 105, pays 0, keeps the Wits, B is lost")


static func run_card_rows(t) -> void:
	var rows := [
		["B alone", [["put", B]] + DEAL, 105, 0, 1, 5, T.ST_NOT_YET, [T.G_LOST]],
		["A alone, no haggle", [["put", A]] + DEAL, 60, 40, 1, 0, T.ST_NOT_YET, [T.G_PAID]],
		["A alone, haggle", [["put", A], ["haggle"]] + DEAL, 60, 0, 0, 0, T.ST_MET, []],
		["both", [["put", A], ["put", B]] + DEAL, 145, 0, 1, 45, T.ST_NOT_YET, [T.G_LOST]],
	]
	for row in rows:
		var r := _r(T.S_PLAIN, row[1])
		t.eq([r["credit"], r["pay"], r["left"], r["waste"], r["state"], r["gaps"]], row.slice(2), "%s: %s" % [row[0], str(row.slice(2))])
	var g := _go(T.fresh(), [["put", B], ["haggle"]])
	t.eq(String(g["why"]), T.W_HAGGLE + M.H_COVERED, "B alone: Haggle can't be switched on (covered), so with or without it is the same")
	var both := _r(T.S_PLAIN, [["put", A], ["put", B]])
	t.eq([both["preview"]["top_key"], both["preview"]["neg_extra"]], [B, 35], "both: Negotiation only on B (the highest)")
	var a := _r(T.S_PLAIN, [["put", A], ["haggle"]] + DEAL)
	t.eq([a["fate"][A], a["fate"][B], a["given"]], ["handed", "kept", [A]], "met: by the receipt A goes, B stays")


static func run_preview(t) -> void:
	var r := _r(T.S_PLAIN, [["put", A], ["haggle"]])
	var p: Dictionary = r["preview"]
	t.eq([p["price"], p["items"], p["neg_extra"], p["need_plain"], p["savings"], p["coins"], p["use"], p["waste"]],
		[100, 40, 20, 40, 40, 0, 1, 0], "the preview splits price, extra, need, saving, pay and Wits")
	t.eq([r["dealt"], r["coins"], r["left"], r["state"]], [false, 40, 1, T.ST_NONE], "a preview books nothing and is no verdict")
	var q := _r(T.S_PLAIN, [["put", A], ["haggle"], ["ask"], ["cancel"]])
	t.eq([q["dealt"], q["left"], q["log"].size()], [false, 1, 0], "a cancelled quote sends nothing")


static func run_wallet(t) -> void:
	var r := _r(T.S_C39, [["put", A]] + DEAL)
	t.eq([r["dealt"], r["coins"], r["left"], r["log"][0]["why"], r["log"][0]["req"], r["fate"][A]], [false, 39, 1, M.X_SHORT, "r1", "kept"],
		"wallet 39: A alone without Haggle is refused, both items and the Wits stay")
	var s := _r(T.S_C39, [["put", A]] + DEAL + [["haggle"]] + DEAL)
	t.eq([s["dealt"], s["req"], s["pay"], s["left"], s["state"]], [true, "r2", 0, 0, T.ST_MET], "then a changed scale deals (request 2)")
	var z := _r(T.S_ZERO, [["put", B]] + DEAL)
	t.eq([z["dealt"], z["pay"], z["left"]], [true, 0, 0], "zero Wits: B still deals")
	t.eq(String(_go(T.fresh(T.S_ZERO), [["put", A], ["haggle"]])["why"]), T.W_HAGGLE + M.H_NO_LEFT, "zero Wits: no Haggle")


static func run_rounding(t) -> void:
	t.eq(String(_go(T.fresh(T.S_P2), [["haggle"]])["why"]), T.W_HAGGLE + M.H_NO_SAVING, "asking 2: 40% rounds to 0, no saving")
	var p2 := _r(T.S_P2, DEAL)
	t.eq([p2["dealt"], p2["pay"], p2["left"]], [true, 2, 1], "asking 2 on an empty scale: pays 2, keeps the Wits")
	var g := _r(T.S_GAP1, [["put", A], ["haggle"]])
	t.eq([g["preview"]["credit"], g["preview"]["need_plain"], g["preview"]["savings"], M.part(100, M.HAGGLE_PCT)], [99, 1, 1, 40],
		"1 short: Haggle could count 40 but saves only 1")


static func run_scale(t) -> void:
	var a := _r(T.S_SAME, [["put", A], ["put", B]])
	var b := _r(T.S_SAME, [["put", B], ["put", A]])
	t.eq([a["preview"]["top_key"], b["preview"]["top_key"], a["preview"]["credit"]], [A, B, 175], "equal values: only the first put gets Negotiation")
	var w := _r(T.S_SAME, [["put", A], ["put", B], ["swap"]])
	t.eq([w["tray"], w["preview"]["top_key"]], [[B, A], B], "a swap moves it")
	var o := _r(T.S_SAME, [["put", A], ["put", B], ["off", A], ["put", A]])
	t.eq([o["tray"], o["preview"]["top_key"]], [[B, A], B], "off and on again: back at the end")
	t.eq(String(_go(T.fresh(), [["put", A], ["put", A]])["why"]), T.W_DUP, "the same instance twice is refused")
	t.eq(String(_go(T.fresh(), [["off", A]])["why"]), T.W_NOT_ON, "taking off what is not on")
	t.eq(String(_go(T.fresh(), [["put", A], ["swap"]])["why"]), T.W_NO_SWAP, "a swap needs two")
	var e := _r(T.S_PLAIN, DEAL)
	t.eq([e["dealt"], e["log"][0]["why"], e["coins"]], [false, M.X_SHORT, 40], "empty scale: 100 short of 40, nothing moves")
	t.eq(String(_go(T.fresh(), [["put", A], ["ask"], ["put", B], ["confirm"]])["why"]), T.W_STALE, "a quote goes stale when the scale changes")
	var h := _r(T.S_PLAIN, [["put", A], ["haggle"], ["put", B]])
	t.eq(h["haggle_on"], false, "a change that makes Haggle useless switches it off")
	var d: Dictionary = _go(T.fresh(), [["put", A], ["haggle"]] + DEAL)["trial"]
	t.eq([String(T.put(d, B)["why"]), String(T.take_off(d, A)["why"]), String(T.ask(d)["why"])], [T.W_DEALT, T.W_DEALT, T.W_DEALT], "after the deal only a reopen")


static func run_requests(t) -> void:
	var r := _r(T.S_PLAIN, [["put", A], ["haggle"]] + DEAL + [["resend"], ["reload"], ["new"]])
	var rows: Array = r["log"]
	t.eq(rows.map(func(x): return [x["kind"], x["req"], x["ok"], x["replay"], x["coins"], x["left"]]),
		[["confirm", "r1", true, false, 40, 0], ["resend", "r1", true, true, 40, 0], ["reload", "r1", true, true, 40, 0], ["new", "r2", false, false, 40, 0]],
		"resend and read-back return the first deal; a new request is refused (done)")
	t.eq([r["given"], r["left"], r["coins"]], [[A], 0, 40], "nothing handed or spent twice")
	t.eq(String(_go(T.fresh(), [["resend"]])["why"]), T.W_NO_REQ, "nothing to resend")


static func run_undo(t) -> void:
	var g := _go(T.fresh(), [["put", A], ["haggle"]] + DEAL)
	var u := T.undo(g["trial"])
	t.eq([T.result(u["trial"])["dealt"], T.result(u["trial"])["left"]], [false, 1], "undo the confirm: the copy is as before")
	var re := T.retry(g["trial"])
	t.eq([re["trial"]["acts"], T.result(re["trial"])["tray"]], [[], []], "retry: the same start")
	var sw := T.switch_sample(g["trial"], T.S_C39)
	t.eq([sw["trial"]["sample"], T.result(sw["trial"])["coins"]], [T.S_C39, 39], "switch sample: fresh")
	t.eq(String(T.undo(T.fresh())["why"]), T.W_NO_ACT, "nothing to undo")


static func run_hints(t) -> void:
	var g := _go(T.fresh(), [["put", B]] + DEAL)
	var h := T.hint(g["trial"])
	t.eq((h["res"] as Array).map(func(x): return x[0]), ["h_lost"], "first hint: what is missing")
	var h2 := T.hint(h["trial"])
	t.eq((h2["res"] as Array).map(func(x): return x[0]), ["h_lost", "h_neg", "h_haggle", "h_now"], "second hint: the two cards")
	t.eq(String(T.hint(h2["trial"])["why"]), T.W_HINTS, "two hints at most")
	t.eq((T.hint(T.fresh())["res"] as Array).map(func(x): return x[0]), ["h_deal"], "no deal yet: say so")


static func run_untouched(t) -> void:
	seed(4242)
	var before := randi()
	seed(4242)
	var uid := ItemInstance._next_uid
	for s in T.SAMPLE_KEYS:
		T.snapshot(_go(T.fresh(s), [["put", A], ["haggle"]] + DEAL + [["resend"], ["reload"]])["trial"])
	t.eq([randi(), ItemInstance._next_uid], [before, uid], "the global stream and the item counter are untouched")
