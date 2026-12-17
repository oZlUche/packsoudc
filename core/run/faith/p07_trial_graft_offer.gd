## P07-T39: a free practice "give up one fresh crop: how many kinds stay" for the gardener (practice only).
##
## Everything runs on [code]P07GardenerSeedPractice.open(["06S4"])[/code] (L2-11) with its own starting bag (a black
## bean and a honey pomelo brought along, a mountain pear given): [code]search[/code] opens a harvest at a natural point,
## [code]graft_look[/code] previews giving up one fresh find so that a carried piece counts (nothing changes),
## [code]graft[/code] does it, [code]pouch / shield_now / piece_rows[/code] say what counts and why. A1: after n2, the
## pear counts and the black bean kind still counts (the verdict crosses the sources, where each piece went, the count
## reasons and the shield, never the shield alone). A2: on to n1, the preview of giving up the only datura for the
## pomelo shows the piece given, the old target that stops counting and the new one apart; a smaller shield is a choice,
## not an error. The A1 verdict is read on the copy before n1.
##
## Every op takes a trial (a Dictionary) and returns {ok, why, trial, res}; a refusal keeps the trial as it was. The
## trial keeps its acts and replays them on a fresh copy. A graft carries its own id ("g<gen>c<n>"): the same id again
## returns the first answer and changes nothing; an id of an earlier copy (a retry, a step back) is refused.
class_name P07TrialGraftOffer
extends RefCounted

const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")

const GOAL := 6
const S4 := "06S4"
const WILD := "n2"
const NEXT := "n1"
const BEAN := "black_bean"
const PEAR := "mountain_pear"
const POMELO := "honey_pomelo"
const DATURA := "datura_flower"

## Refusals of the trial itself (the rules' own reasons pass through)
const W_OK := ""
const W_BAD := "bad"
const W_NO_ACT := "no_act"
const W_HINTS := "hints"
const W_TWO := "two_picks"      # a graft takes a piece to give and a target
const W_NO_EVENT := "no_harvest" # skip: no harvest is open
const W_REPLAY := "replay"      # the same graft again: the first answer
const W_OLD := "old_confirm"    # a graft of an earlier copy
const W_NONE := "no_confirm"    # nothing confirmed yet

## Verdict (A1, read before n1)
const ST_NONE := "none"         # n2 not searched yet
const ST_MET := "met"
const ST_NOT_YET := "not_yet"
const G_PEAR := "pear"          # the pear does not count
const G_BEAN := "bean"          # the black bean kind does not count
const G_COST := "cost"          # not exactly one fresh black bean given up (or the pear gone)
const G_SHIELD := "shield"      # short of 6


#region running
static func base() -> P07GardenerSeedPractice:
	return P.open([S4])


## Run [param acts] on a fresh copy: {p, rows, done {cid: seq}, last, a1 (the copy before n1, or null)}
static func run(acts: Array) -> Dictionary:
	var p := base()
	var rows: Array = []
	var done := {}
	var last := ""
	var a1: Variant = null
	for a in acts:
		if a1 == null and String(a[0]) == "search" and String(a[1]) == NEXT:
			a1 = P.from_dict(p.to_dict())
		var out := apply(p, a, rows.size())
		if String(out["why"]) != W_OK:
			continue
		if String(a[0]) == "graft":
			done[String(a[3])] = rows.size() + 1
			last = String(a[3])
		rows.append(out["row"])
	return {"p": p, "rows": rows, "done": done, "last": last, "a1": a1 if a1 != null else p}


## One act: ["search", key] / ["graft", give, uid, cid] / ["skip"] / ["go", key] / ["end"]. Returns {why, row?}
static func apply(p: P07GardenerSeedPractice, a: Array, seq: int) -> Dictionary:
	var before := p.pouch()
	var why := R.X_NOT_HERE
	var row := {"seq": seq + 1, "kind": String(a[0])}
	match String(a[0]):
		"search":
			why = p.search(String(a[1]))
			row["at"] = String(a[1])
			if why == R.X_OK:
				var ev := p.event()
				row["uids"] = (ev.get("uids", []) as Array).duplicate()
				row["harvest"] = not ev.is_empty()
		"graft":
			var look := p.graft_look(int(a[1]), int(a[2]))
			why = p.graft(int(a[1]), int(a[2]))
			if why == R.X_OK:
				row["give"] = int(a[1])
				row["give_id"] = String(p.piece(int(a[1]))["id"])
				row["uid"] = int(a[2])
				row["id"] = String(p.piece(int(a[2]))["id"])
				row["lapse"] = int(look["lapse"])
				row["cid"] = String(a[3])
		"skip":
			why = p.go(p.here()) if String(p.event().get("kind", "")) == "harvest" else W_NO_EVENT
		"go":
			why = p.go(String(a[1]))
			row["at"] = String(a[1])
		"end":
			why = p.end_chapter()
	if why != R.X_OK:
		return {"why": why}
	var d := R.diff(before, p.pouch())
	row["gain"] = d["gain"]
	row["lose"] = d["lose"]
	row["from"] = int(d["shield_from"])
	row["to"] = int(d["shield_to"])
	row["ch"] = p.chapter()
	return {"why": W_OK, "row": row}
