## P07-T38: a free practice "lend soil to the cabbage and still keep the black bean" for the gardener (practice only).
##
## Everything runs on [code]P07GardenerSeedPractice.open(["06S3"])[/code] (L2-11): [code]buy[/code] at m1 opens a deal,
## [code]soil_look[/code] previews the borrowed soil (nothing changes), [code]soil[/code] puts it on a piece of the open
## deal, [code]search[/code] reads a point, [code]pouch / piece_rows[/code] say what counts and why. The goal: after two
## deals (a black bean, then a cabbage) both kinds count and the pouch gives 6 shield. The verdict crosses the real
## deals (what was bought, where, for how much), the soil's target uid, whether it is still held, its source and the
## kinds that count. The original is the same premise (n2 searched by hand or not) with the soil kept on the black bean.
##
## Every op takes a trial (a Dictionary) and returns {ok, why, trial, res}; a refusal keeps the trial as it was. The
## trial keeps its acts and replays them on a fresh copy. A soil carries its own id ("g<gen>c<n>"): the same id again
## returns the first answer and changes nothing; an id of an earlier copy (a retry, a plan switch, a step back) is
## refused.
class_name P07TrialSoil
extends RefCounted

const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const PT := preload("res://core/run/faith/p07_gardener_seed_points.gd")

const GOAL := 6
const S3 := "06S3"
const SHOP := "m1"
const WILD := "n2"
const BEAN := "black_bean"
const CABBAGE := "cabbage"
const ORE := "iron_ore"

## Plans: the cards held
const PL_CARD := "card"     # 06S3
const PL_NONE := "none"     # no card (the borrowed soil is refused)
const PLANS: Array[String] = [PL_CARD, PL_NONE]
const CARDS := {PL_CARD: [S3], PL_NONE: []}

## Refusals of the trial itself (the rules' own reasons pass through)
const W_OK := ""
const W_BAD := "bad"
const W_NO_ACT := "no_act"
const W_HINTS := "hints"
const W_NO_DEAL := "no_deal"    # keep: no deal is open
const W_REPLAY := "replay"      # the same soil again: the first answer
const W_OLD := "old_confirm"    # a soil of an earlier copy
const W_NONE := "no_confirm"    # nothing confirmed yet

## Verdict
const ST_NONE := "none"         # the two deals are not done yet
const ST_MET := "met"
const ST_NOT_YET := "not_yet"
const G_DEALS := "deals"        # a black bean and then a cabbage were not both bought at m1
const G_BEAN := "bean"          # the black bean does not count
const G_CABBAGE := "cabbage"    # the cabbage does not count
const G_SHIELD := "shield"      # short of 6


#region running
## A fresh copy: the plan's cards, nothing done
static func base(plan: String) -> P07GardenerSeedPractice:
	return P.open(CARDS.get(plan, CARDS[PL_CARD]))


## Run [param acts] on a fresh copy: {p, rows [{seq, kind, ...}], done {cid: seq}, last, deals [{uids, ids, cost}]}
static func run(plan: String, acts: Array) -> Dictionary:
	var p := base(plan)
	var rows: Array = []
	var done := {}
	var last := ""
	var deals: Array = []
	for a in acts:
		var out := apply(p, a, rows.size())
		if String(out["why"]) != W_OK:
			continue
		var row: Dictionary = out["row"]
		match String(a[0]):
			"soil":
				done[String(a[2])] = rows.size() + 1
				last = String(a[2])
				if not deals.is_empty():
					(deals[deals.size() - 1] as Dictionary)["soil"] = int(a[1])
			"buy":
				deals.append({"uids": (row["uids"] as Array).duplicate(), "ids": (a[1] as Array).duplicate(),
					"cost": int(row["cost"]), "at": SHOP, "soil": 0})
		rows.append(row)
	return {"p": p, "rows": rows, "done": done, "last": last, "deals": deals}


