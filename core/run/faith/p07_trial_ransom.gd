## P07-T20: a free practice "keep the valuable one when begging for mercy" (practice only).
##
## The player has lost and opened the ransom scale: the original asking price 100 (a constructed input), 40 gold in the
## wallet, 1 shared Wits, Negotiation (01P2) and Haggle (01S2) held, and only two ordinary goods on hand: A valued 40 and
## B valued 70. The goal: close the deal, keep the original B and pay 0 gold.
##
## Only the L2-16 ransom module is used ([code]P07EscapeOddsRansom.plan[/code] for the preview, [code]deal[/code] for
## the deal), settled by the ten-card rules. Not T18's vanish roll. The player puts goods on the scale, takes them off,
## swaps their order and chooses whether to haggle; the preview splits the asking price, Negotiation's extra, the real
## saving, the gold still to pay, the overflow and the Wits to be spent. Only a confirmed deal books anything, on the
## player's own copy. A second, independent copy hands over B alone (the original way). The verdict reads the deal's
## receipt, the copy's wallet and Wits, and the instance keys on the dealt tray; the items' fate is only a practice
## reckoning (nothing is moved). An estimate or a preview never passes the goal.
##
## Every op takes a trial (a Dictionary) and returns {ok, why, trial, res}; a refusal keeps the trial as it was. The
## trial keeps the player's acts and replays them on a fresh copy, so an undo, a retry, a sample switch or a reopen is
## the same replay. A sent request (even one that was refused for want of gold) is an act of its own.
class_name P07TrialRansom
extends RefCounted

const M := preload("res://core/run/faith/p07_escape_odds_ransom.gd")

const KEY_A := "A21"
const KEY_B := "B22"
const KEYS: Array[String] = [KEY_A, KEY_B]
const ITEM_IDS := {KEY_A: "copper_ingot", KEY_B: "spyglass"}
const TARGET := KEY_B
const CARDS := {"neg": true, "haggle": true}

## Samples: {price, coins, left, values}; plain is the card's A1 table
const S_PLAIN := "plain"
const S_C39 := "c39"
const S_ZERO := "zero"
const S_P2 := "p2"
const S_GAP1 := "gap1"
const S_SAME := "same"
const SAMPLES := {
	S_PLAIN: {"price": 100, "coins": 40, "left": 1, "values": {KEY_A: 40, KEY_B: 70}},
	S_C39: {"price": 100, "coins": 39, "left": 1, "values": {KEY_A: 40, KEY_B: 70}},
	S_ZERO: {"price": 100, "coins": 40, "left": 0, "values": {KEY_A: 40, KEY_B: 70}},
	S_P2: {"price": 2, "coins": 40, "left": 1, "values": {KEY_A: 40, KEY_B: 70}},
	S_GAP1: {"price": 100, "coins": 40, "left": 1, "values": {KEY_A: 66, KEY_B: 70}},
	S_SAME: {"price": 100, "coins": 40, "left": 1, "values": {KEY_A: 70, KEY_B: 70}},
}
const SAMPLE_KEYS: Array[String] = [S_PLAIN, S_C39, S_ZERO, S_P2, S_GAP1, S_SAME]

## Refusals
const W_OK := ""
const W_NO_ACT := "no_act"
const W_HINTS := "hints"
const W_BAD := "bad"
const W_DUP := "dup"              # the same instance is already on the scale
const W_NOT_ON := "not_on"        # not on the scale
const W_NO_SWAP := "no_swap"      # fewer than two on the scale
const W_DEALT := "dealt"          # the copy has dealt: only a reopen (retry) changes it
const W_NO_QUOTE := "no_quote"    # nothing asked
const W_STALE := "stale"          # the scale changed after the quote
const W_NO_REQ := "no_req"        # nothing was sent yet
const W_HAGGLE := "haggle:"       # prefix: Haggle can't be switched on (the module's reason follows)

## Verdict
const G_DEAL := "deal"            # no deal closed
const G_LOST := "lost"            # B was handed over
const G_PAID := "paid"            # gold was paid
const ST_NONE := "none"
const ST_MET := "met"
const ST_NOT_YET := "not_yet"

## The original way: B alone, no haggle
const ORIGINAL_REQ := "o1"


#region trial
static func fresh(sample := S_PLAIN) -> Dictionary:
	return {"sample": sample if SAMPLES.has(sample) else S_PLAIN, "acts": [], "hint": 0, "goal": false}


static func cfg(t: Dictionary) -> Dictionary:
	return SAMPLES[String(t["sample"])]


static func row_of(t: Dictionary, key: String) -> Dictionary:
	return {"key": key, "id": String(ITEM_IDS[key]), "value": int(cfg(t)["values"][key]), "ordinary": true}