#endregion


#region ops
static func fresh(gen := 1) -> Dictionary:
	return {"acts": [], "sel": [], "n": 0, "gen": gen, "hint": 0, "goal": false}


static func _ok(t: Dictionary, res: Variant = null) -> Dictionary:
	return {"ok": true, "why": W_OK, "trial": t, "res": res}


static func _no(t: Dictionary, why: String, res: Variant = null) -> Dictionary:
	return {"ok": false, "why": why, "trial": t, "res": res}


static func now(t: Dictionary) -> Dictionary:
	return run(t["acts"])


## Choose a piece: the first chosen is the one to give up, the second the target; the same one again unchooses it
static func select(t: Dictionary, uid: int) -> Dictionary:
	var p: P07GardenerSeedPractice = now(t)["p"]
	if p.piece(uid).is_empty():
		return _no(t, W_BAD)
	var n := t.duplicate(true)
	var s: Array = n["sel"]
	if s.has(uid):
		s.erase(uid)
	elif s.size() >= 2:
		return _no(t, W_TWO)
	else:
		s.append(uid)
	return _ok(n)


## Clear the choice: nothing is spent, the harvest stays open
static func cancel(t: Dictionary) -> Dictionary:
	var n := t.duplicate(true)
	n["sel"] = []
	return _ok(n)


## What giving up the chosen piece for the chosen target would do (graft_look: nothing changes): {why, give, give_id,
## uid, id, lapse (the old target that stops being one), lapse_id, lose, gain, from, to} or {} until two are chosen
static func preview(t: Dictionary) -> Dictionary:
	var s: Array = t["sel"]
	if s.size() != 2:
		return {}
	return look_of(now(t)["p"], int(s[0]), int(s[1]))


static func look_of(p: P07GardenerSeedPractice, give: int, uid: int) -> Dictionary:
	var look := p.graft_look(give, uid)
	var lapse := int(look["lapse"])
	var d: Dictionary = look["diff"]
	return {"why": String(look["why"]), "give": give, "give_id": String(p.piece(give).get("id", "")), "uid": uid,
		"id": String(p.piece(uid).get("id", "")), "lapse": lapse,
		"lapse_id": String(p.piece(lapse).get("id", "")) if lapse > 0 else "", "lose": d["lose"], "gain": d["gain"],
		"from": int(d["shield_from"]), "to": int(d["shield_to"])}


## Give up the chosen piece for the chosen target (or [param give] for [param uid])
static func graft(t: Dictionary, give: int = 0, uid: int = 0) -> Dictionary:
	var s: Array = t["sel"]
	var g := give
	var u := uid
	if g <= 0:
		if s.size() != 2:
			return _no(t, W_TWO)
		g = int(s[0])
		u = int(s[1])
	return _act(t, ["graft", g, u, "g%dc%d" % [int(t["gen"]), int(t["n"]) + 1]])


## Send graft [param cid] again (a repeated or stale callback); empty = the last one of this copy
static func resend(t: Dictionary, cid := "") -> Dictionary:
	var out := now(t)
	var id := cid if cid != "" else String(out["last"])
	if id == "":
		return _no(t, W_NONE)
	if not id.begins_with("g%dc" % int(t["gen"])):
		return _no(t, W_OLD)     # sent before a step back / a fresh start: stale even if that graft still stands
	if (out["done"] as Dictionary).has(id):
		return _no(t, W_REPLAY, (out["rows"] as Array)[int(out["done"][id]) - 1])
	return _no(t, W_NONE)


static func search(t: Dictionary, key: String) -> Dictionary:
	return _act(t, ["search", key])


## Leave the harvest without using the card
static func skip(t: Dictionary) -> Dictionary:
	return _act(t, ["skip"])


static func end_chapter(t: Dictionary) -> Dictionary:
	return _act(t, ["end"])


static func _act(t: Dictionary, a: Array) -> Dictionary:
	var before := now(t)
	var out := apply(before["p"], a, (before["rows"] as Array).size())
	if String(out["why"]) != W_OK:
		return _no(t, String(out["why"]))
	var n := t.duplicate(true)
	(n["acts"] as Array).append(a.duplicate(true))
	if String(a[0]) == "graft":
		n["n"] = int(n["n"]) + 1
	n["sel"] = []
	return _ok(n, out["row"])