## One act on [param p]: ["buy", ids] / ["soil", uid, cid] / ["search", key] / ["go", key] / ["keep"] /
## ["drop" | "pick" | "sell", uid] / ["end"]. Returns {why, row?}
static func apply(p: P07GardenerSeedPractice, a: Array, seq: int) -> Dictionary:
	var before := p.pouch()
	var gold := p.gold()
	var why := R.X_NOT_HERE
	var row := {"seq": seq + 1, "kind": String(a[0])}
	match String(a[0]):
		"buy":
			why = p.buy(SHOP, a[1])
			if why == R.X_OK:
				row["uids"] = (p.event()["uids"] as Array).duplicate()
				row["ids"] = (a[1] as Array).duplicate()
				row["cost"] = gold - p.gold()
		"soil":
			var look := p.soil_look(int(a[1]))
			why = p.soil(int(a[1]))
			if why == R.X_OK:
				row["uid"] = int(a[1])
				row["id"] = String(p.piece(int(a[1]))["id"])
				row["lapse"] = int(look["lapse"])
				row["cid"] = String(a[2])
		"search":
			why = p.search(String(a[1]))
			row["at"] = String(a[1])
		"go":
			why = p.go(String(a[1]))
			row["at"] = String(a[1])
		"keep":
			why = p.go(p.here()) if not p.event().is_empty() else W_NO_DEAL
		"drop":
			why = p.drop(int(a[1]))
		"pick":
			why = p.pick(int(a[1]))
		"sell":
			why = p.sell(int(a[1]))
		"end":
			why = p.end_chapter()
	if why != R.X_OK:
		return {"why": why}
	if a.size() > 1 and (String(a[0]) in ["drop", "pick", "sell"]):
		row["uid"] = int(a[1])
		row["id"] = String(p.piece(int(a[1]))["id"])
	var d := R.diff(before, p.pouch())
	row["gain"] = d["gain"]
	row["lose"] = d["lose"]
	row["from"] = int(d["shield_from"])
	row["to"] = int(d["shield_to"])
	row["gold"] = p.gold()
	row["ch"] = p.chapter()
	return {"why": W_OK, "row": row}
#endregion


#region ops
static func fresh(plan := PL_CARD, gen := 1) -> Dictionary:
	return {"plan": plan if PLANS.has(plan) else PL_CARD, "acts": [], "sel": 0, "n": 0, "gen": gen, "hint": 0,
		"goal": false}


static func _ok(t: Dictionary, res: Variant = null) -> Dictionary:
	return {"ok": true, "why": W_OK, "trial": t, "res": res}


static func _no(t: Dictionary, why: String, res: Variant = null) -> Dictionary:
	return {"ok": false, "why": why, "trial": t, "res": res}


static func now(t: Dictionary) -> Dictionary:
	return run(String(t["plan"]), t["acts"])


## Choose a piece (one at a time; the same one again clears it)
static func select(t: Dictionary, uid: int) -> Dictionary:
	var p: P07GardenerSeedPractice = now(t)["p"]
	if p.piece(uid).is_empty():
		return _no(t, W_BAD)
	var n := t.duplicate(true)
	n["sel"] = 0 if int(t["sel"]) == uid else uid
	return _ok(n)


## Clear the choice: nothing is spent, the target stays
static func cancel(t: Dictionary) -> Dictionary:
	var n := t.duplicate(true)
	n["sel"] = 0
	return _ok(n)


## What the soil on the chosen piece would do (soil_look: nothing changes). {why, lapse (the old target that stops
## being the soil's), lapse_id, lose (kinds that stop counting), gain, from, to, gold} or {} with nothing chosen
static func preview(t: Dictionary) -> Dictionary:
	var uid := int(t["sel"])
	if uid <= 0:
		return {}
	var p: P07GardenerSeedPractice = now(t)["p"]
	return look_of(p, uid)


static func look_of(p: P07GardenerSeedPractice, uid: int) -> Dictionary:
	var look := p.soil_look(uid)
	var lapse := int(look["lapse"])
	var d: Dictionary = look["diff"]
	return {"why": String(look["why"]), "uid": uid, "id": String(p.piece(uid).get("id", "")), "lapse": lapse,
		"lapse_id": String(p.piece(lapse).get("id", "")) if lapse > 0 else "", "lose": d["lose"], "gain": d["gain"],
		"from": int(d["shield_from"]), "to": int(d["shield_to"]), "gold": p.gold()}


static func buy(t: Dictionary, ids: Array) -> Dictionary:
	return _act(t, ["buy", ids.duplicate()])


## The soil on the chosen piece (or [param uid])
static func soil(t: Dictionary, uid: int = 0) -> Dictionary:
	var u := uid if uid > 0 else int(t["sel"])
	return _act(t, ["soil", u, "g%dc%d" % [int(t["gen"]), int(t["n"]) + 1]])


## Send soil [param cid] again (a repeated or stale callback); empty = the last one of this copy
static func resend(t: Dictionary, cid := "") -> Dictionary:
	var out := now(t)
	var id := cid if cid != "" else String(out["last"])
	if id == "":
		return _no(t, W_NONE)
	if not id.begins_with("g%dc" % int(t["gen"])):
		return _no(t, W_OLD)     # sent before a step back / a fresh start: stale even if that soil still stands
	if (out["done"] as Dictionary).has(id):
		return _no(t, W_REPLAY, (out["rows"] as Array)[int(out["done"][id]) - 1])
	return _no(t, W_NONE)


