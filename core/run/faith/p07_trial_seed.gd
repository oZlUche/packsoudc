## P07-T13: a free practice "eat two, keep three" for the gardener (practice only).
##
## The trial copies a fixed start: the L2-11 practice ([P07GardenerSeedPractice]) with its own starting pieces (a black
## bean and a honey pomelo brought along, a mountain pear given), only 06P2 「留籽」 held (or no card, to compare), and
## the natural point n4 searched once: a big pumpkin, a red berry cluster and a mountain pear found by hand. Three kinds
## count, so the next fight's temporary shield is 9. The rules, sources, piece ids, the eating refusals and the fight
## are the real L2-11 ones; the trial only keeps the player's acts and replays them on a fresh copy, so an undo, a
## retry, a card switch or a reopen is the same replay.
##
## Every op takes a trial (a Dictionary) and returns {ok, why, trial, res}; a refusal keeps the trial as it was (no
## piece, count or seed is spent). Picking a piece only previews; [method confirm] eats it with the real eat(uid).
## The verdict reads the replay: two different crop kinds really eaten while they counted (found by hand this chapter),
## two seeds kept by 06P2 this chapter, the big pumpkin still carried and counting, and the next fight's real shield
## at least 9. Never the names pressed: a gift pear of the same name is another piece.
class_name P07TrialSeed
extends RefCounted

const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const E := preload("res://core/run/faith/p07_gardener_seed_effect.gd")

const CARD := "06P2"
const POINT := "n4"
const PUMPKIN := "big_pumpkin"
const SHIELD := 9
const SEEDS := 2
## The boundary keys: search another natural point of this chapter, or end the chapter
const MORE: Array[String] = ["n3", "n2"]

#region refusals ("" = done)
const W_OK := ""
const W_NO_PICK := "no_pick"         # nothing picked to eat
const W_NO_ACT := "no_act"           # nothing to undo
const W_HINTS := "hints"             # both hints shown
const W_NOT_MORE := "not_more"       # not one of the boundary points
#endregion

#region gaps
const G_TWO := "two"                 # fewer than two kinds eaten while they counted
const G_SEEDS := "seeds"             # fewer than two seeds kept
const G_PUMPKIN := "pumpkin"         # the big pumpkin is not carried / not counting
const G_SHIELD := "shield"           # the next fight's shield is below 9
const ST_MET := "met"
const ST_NOT_YET := "not_yet"
const ST_NONE := "none"              # nothing eaten yet
#endregion


#region the trial
static func fresh(card := true) -> Dictionary:
	return {"card": card, "acts": [], "pick": 0, "hint": 0, "goal": false}


## The practice copy before any act ([param card] = 06P2 held)
static func base_copy(card: bool) -> P07GardenerSeedPractice:
	var p := P.open([CARD] if card else [])
	p.search(POINT)
	return p


## Replays [param acts] on a fresh copy
static func run(card: bool, acts: Array) -> P07GardenerSeedPractice:
	var p := base_copy(card)
	for a in acts:
		p.replay(a)
	return p


static func copy_of(t: Dictionary) -> P07GardenerSeedPractice:
	return run(bool(t["card"]), t["acts"])


static func _ok(t: Dictionary, res: Variant = null) -> Dictionary:
	return {"ok": true, "why": W_OK, "trial": t, "res": res}


static func _no(t: Dictionary, why: String) -> Dictionary:
	return {"ok": false, "why": why, "trial": t, "res": null}


## Try [param a] on a copy: the real reason, or the trial with it added (the pick cleared)
static func _try(t: Dictionary, a: Array) -> Dictionary:
	var why := copy_of(t).replay(a)
	if why != R.X_OK:
		return _no(t, why)
	var n := t.duplicate(true)
	(n["acts"] as Array).append(a)
	n["pick"] = 0
	return _ok(n, result(n))


## Pick a piece to eat: only a preview ({why, uid, id, src, counted, from, to, kept_before, kept_after}); nothing changes
static func pick(t: Dictionary, uid: int) -> Dictionary:
	var n := t.duplicate(true)
	n["pick"] = uid
	return _ok(n, preview(n))


## Drop the pick (nothing was eaten)
static func cancel(t: Dictionary) -> Dictionary:
	if int(t.get("pick", 0)) == 0:
		return _no(t, W_NO_PICK)
	var n := t.duplicate(true)
	n["pick"] = 0
	return _ok(n)