static func rows_of(t: Dictionary, keys: Array) -> Array:
	return keys.map(func(k): return row_of(t, String(k)))


## A fresh copy: the scale, Haggle off, the ransom state, the open quote and the request log
static func base(t: Dictionary) -> Dictionary:
	var c := cfg(t)
	return {"tray": [], "haggle_on": false, "s": M.fresh(int(c["left"]), int(c["coins"])), "tver": 0, "quote": {},
		"req_no": 0, "last": {}, "log": [], "dealt": ""}


static func plan_of(t: Dictionary, b: Dictionary, haggle_on: bool) -> Dictionary:
	var s: Dictionary = b["s"]
	return M.plan(int(cfg(t)["price"]), rows_of(t, b["tray"]), CARDS, haggle_on, int(s["left"]), int(s["coins"]))


## A scale change that makes Haggle useless switches it off (it is not switched back on by itself)
static func _keep_haggle(t: Dictionary, b: Dictionary) -> void:
	if bool(b["haggle_on"]) and String(plan_of(t, b, true)["haggle_why"]) != M.H_OK:
		b["haggle_on"] = false


static func _changed(t: Dictionary, b: Dictionary) -> void:
	_keep_haggle(t, b)
	b["tver"] = int(b["tver"]) + 1


static func _send(b: Dictionary, q: Dictionary, kind: String) -> Dictionary:
	var r := M.deal(b["s"], q)
	b["s"] = r["state"]
	var res: Dictionary = r["res"]
	var s: Dictionary = b["s"]
	var given: Array = (q.get("tray", []) as Array).map(func(x): return String((x as Dictionary)["key"]))
	var row := {"kind": kind, "req": String(q["req"]), "ok": bool(r["ok"]), "why": String(r["why"]),
		"replay": bool(res.get("replay", false)), "given": given, "coins": int(s["coins"]), "left": int(s["left"]),
		"pay": int(res.get("coins", 0)), "use": int(res.get("use", 0))}
	(b["log"] as Array).append(row)
	if bool(r["ok"]) and not bool(res.get("replay", false)):
		b["dealt"] = String(q["req"])
	return {"ok": true, "why": W_OK, "res": row}


## One act on a copy; {ok, why, res}. A refusal changes nothing.
static func act_on(t: Dictionary, b: Dictionary, a: Array) -> Dictionary:
	var dealt := String(b["dealt"]) != ""
	match String(a[0]):
		"put":
			var key := String(a[1])
			if dealt:
				return _bad(W_DEALT)
			if not KEYS.has(key):
				return _bad(W_BAD)
			if (b["tray"] as Array).has(key):
				return _bad(W_DUP)
			(b["tray"] as Array).append(key)
			_changed(t, b)
		"off":
			var key := String(a[1])
			if dealt:
				return _bad(W_DEALT)
			if not (b["tray"] as Array).has(key):
				return _bad(W_NOT_ON)
			(b["tray"] as Array).erase(key)
			_changed(t, b)
		"swap":
			if dealt:
				return _bad(W_DEALT)
			if (b["tray"] as Array).size() < 2:
				return _bad(W_NO_SWAP)
			(b["tray"] as Array).reverse()
			_changed(t, b)
		"haggle":
			if dealt:
				return _bad(W_DEALT)
			if not bool(b["haggle_on"]):
				var why := String(plan_of(t, b, true)["haggle_why"])
				if why != M.H_OK:
					return _bad(W_HAGGLE + why)
			b["haggle_on"] = not bool(b["haggle_on"])
			b["tver"] = int(b["tver"]) + 1
		"ask":
			if dealt:
				return _bad(W_DEALT)
			b["quote"] = {"tver": int(b["tver"]), "plan": plan_of(t, b, bool(b["haggle_on"]))}
			return {"ok": true, "why": W_OK, "res": b["quote"]}
		"cancel":
			if (b["quote"] as Dictionary).is_empty():
				return _bad(W_NO_QUOTE)
			b["quote"] = {}
		"confirm":
			if (b["quote"] as Dictionary).is_empty():
				return _bad(W_NO_QUOTE)
			if int(b["quote"]["tver"]) != int(b["tver"]):
				return _bad(W_STALE)
			b["quote"] = {}
			b["req_no"] = int(b["req_no"]) + 1
			var q := {"req": "r%d" % int(b["req_no"]), "price": int(cfg(t)["price"]), "tray": rows_of(t, b["tray"]),
				"cards": CARDS.duplicate(), "haggle_on": bool(b["haggle_on"])}
			b["last"] = q
			return _send(b, q, "confirm")
		"resend":
			if (b["last"] as Dictionary).is_empty():
				return _bad(W_NO_REQ)
			return _send(b, (b["last"] as Dictionary).duplicate(true), "resend")
		"reload":
			if (b["last"] as Dictionary).is_empty():
				return _bad(W_NO_REQ)
			b["s"] = read_state(JSON.stringify(b["s"]))
			return _send(b, (b["last"] as Dictionary).duplicate(true), "reload")
		"new":
			if not dealt:
				return _bad(W_NO_ACT)
			b["req_no"] = int(b["req_no"]) + 1
			var q := {"req": "r%d" % int(b["req_no"]), "price": int(cfg(t)["price"]), "tray": rows_of(t, b["tray"]),
				"cards": CARDS.duplicate(), "haggle_on": bool(b["haggle_on"])}
			return _send(b, q, "new")
		_:
			return _bad(W_BAD)
	return {"ok": true, "why": W_OK, "res": {}}