## Keep the deal as it is (no soil on it): the deal closes
static func keep(t: Dictionary) -> Dictionary:
	return _act(t, ["keep"])


static func search(t: Dictionary, key: String = WILD) -> Dictionary:
	return _act(t, ["search", key])


static func go(t: Dictionary, key: String) -> Dictionary:
	return _act(t, ["go", key])


static func drop(t: Dictionary, uid: int = 0) -> Dictionary:
	return _act(t, ["drop", uid if uid > 0 else int(t["sel"])])


static func pick(t: Dictionary, uid: int = 0) -> Dictionary:
	return _act(t, ["pick", uid if uid > 0 else int(t["sel"])])


static func sell(t: Dictionary, uid: int = 0) -> Dictionary:
	return _act(t, ["sell", uid if uid > 0 else int(t["sel"])])


static func end_chapter(t: Dictionary) -> Dictionary:
	return _act(t, ["end"])


static func _act(t: Dictionary, a: Array) -> Dictionary:
	var before := now(t)
	var out := apply(before["p"], a, (before["rows"] as Array).size())
	if String(out["why"]) != W_OK:
		return _no(t, String(out["why"]))
	var n := t.duplicate(true)
	(n["acts"] as Array).append(a.duplicate(true))
	if String(a[0]) == "soil":
		n["n"] = int(n["n"]) + 1
	n["sel"] = 0
	return _ok(n, out["row"])


static func undo(t: Dictionary) -> Dictionary:
	if (t["acts"] as Array).is_empty():
		return _no(t, W_NO_ACT)
	var n := t.duplicate(true)
	(n["acts"] as Array).pop_back()
	n["sel"] = 0
	n["gen"] = int(t["gen"]) + 1     # a soil sent before the step back is stale
	return _ok(n)


static func _again(t: Dictionary, plan: String) -> Dictionary:
	var n := fresh(plan, int(t["gen"]) + 1)
	n["goal"] = bool(t["goal"])
	return n


static func retry(t: Dictionary) -> Dictionary:
	return _ok(_again(t, String(t["plan"])))


static func switch_plan(t: Dictionary, plan: String) -> Dictionary:
	if not PLANS.has(plan):
		return _no(t, W_BAD)
	return _ok(_again(t, plan))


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
## Each piece: {uid, id, src, ch, held, gone, ground, counts, why, kind, target (the soil's), deal (of the open deal),
## chosen}
static func pieces(p: P07GardenerSeedPractice, sel: int) -> Array:
	var tgt := target_of(p)
	var open: Array = p.event().get("uids", []) if String(p.event().get("kind", "")) == "deal" else []
	var out: Array = []
	for r in p.piece_rows():
		var row: Dictionary = (r as Dictionary).duplicate()
		row["target"] = int(row["uid"]) == int(tgt.get("uid", 0))
		row["deal"] = open.has(int(row["uid"]))
		row["chosen"] = int(row["uid"]) == sel
		out.append(row)
	return out


## The soil's target as the record has it: {uid, ch, id, held, src, counts (by the soil), live (this chapter)} or {}
static func target_of(p: P07GardenerSeedPractice) -> Dictionary:
	var s3: Dictionary = p.record.get("s3", {})
	var uid := int(s3.get("uid", 0))
	if uid <= 0:
		return {}
	var pc := p.piece(uid)
	var bag := p.pouch()
	return {"uid": uid, "ch": int(s3.get("ch", 0)), "id": String(pc.get("id", "")), "held": bool(pc.get("held", false)),
		"src": String(pc.get("src", "")), "live": int(s3.get("ch", 0)) == p.chapter(),
		"counts": R.reason_of(bag, uid) == R.R_S3, "gone": String(pc.get("gone", ""))}


static func kind_ids(bag: Dictionary) -> Array:
	var out: Array = []
	for row in bag["rows"]:
		out.append(String(row["id"]))
	return out


## The verdict: the two deals (a black bean, then a cabbage, both at m1), then the kinds that count
static func judge(p: P07GardenerSeedPractice, deals: Array) -> Dictionary:
	var bag := p.pouch()
	var ids := kind_ids(bag)
	var two := deals_ok(deals)
	var gaps: Array = []
	if not two:
		gaps.append(G_DEALS)
	if not ids.has(BEAN):
		gaps.append(G_BEAN)
	if not ids.has(CABBAGE):
		gaps.append(G_CABBAGE)
	if int(bag["shield"]) < GOAL:
		gaps.append(G_SHIELD)
	var state := ST_NONE if not two else (ST_MET if gaps.is_empty() else ST_NOT_YET)
	return {"state": state, "gaps": gaps, "shield": int(bag["shield"]), "ids": ids, "short": maxi(0, GOAL - int(bag["shield"]))}