## Eat the picked piece raw (the real eat)
static func confirm(t: Dictionary) -> Dictionary:
	if int(t.get("pick", 0)) == 0:
		return _no(t, W_NO_PICK)
	return _try(t, ["eat", int(t["pick"])])


## Eat [param uid] at once (the same as pick + confirm)
static func eat(t: Dictionary, uid: int) -> Dictionary:
	return _try(t, ["eat", uid])


## Boundary: search another natural point of this chapter
static func search(t: Dictionary, key: String) -> Dictionary:
	if not MORE.has(key):
		return _no(t, W_NOT_MORE)
	return _try(t, ["search", key])


## Boundary: end the chapter (nothing handed on)
static func end_chapter(t: Dictionary) -> Dictionary:
	return _try(t, ["end", 0])


## Hold 06P2 or not; the same acts are replayed (an act the other side refuses is simply refused there too)
static func switch_card(t: Dictionary) -> Dictionary:
	var n := t.duplicate(true)
	n["card"] = not bool(t["card"])
	return _ok(n, result(n))


static func undo(t: Dictionary) -> Dictionary:
	if (t["acts"] as Array).is_empty():
		return _no(t, W_NO_ACT)
	var n := t.duplicate(true)
	(n["acts"] as Array).pop_back()
	n["pick"] = 0
	return _ok(n, result(n))


## The same start again (the card, the goal and the hints read kept)
static func retry(t: Dictionary) -> Dictionary:
	var n := t.duplicate(true)
	n["acts"] = []
	n["pick"] = 0
	return _ok(n, result(n))


static func show_goal(t: Dictionary, on: bool = true) -> Dictionary:
	var n := t.duplicate(true)
	n["goal"] = on
	return _ok(n)


static func hint(t: Dictionary) -> Dictionary:
	if int(t.get("hint", 0)) >= 2:
		return _no(t, W_HINTS)
	var n := t.duplicate(true)
	n["hint"] = int(t.get("hint", 0)) + 1
	return _ok(n, hints(n))
#endregion


#region reading
## The next fight's temporary shield as the real fight gives it (on a throwaway copy): {plan, pool}
static func fight_shield(p: P07GardenerSeedPractice) -> Dictionary:
	var c := P07GardenerSeedPractice.round_trip(p)
	var f := c.fight()
	var pool := 0
	for l in (f["out"] as Dictionary).get("lines", []):
		if String(l.get("act", "")) == E.A_SHIELD_UP:
			pool = roundi(float(l.get("pool", 0)) / float(StatMath.ONE))    # the fight keeps it in fixed point
	return {"plan": int((f["plan"] as Dictionary).get("shield", 0)), "pool": pool}


## The seeds kept this chapter (06P2 history; only while the card is held do they count)
static func seeds(p: P07GardenerSeedPractice) -> Array:
	return R.kept(p.record, p.chapter()).duplicate() if p.holds(CARD) else []


## The pieces with their standing (L2-11's rows)
static func rows(p: P07GardenerSeedPractice) -> Array:
	return p.piece_rows()


## What eating [param uid] now would do, on a copy: {why, uid, id, src, ch, counted, from, to, seeds_before,
## seeds_after}
static func preview(t: Dictionary) -> Dictionary:
	var uid := int(t.get("pick", 0))
	var p := copy_of(t)
	var pc := p.piece(uid)
	var out := {"why": "", "uid": uid, "id": String(pc.get("id", "")), "src": String(pc.get("src", "")), "ch": int(pc.get("ch", 0)),
		"counted": R.counts(p.pouch(), uid), "from": p.shield_now(), "to": p.shield_now(), "seeds_before": seeds(p), "seeds_after": seeds(p)}
	var why := p.eat(uid)
	out["why"] = why
	if why == R.X_OK:
		out["to"] = p.shield_now()
		out["seeds_after"] = seeds(p)
	return out


## The eaten pieces, in order: [{uid, id, src, ch, counted, kept}] from the replay's log
static func eaten(p: P07GardenerSeedPractice) -> Array:
	var out: Array = []
	for l in p.record["log"]:
		if String(l.get("act", "")) == "eat":
			var pc := p.piece(int(l["uid"]))
			out.append({"uid": int(l["uid"]), "id": String(l["id"]), "src": String(pc.get("src", "")), "ch": int(pc.get("ch", 0)),
				"counted": bool(l["counted"]), "kept": bool(l["kept"]), "from": int(l["from"]), "to": int(l["to"])})
	return out