## Read a saved ransom state back (JSON numbers come back as floats: the counters are made whole again)
static func read_state(text: String) -> Dictionary:
	var d: Dictionary = JSON.parse_string(text)
	for f in ["v", "left", "coins", "ver"]:
		d[f] = int(d[f])
	for k in d["deals"]:
		var row: Dictionary = d["deals"][k]
		for f in ["price", "items", "top", "neg_extra", "credit", "need_plain", "haggle", "savings", "use", "coins", "waste"]:
			if row.has(f):
				row[f] = int(row[f])
	return d


static func _bad(why: String) -> Dictionary:
	return {"ok": false, "why": why, "res": {}}


## Replay the acts on a fresh copy: {b, why (the first refusal), res (the last act's)}
static func play(t: Dictionary, acts: Array) -> Dictionary:
	var b := base(t)
	var res: Variant = {}
	for a in acts:
		var r := act_on(t, b, a)
		if not bool(r["ok"]):
			return {"b": b, "why": String(r["why"]), "res": r["res"]}
		res = r["res"]
	return {"b": b, "why": W_OK, "res": res}


static func copy_of(t: Dictionary) -> Dictionary:
	return play(t, t["acts"])["b"]


## The original way on its own copy: B alone, no haggle, one request
static func original(t: Dictionary) -> Dictionary:
	var b := base(t)
	b["tray"] = [KEY_B]
	_send(b, {"req": ORIGINAL_REQ, "price": int(cfg(t)["price"]), "tray": rows_of(t, [KEY_B]), "cards": CARDS.duplicate(),
		"haggle_on": false}, "confirm")
	return b


static func _ok(t: Dictionary, res: Variant = null) -> Dictionary:
	return {"ok": true, "why": W_OK, "trial": t, "res": res}


static func _no(t: Dictionary, why: String, res: Variant = null) -> Dictionary:
	return {"ok": false, "why": why, "trial": t, "res": res}


static func _try(t: Dictionary, a: Array) -> Dictionary:
	var acts: Array = (t["acts"] as Array).duplicate(true)
	acts.append(a)
	var out := play(t, acts)
	if String(out["why"]) != W_OK:
		return _no(t, String(out["why"]), out["res"])
	var n := t.duplicate(true)
	n["acts"] = acts
	return _ok(n, out["res"])
#endregion


#region ops
static func put(t: Dictionary, key: String) -> Dictionary:
	return _try(t, ["put", key])


static func take_off(t: Dictionary, key: String) -> Dictionary:
	return _try(t, ["off", key])


static func swap(t: Dictionary) -> Dictionary:
	return _try(t, ["swap"])


static func haggle(t: Dictionary) -> Dictionary:
	return _try(t, ["haggle"])


## Open the quote (nothing is booked); the scale's later change makes it stale
static func ask(t: Dictionary) -> Dictionary:
	return _try(t, ["ask"])


static func cancel(t: Dictionary) -> Dictionary:
	return _try(t, ["cancel"])


## Send the deal (P07EscapeOddsRansom.deal); a refusal for want of gold is a sent request too
static func confirm(t: Dictionary) -> Dictionary:
	return _try(t, ["confirm"])


## Send the same request again (the first answer comes back; nothing is handed over or spent twice)
static func resend(t: Dictionary) -> Dictionary:
	return _try(t, ["resend"])


## Save and read the ransom state back, then send the same request again
static func read_back(t: Dictionary) -> Dictionary:
	return _try(t, ["reload"])


## A new request after the deal (refused by the module: one deal a scale)
static func send_new(t: Dictionary) -> Dictionary:
	return _try(t, ["new"])


static func undo(t: Dictionary) -> Dictionary:
	if (t["acts"] as Array).is_empty():
		return _no(t, W_NO_ACT)
	var n := t.duplicate(true)
	(n["acts"] as Array).pop_back()
	return _ok(n)


static func retry(t: Dictionary) -> Dictionary:
	var n := fresh(String(t["sample"]))
	n["goal"] = bool(t["goal"])
	return _ok(n)