## Two deals at m1: the first has a black bean, a later one a cabbage
static func deals_ok(deals: Array) -> bool:
	var bean := -1
	for i in deals.size():
		var d: Dictionary = deals[i]
		if bean < 0 and (d["ids"] as Array).has(BEAN):
			bean = i
		elif bean >= 0 and (d["ids"] as Array).has(CABBAGE):
			return true
	return false


static var _orig: Dictionary = {}


## The original on the same premise ([param wild] = n2 searched by hand between the deals): the black bean bought and
## given the soil, then a cabbage bought and the soil kept where it was
static func original(wild: bool) -> Dictionary:
	var key := str(wild)
	if not _orig.has(key):
		var out := run(PL_CARD, route(wild, false))
		var bag: Dictionary = (out["p"] as P07GardenerSeedPractice).pouch()
		_orig[key] = {"shield": int(bag["shield"]), "ids": kind_ids(bag), "gold": (out["p"] as P07GardenerSeedPractice).gold()}
	return (_orig[key] as Dictionary).duplicate(true)


## Was n2 searched in this copy
static func wild_of(p: P07GardenerSeedPractice) -> bool:
	return (p.record.get("searched", []) as Array).has(WILD) or _searched_before(p)


static func _searched_before(p: P07GardenerSeedPractice) -> bool:
	for pc in p.pieces():
		if String(pc["at"]) == WILD:
			return true
	return false


static func result(t: Dictionary) -> Dictionary:
	var out := now(t)
	var p: P07GardenerSeedPractice = out["p"]
	var j := judge(p, out["deals"])
	var ev := p.event()
	return {"gold": p.gold(), "spent": int(p.record["gold0"]) - p.gold(), "chapter": p.chapter(), "here": p.here(),
		"deals": out["deals"], "deal_open": String(ev.get("kind", "")) == "deal",
		"deal_used": bool(ev.get("used", false)), "target": target_of(p), "pieces": pieces(p, int(t["sel"])),
		"shield": j["shield"], "ids": j["ids"], "state": j["state"], "gaps": j["gaps"], "short": j["short"],
		"orig": original(wild_of(p)), "wild": wild_of(p), "rows": out["rows"], "preview": preview(t),
		"held": p.held()}


## The acts of the card's route: the black bean bought and soiled, n2 by hand or not, the cabbage bought, then the soil
## kept ([param move] false) or moved to the cabbage. Uids: the black bean bought is 4; n2 gives 5..7
static func route(wild: bool, move: bool) -> Array:
	var a: Array = [["buy", [BEAN]], ["soil", 4, "g1c1"]]
	if wild:
		a.append(["search", WILD])
	a.append(["buy", [CABBAGE]])
	if move:
		a.append(["soil", 8 if wild else 5, "g1c2"])
	else:
		a.append(["keep"])
	return a


## The four cells of the card's table: {key, wild, move, shield, ids, state, target, bean_held, gold}
static func table() -> Array:
	var out: Array = []
	for move in [false, true]:
		for wild in [false, true]:
			var r := run(PL_CARD, route(wild, move))
			var p: P07GardenerSeedPractice = r["p"]
			var j := judge(p, r["deals"])
			var bean_held := false
			for pc in p.pieces():
				if String(pc["id"]) == BEAN and String(pc["src"]) == R.SRC_SHOP and bool(pc["held"]):
					bean_held = true
			out.append({"key": ("move" if move else "keep") + ("_wild" if wild else ""), "wild": wild, "move": move,
				"shield": j["shield"], "ids": j["ids"], "state": j["state"], "target": target_of(p),
				"bean_held": bean_held, "gold": p.gold()})
	return out


## The uid of a piece "id@src" (the first one held; 0 = none)
static func uid_of(t: Dictionary, tag: String) -> int:
	var bits := tag.split("@")
	var p: P07GardenerSeedPractice = now(t)["p"]
	for pc in p.pieces():
		if String(pc["id"]) == bits[0] and (bits.size() < 2 or String(pc["src"]) == bits[1]):
			return int(pc["uid"])
	return 0


## The hints shown so far: level 1 = what is missing ([key, ...]); level 2 = the sources that can make a kind count
static func hints(t: Dictionary) -> Array:
	var out: Array = []
	var r := result(t)
	if int(t["hint"]) >= 1:
		if r["gaps"].is_empty():
			out.append(["h_met"])
		else:
			for g in r["gaps"]:
				out.append(["h_" + String(g), int(r["short"])])
	if int(t["hint"]) >= 2:
		out.append(["h_src_soil"])
		out.append(["h_src_wild"])
		out.append(["h_src_one"])
	return out
#endregion