static func undo(t: Dictionary) -> Dictionary:
	if (t["acts"] as Array).is_empty():
		return _no(t, W_NO_ACT)
	var n := t.duplicate(true)
	(n["acts"] as Array).pop_back()
	n["sel"] = []
	n["gen"] = int(t["gen"]) + 1     # a graft sent before the step back is stale
	return _ok(n)


static func retry(t: Dictionary) -> Dictionary:
	var n := fresh(int(t["gen"]) + 1)
	n["goal"] = bool(t["goal"])
	return _ok(n)


static func show_goal(t: Dictionary, on: bool = true) -> Dictionary:
	var n := t.duplicate(true)
	n["goal"] = on
	if not on:
		n["hint"] = 0
	return _ok(n)


static func hint(t: Dictionary) -> Dictionary:
	if int(t["hint"]) >= 2:
		return _no(t, W_HINTS)
	var n := t.duplicate(true)
	n["hint"] = int(t["hint"]) + 1
	return _ok(n, hints(n))
#endregion


#region reading
## The open harvest's finds ([] = none open)
static func harvest_of(p: P07GardenerSeedPractice) -> Array:
	var ev := p.event()
	return (ev.get("uids", []) as Array).duplicate() if String(ev.get("kind", "")) == "harvest" else []


## Each piece: {uid, id, src, ch, at, held, gone, counts, why, kind, fresh (of the open harvest), target (06S4's), give
## / aim (chosen to give / as the target)}
static func pieces(p: P07GardenerSeedPractice, sel: Array) -> Array:
	var tgt := int((p.record.get("s4", {}) as Dictionary).get("uid", 0))
	var open := harvest_of(p)
	var out: Array = []
	for r in p.piece_rows():
		var row: Dictionary = (r as Dictionary).duplicate()
		var u := int(row["uid"])
		row["fresh"] = open.has(u)
		row["target"] = u == tgt
		row["give"] = not sel.is_empty() and int(sel[0]) == u
		row["aim"] = sel.size() > 1 and int(sel[1]) == u
		out.append(row)
	return out


## 06S4's target as the record has it: {uid, ch, id, held, src, live, counts (by the graft), gave} or {}
static func target_of(p: P07GardenerSeedPractice) -> Dictionary:
	var s4: Dictionary = p.record.get("s4", {})
	var uid := int(s4.get("uid", 0))
	if uid <= 0:
		return {}
	var pc := p.piece(uid)
	return {"uid": uid, "ch": int(s4.get("ch", 0)), "id": String(pc.get("id", "")), "held": bool(pc.get("held", false)),
		"src": String(pc.get("src", "")), "live": int(s4.get("ch", 0)) == p.chapter(),
		"counts": R.reason_of(p.pouch(), uid) == R.R_S4, "gave": String(s4.get("gave", ""))}


static func kind_ids(bag: Dictionary) -> Array:
	var out: Array = []
	for row in bag["rows"]:
		out.append(String(row["id"]))
	return out


## The pieces given up (06S4's cost): [{uid, id, src, at}]
static func given(p: P07GardenerSeedPractice) -> Array:
	var out: Array = []
	for pc in p.pieces():
		if String(pc["gone"]) == "given":
			out.append({"uid": int(pc["uid"]), "id": String(pc["id"]), "src": String(pc["src"]), "at": String(pc["at"])})
	return out


## The A1 verdict on [param p] (the copy before n1): the pear counts by the graft and is still held, the black bean kind
## counts, exactly one fresh black bean of n2 was given up (two still held), 6 shield
static func judge(p: P07GardenerSeedPractice) -> Dictionary:
	var bag := p.pouch()
	var ids := kind_ids(bag)
	if not (p.record.get("searched", []) as Array).has(WILD) and p.chapter() == 1:
		return {"state": ST_NONE, "gaps": [], "shield": int(bag["shield"]), "ids": ids, "short": 0}
	var gaps: Array = []
	var tg := target_of(p)
	if not (String(tg.get("id", "")) == PEAR and bool(tg.get("held", false)) and bool(tg.get("counts", false))):
		gaps.append(G_PEAR)
	if not ids.has(BEAN):
		gaps.append(G_BEAN)
	var gv := given(p)
	var fresh_left := 0
	for pc in p.pieces():
		if String(pc["id"]) == BEAN and String(pc["at"]) == WILD and bool(pc["held"]):
			fresh_left += 1
	var cost_ok := gv.size() == 1 and String(gv[0]["id"]) == BEAN and String(gv[0]["at"]) == WILD and fresh_left == 2
	if not cost_ok and not gaps.has(G_PEAR):
		gaps.append(G_COST)
	if int(bag["shield"]) < GOAL:
		gaps.append(G_SHIELD)
	return {"state": ST_MET if gaps.is_empty() else ST_NOT_YET, "gaps": gaps, "shield": int(bag["shield"]), "ids": ids,
		"short": maxi(0, GOAL - int(bag["shield"])), "fresh_left": fresh_left, "given": gv}