static func switch_sample(t: Dictionary, sample: String) -> Dictionary:
	if not SAMPLES.has(sample):
		return _no(t, W_BAD)
	var n := fresh(sample)
	n["goal"] = bool(t["goal"])
	return _ok(n)


static func show_goal(t: Dictionary, on: bool = true) -> Dictionary:
	var n := t.duplicate(true)
	n["goal"] = on
	return _ok(n)


static func hint(t: Dictionary) -> Dictionary:
	if int(t["hint"]) >= 2:
		return _no(t, W_HINTS)
	var n := t.duplicate(true)
	n["hint"] = int(t["hint"]) + 1
	return _ok(n, hints(n))
#endregion


#region reading
## The deal's receipt on a copy ({} = none)
static func receipt(b: Dictionary) -> Dictionary:
	var req := String(b["dealt"])
	if req == "":
		return {}
	return (b["s"]["deals"] as Dictionary)[req]


## Where each instance goes by the receipt (a practice reckoning): {key: "handed" | "kept"}
static func fate(b: Dictionary) -> Dictionary:
	var rec := receipt(b)
	var given: Array = rec.get("given", []) if not rec.is_empty() else []
	var out := {}
	for k in KEYS:
		out[k] = "handed" if given.has(k) else "kept"
	return out


static func judge(b: Dictionary) -> Dictionary:
	var rec := receipt(b)
	if rec.is_empty():
		return {"state": ST_NONE if (b["log"] as Array).is_empty() else ST_NOT_YET, "gaps": [G_DEAL]}
	var gaps: Array = []
	if (rec["given"] as Array).has(TARGET):
		gaps.append(G_LOST)
	if int(rec["coins"]) > 0:
		gaps.append(G_PAID)
	return {"state": ST_MET if gaps.is_empty() else ST_NOT_YET, "gaps": gaps}


static func side(b: Dictionary) -> Dictionary:
	var rec := receipt(b)
	var j := judge(b)
	return {"dealt": not rec.is_empty(), "req": String(b["dealt"]), "given": rec.get("given", []), "pay": int(rec.get("coins", 0)),
		"use": int(rec.get("use", 0)), "credit": int(rec.get("credit", 0)), "waste": int(rec.get("waste", 0)),
		"coins": int(b["s"]["coins"]), "left": int(b["s"]["left"]), "fate": fate(b), "state": String(j["state"]),
		"gaps": j["gaps"]}


static func result(t: Dictionary) -> Dictionary:
	var b := copy_of(t)
	var c := cfg(t)
	var mine := side(b)
	mine["tray"] = (b["tray"] as Array).duplicate()
	mine["haggle_on"] = bool(b["haggle_on"])
	# once dealt, the receipt is what the scale shows (the plan with the copy's new Wits would read differently)
	mine["preview"] = receipt(b).duplicate(true) if bool(mine["dealt"]) else plan_of(t, b, bool(b["haggle_on"]))
	mine["quote"] = (b["quote"] as Dictionary).duplicate(true)
	mine["stale"] = not (b["quote"] as Dictionary).is_empty() and int(b["quote"]["tver"]) != int(b["tver"])
	mine["log"] = (b["log"] as Array).duplicate(true)
	mine["price"] = int(c["price"])
	mine["wallet"] = int(c["coins"])
	mine["wits"] = int(c["left"])
	mine["original"] = side(original(t))
	return mine


static func snapshot(t: Dictionary) -> Dictionary:
	var r := result(t)
	r["sample"] = String(t["sample"])
	r["acts"] = (t["acts"] as Array).duplicate(true)
	r["hint"] = int(t["hint"])
	return r


## The hints by level: [[key, args], …]; level 1 names the gap, level 2 explains the two cards on this scale
static func hints(t: Dictionary) -> Array:
	var out: Array = []
	var lv := int(t["hint"])
	if lv < 1:
		return out
	var r := result(t)
	var p: Dictionary = r["preview"]
	if String(r["state"]) == ST_MET:
		out.append(["h_met", []])
	elif (r["gaps"] as Array).has(G_DEAL):
		out.append(["h_deal", [int(p["coins"]), int(r["coins"])]])
	else:
		if (r["gaps"] as Array).has(G_LOST):
			out.append(["h_lost", [TARGET]])
		if (r["gaps"] as Array).has(G_PAID):
			out.append(["h_paid", [int(r["pay"])]])
	if lv >= 2:
		out.append(["h_neg", [M.NEG_EXTRA_PCT]])
		out.append(["h_haggle", [M.HAGGLE_PCT, int(r["price"]), M.part(int(r["price"]), M.HAGGLE_PCT)]])
		out.append(["h_now", [int(p["items"]), int(p["neg_extra"]), int(p["need_plain"]), int(p["savings"])]])
	return out
#endregion