## The shield after each act, with and without the card, on the same acts: {plain: [9, ...], card: [9, ...]}
static func paths(t: Dictionary) -> Dictionary:
	var out := {}
	for side in [false, true]:
		var p := base_copy(side)
		var path: Array = [p.shield_now()]
		for a in t["acts"]:
			p.replay(a)
			path.append(p.shield_now())
		out["card" if side else "plain"] = path
	return out


## The verdict and everything shown beside it: {state, met, gaps, eaten, seeds, kinds [ids], shield, pool, pumpkin,
## paths, chapter}
static func result(t: Dictionary) -> Dictionary:
	var p := copy_of(t)
	var ate := eaten(p)
	var kinds_eaten := {}
	for e in ate:
		if bool(e["counted"]) and R.OWN_HAND.has(String(e["src"])) and int(e["ch"]) == p.chapter():
			kinds_eaten[String(e["id"])] = true
	var sd := seeds(p)
	var now := p.pouch()
	var kinds: Array = []
	for row in now["rows"]:
		kinds.append(String(row["id"]))
	var pumpkin := R.kind_counts(now, PUMPKIN) and _carried(p, PUMPKIN)
	var fs := fight_shield(p)
	var gaps: Array[String] = []
	if kinds_eaten.size() < SEEDS:
		gaps.append(G_TWO)
	if sd.size() < SEEDS:
		gaps.append(G_SEEDS)
	if not pumpkin:
		gaps.append(G_PUMPKIN)
	if int(fs["pool"]) < SHIELD:
		gaps.append(G_SHIELD)
	var state := ST_NONE if ate.is_empty() else (ST_MET if gaps.is_empty() else ST_NOT_YET)
	return {"state": state, "met": state == ST_MET, "gaps": gaps, "eaten": ate, "kinds_eaten": kinds_eaten.keys(), "seeds": sd,
		"kinds": kinds, "over": now["over"].duplicate(true), "shield": int(now["shield"]), "pool": int(fs["pool"]),
		"plan": int(fs["plan"]), "pumpkin": pumpkin, "paths": paths(t), "chapter": p.chapter()}


static func _carried(p: P07GardenerSeedPractice, id: String) -> bool:
	for pc in p.held_pieces():
		if String(pc["id"]) == id:
			return true
	return false


## What the screen shows: {card, chapter, rows (pieces), pick, preview, kinds, shield, seeds, searched, acts}
static func snapshot(t: Dictionary) -> Dictionary:
	var p := copy_of(t)
	var kinds: Array = []
	for row in p.pouch()["rows"]:
		kinds.append({"id": String(row["id"]), "why": String(row["why"]), "uids": (row["uids"] as Array).duplicate()})
	return {"card": bool(t["card"]), "chapter": p.chapter(), "rows": rows(p), "pick": int(t.get("pick", 0)),
		"preview": preview(t) if int(t.get("pick", 0)) > 0 else {}, "kinds": kinds, "shield": p.shield_now(), "seeds": seeds(p),
		"searched": (p.record["searched"] as Array).duplicate(), "acts": (t["acts"] as Array).size()}


## Two levels: [{key, args}]. 1: what is missing; 2: the two pears side by side and this chapter's order
static func hints(t: Dictionary, level: int = -1) -> Array:
	var lv := int(t.get("hint", 0)) if level < 0 else level
	var out: Array = []
	if lv <= 0:
		return out
	var r := result(t)
	if (r["gaps"] as Array).is_empty() and r["state"] == ST_MET:
		out.append({"key": "h_met", "args": []})
	for g in r["gaps"]:
		match String(g):
			G_TWO:
				out.append({"key": "h_two", "args": [(r["kinds_eaten"] as Array).size(), SEEDS]})
			G_SEEDS:
				out.append({"key": "h_seeds" if bool(t["card"]) else "h_no_card", "args": [(r["seeds"] as Array).size(), SEEDS]})
			G_PUMPKIN:
				out.append({"key": "h_pumpkin", "args": []})
			G_SHIELD:
				out.append({"key": "h_shield", "args": [int(r["pool"]), SHIELD]})
	if lv >= 2:
		var p := copy_of(t)
		for row in rows(p):
			if String(row["id"]) == "mountain_pear":
				out.append({"key": "h_pear", "args": [int(row["uid"]), String(row["src"]), int(row["ch"]), bool(row["held"]), String(row["gone"]),
					bool(row["counts"])]})
		out.append({"key": "h_order", "args": [seeds(p)]})
	return out
#endregion