## The same premise without any graft: the same searches, the card held and never used
static func original(searches: Array) -> Dictionary:
	var p := base()
	for k in searches:
		p.search(String(k))
	var bag := p.pouch()
	return {"shield": int(bag["shield"]), "ids": kind_ids(bag)}


static func searched(acts: Array) -> Array:
	var out: Array = []
	for a in acts:
		if String(a[0]) == "search":
			out.append(String(a[1]))
	return out


static func result(t: Dictionary) -> Dictionary:
	var out := now(t)
	var p: P07GardenerSeedPractice = out["p"]
	var a1: P07GardenerSeedPractice = out["a1"]
	var j := judge(a1)
	var bag := p.pouch()
	var stage := 2 if (p.record.get("searched", []) as Array).has(NEXT) or a1 != p else 1
	return {"chapter": p.chapter(), "here": p.here(), "stage": stage, "harvest": harvest_of(p),
		"harvest_used": bool(p.event().get("used", false)), "target": target_of(p), "pieces": pieces(p, t["sel"]),
		"given": given(p), "shield": int(bag["shield"]), "ids": kind_ids(bag), "state": j["state"], "gaps": j["gaps"],
		"short": j["short"], "a1_shield": j["shield"], "orig": original(searched(t["acts"])), "rows": out["rows"],
		"preview": preview(t), "held": p.held()}


## The acts of a route. [param use]: "none" / "use" (a fresh black bean for the pear) / "own" (the brought black bean
## as the cost) / "same" (a fresh black bean for the brought one); [param next] goes on to n1; [param swap] then gives up
## the datura for the pomelo. Uids: own black bean 1, pomelo 2, pear 3; n2 gives 4..6; n1 gives 7..9
static func route(use: String, next := false, swap := false) -> Array:
	var a: Array = [["search", WILD]]
	match use:
		"use":
			a.append(["graft", 4, 3, "g1c1"])
		"own":
			a.append(["graft", 1, 3, "g1c1"])
		"same":
			a.append(["graft", 4, 1, "g1c1"])
	if next:
		a.append(["search", NEXT])
		if swap:
			a.append(["graft", 8, 2, "g1c2"])
	return a


## The card's A1 rows: {key, why (the graft's refusal or ""), shield, ids, given, fresh_left, state, chance (06S4 still
## usable on the harvest)}
static func table() -> Array:
	var out: Array = []
	for use in ["none", "use", "own", "same"]:
		var acts := route(use)
		var t := fresh()
		var why := ""
		for a in acts:
			var r := _act(t, a)
			if not bool(r["ok"]):
				why = String(r["why"])
			t = r["trial"]
		var res := result(t)
		var p: P07GardenerSeedPractice = now(t)["p"]
		var j := judge(p)
		out.append({"key": use, "why": why, "shield": int(res["shield"]), "ids": res["ids"], "given": res["given"],
			"fresh_left": int(j.get("fresh_left", 0)), "state": String(j["state"]),
			"chance": not bool(p.event().get("used", true)) and not harvest_of(p).is_empty()})
	return out


## The uid of a piece "id@src" or "id@src@at" (the first one; 0 = none)
static func uid_of(t: Dictionary, tag: String) -> int:
	var bits := tag.split("@")
	var p: P07GardenerSeedPractice = now(t)["p"]
	for pc in p.pieces():
		if String(pc["id"]) == bits[0] and (bits.size() < 2 or String(pc["src"]) == bits[1]) and (bits.size() < 3 or String(pc["at"]) == bits[2]):
			return int(pc["uid"])
	return 0


## The hints shown so far: level 1 = which kind is missing ([key, short]); level 2 = what can be given up
static func hints(t: Dictionary) -> Array:
	var out: Array = []
	var r := result(t)
	if int(t["hint"]) >= 1:
		if String(r["state"]) == ST_NONE:
			out.append(["h_first", 0])
		elif (r["gaps"] as Array).is_empty():
			out.append(["h_met", 0])
		else:
			for g in r["gaps"]:
				out.append(["h_" + String(g), int(r["short"])])
	if int(t["hint"]) >= 2:
		out.append(["h_give", 0])
		out.append(["h_aim", 0])
	return out
#endregion
