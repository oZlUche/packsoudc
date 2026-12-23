## P07-L2-12: the appraiser's one appraisal of a trip (A2), as pure rules on practice records.
## Practice only: no real run, item, price or processing count is read for writing or changed.
##
## The base ability (character values, 鉴宝师): with the mirror in the trunk, once a trip, one qualified piece that fits
## in the trunk gets one alternative for one of its slots, drawn by the original legal weights without the original
## affix; keep or take it; seeing the candidate spends the appraisal. Only natural, unprocessed pieces and slots that
## are not fixed; no candidate, no charge. Taking one adds no slot, keeps the processing history and counts as one
## refresh.
##
## Weights are the game's own ([method ItemAffixes.roll]): a category by its weight among the categories that still
## have an option, then evenly within it. So an option's own weight is its category's weight over the number of options
## in it. 08S1 multiplies one category's weight before the draw; 08S2 draws two different options without putting the
## first back; 08S3, right after a refusal, gives up every first result and draws one on another qualified piece by
## the original weights, with no way back and no other card on it.
##
## The draw uses its own random stream, seeded by the trip, the piece, the slot and the round: the same choices give
## the same result, and a shown result is kept in the record, so reading a save back shows it again.
##
## The record's "appraise": {state, used, ch, round, first {uid, slot, orig, s1, s2, drawn [{id, value}]}, second {...}
## or {}, gave_up [{id, value}], took {uid, slot, from, to} or {}}.
class_name P07AppraiserCheckAppraise
extends RefCounted

const R := preload("res://core/run/faith/p07_appraiser_check.gd")

## The trunk is 3 x 2 and the mirror takes one cell of it (character values: 鉴宝师的皮箱 3×2, 鉴定镜 1/1)
const TRUNK := Vector2i(3, 2)
const MIRROR_CELLS := 1

#region states
const ST_IDLE := ""            # not used this trip
const ST_SHOWN := "shown"      # results shown: keep the original or take one
const ST_REFUSED := "refused"  # refused with 08S3 held: another piece may be looked at, or not
const ST_DONE := "done"
#endregion

#region refusals
const X_TRUNK := "trunk"              # does not fit in the trunk beside the mirror
const X_USED := "used"                # this trip's appraisal is spent
const X_PENDING := "pending"          # a result waits for keep or take
const X_S1_CAT := "s1_cat"            # 08S1: no legal option of that category at the slot
const X_S2_FEW := "s2_few"            # 08S2: fewer than two legal options
const X_NOT_SHOWN := "not_shown"      # nothing shown to keep or take
const X_NOT_REFUSED := "not_refused"  # 08S3: only right after a refusal
const X_SAME := "same"                # 08S3: another piece
const X_PICK := "pick"                # no such option
#endregion


#region pieces
## Whether [param id] fits in the trunk beside the mirror, turned any way
static func fits_trunk(id: String) -> bool:
	var def := R.def_of(id)
	if def == null:
		return false
	for rot in 4:
		var cells: Array[Vector2i] = def.cells_rotated(rot)
		if cells.is_empty():
			continue
		var lo: Vector2i = cells[0]
		var hi: Vector2i = cells[0]
		for c in cells:
			lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
			hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
		var box := hi - lo + Vector2i.ONE
		if box.x <= TRUNK.x and box.y <= TRUNK.y and cells.size() + MIRROR_CELLS <= TRUNK.x * TRUNK.y:
			return true
	return false


## Why [param p] can take no appraisal ("" = it can): random slots, found this trip, a slot with a legal option,
## never processed since it was taken, fits in the trunk
static func piece_why(p: Dictionary) -> String:
	var base := R.piece_why(p)
	if base != R.X_OK:
		return base
	if int(p.get("proc", 0)) > 0:
		return R.X_PROCESSED
	if not fits_trunk(String(p["id"])):
		return X_TRUNK
	return R.X_OK


## The pieces that could take the appraisal now, apart from [param but]
static func ready_uids(pieces: Array, but: int = 0) -> Array[int]:
	var out: Array[int] = []
	for p in pieces:
		var u := int((p as Dictionary)["uid"])
		if u != but and piece_why(p) == R.X_OK:
			out.append(u)
	return out


## What a piece is and what was done to it: {uid, key, id, rolls, proc, hist}
static func identity(p: Dictionary) -> Dictionary:
	return {"uid": int(p.get("uid", 0)), "key": String(p.get("key", "")), "id": String(p.get("id", "")),
		"rolls": (p.get("rolls", []) as Array).duplicate(true), "proc": int(p.get("proc", 0)),
		"hist": (p.get("hist", []) as Array).duplicate(true)}
#endregion


#region chances and the draw
## Chances of [param rows] [{id, cat}] drawn the game's way: a category by its weight among the categories with an
## option, then evenly within it. [param boost]: a category whose weight is multiplied by [param mult] (08S1).
## → [{id, cat, w, p}]; w = the option's own weight (its category's weight over the options in it)
static func chances(rows: Array, cat_w: Dictionary, boost: String = "", mult: float = 1.0) -> Array:
	var count := {}
	for row in rows:
		var c := String((row as Dictionary)["cat"])
		count[c] = int(count.get(c, 0)) + 1
	var out: Array = []
	var total := 0.0
	for row in rows:
		var c := String((row as Dictionary)["cat"])
		var w := maxf(0.0, float(cat_w.get(c, 0.0))) * (mult if c == boost else 1.0) / float(count[c])
		total += w
		out.append({"id": String((row as Dictionary)["id"]), "cat": c, "w": w, "p": 0.0})
	for o in out:
		o["p"] = float(o["w"]) / total if total > 0.0 else 0.0
	return out


## The chance each row ends up among two drawn without putting back: p(i) + sum over j of p(j) p(i) / (1 - p(j))
static func in_two(rows: Array) -> Array[float]:
	var out: Array[float] = []
	for i in rows.size():
		var pi := float((rows[i] as Dictionary)["p"])
		var v := pi
		for j in rows.size():
			if j == i:
				continue
			var pj := float((rows[j] as Dictionary)["p"])
			if pj < 1.0:
				v += pj * pi / (1.0 - pj)
		out.append(minf(1.0, v))
	return out


## The legal options of slot [param i] of [param p] with their chances (08S1 names [param boost]):
## [{id, cat, w, p, two, value, worth}] (value as stored, worth = what it adds to this piece, fixed point)
static func slot_chances(p: Dictionary, i: int, boost: String = "") -> Array:
	var id := String(p["id"])
	var rows: Array = []
	for aid in R.options(id, p["rolls"], i)["ok"]:
		rows.append({"id": String(aid), "cat": R.cat_of(String(aid))})
	var cw: Dictionary = ItemAffixes.rules().get("category_weights", {})
	var out := chances(rows, cw, boost, float(R.NUMBERS["s1_mult"]))
	var two := in_two(out)
	var def := R.def_of(id)
	for k in out.size():
		var aid := String(out[k]["id"])
		out[k]["two"] = two[k]
		out[k]["value"] = ItemAffixes.value_of(StringName(aid), def)
		out[k]["worth"] = R.worth(id, aid)
	return out


static func seed_of(trip_seed: int, uid: int, slot: int, round_no: int) -> int:
	return hash("appraise:%d:%d:%d:%d" % [trip_seed, uid, slot, round_no])


## [param n] different ids drawn from [param rows] by their weights, without putting back, on a stream of its own
static func draw(rows: Array, n: int, seed_value: int) -> Array[String]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var pool: Array = rows.duplicate(true)
	var out: Array[String] = []
	while out.size() < n and not pool.is_empty():
		var total := 0.0
		for row in pool:
			total += float((row as Dictionary)["w"])
		if total <= 0.0:
			break
		var pick := rng.randf() * total
		var at := pool.size() - 1
		for k in pool.size():
			pick -= float((pool[k] as Dictionary)["w"])
			if pick < 0.0:
				at = k
				break
		out.append(String((pool[at] as Dictionary)["id"]))
		pool.remove_at(at)
	return out


static func _drawn(p: Dictionary, ids: Array[String]) -> Array:
	var def := R.def_of(String(p["id"]))
	var out: Array = []
	for aid in ids:
		out.append({"id": aid, "value": ItemAffixes.value_of(StringName(aid), def)})
	return out
#endregion


#region the appraisal
static func state(rec: Dictionary) -> String:
	return String((rec.get("appraise", {}) as Dictionary).get("state", ST_IDLE))


static func used(rec: Dictionary) -> bool:
	return bool((rec.get("appraise", {}) as Dictionary).get("used", false))


## The results shown now ([] = none): [{id, value}]
static func shown(rec: Dictionary) -> Array:
	var a: Dictionary = rec.get("appraise", {})
	if String(a.get("state", "")) != ST_SHOWN:
		return []
	var cur: Dictionary = a["second"] if int(a.get("round", 1)) == 2 else a["first"]
	return cur.get("drawn", [])


## The look that is on now ({} = none): {uid, slot, orig, s1, s2, drawn}
static func current(rec: Dictionary) -> Dictionary:
	var a: Dictionary = rec.get("appraise", {})
	if a.is_empty():
		return {}
	return a["second"] if int(a.get("round", 1)) == 2 else a["first"]


## Why an appraisal of slot [param slot] of [param uid] cannot go ("" = it can). [param opts]: s1 (08S1's category,
## "" = not played), s2 (08S2 played)
static func why(rec: Dictionary, pieces: Array, held: Array, uid: int, slot: int, opts: Dictionary = {}) -> String:
	if state(rec) == ST_SHOWN:
		return X_PENDING
	if used(rec):
		return X_USED
	var p := R.piece(pieces, uid)
	var pw := piece_why(p)
	if pw != R.X_OK:
		return pw
	var sw := R.slot_why(p, slot)
	if sw != R.X_OK:
		return sw
	var s1 := String(opts.get("s1", ""))
	if s1 != "":
		if not held.has(R.S1):
			return R.X_NOT_HELD
		if not R.cats_at(String(p["id"]), p["rolls"], slot).has(s1):
			return X_S1_CAT
	if bool(opts.get("s2", false)):
		if not held.has(R.S2):
			return R.X_NOT_HELD
		if (R.options(String(p["id"]), p["rolls"], slot)["ok"] as Array).size() < int(R.NUMBERS["s2_draws"]):
			return X_S2_FEW
	return R.X_OK


## What an appraisal would draw from (nothing is drawn or spent): {why, rows (with the cards), plain (original
## weights), n (results it would show)}
static func look(rec: Dictionary, pieces: Array, held: Array, uid: int, slot: int, opts: Dictionary = {}) -> Dictionary:
	var w := why(rec, pieces, held, uid, slot, opts)
	var out := {"why": w, "rows": [], "plain": [], "n": 0}
	var p := R.piece(pieces, uid)
	if p.is_empty() or R.slot_why(p, slot) != R.X_OK:
		return out
	out["plain"] = slot_chances(p, slot)
	out["rows"] = slot_chances(p, slot, String(opts.get("s1", ""))) if w == R.X_OK else out["plain"]
	out["n"] = (int(R.NUMBERS["s2_draws"]) if bool(opts.get("s2", false)) else 1) if w == R.X_OK else 0
	return out


## Draw and show: the trip's appraisal is spent from here on
static func reveal(rec: Dictionary, pieces: Array, held: Array, uid: int, slot: int, opts: Dictionary,
		trip_seed: int) -> String:
	var w := why(rec, pieces, held, uid, slot, opts)
	if w != R.X_OK:
		return w
	var p := R.piece(pieces, uid)
	var s1 := String(opts.get("s1", ""))
	var s2 := bool(opts.get("s2", false))
	var rows := slot_chances(p, slot, s1)
	var got := draw(rows, int(R.NUMBERS["s2_draws"]) if s2 else 1, seed_of(trip_seed, uid, slot, 1))
	rec["appraise"] = {"state": ST_SHOWN, "used": true, "ch": int(rec.get("chapter", 1)), "round": 1,
		"first": {"uid": uid, "slot": slot, "orig": String((p["rolls"][slot] as Dictionary)["id"]), "s1": s1, "s2": s2,
			"drawn": _drawn(p, got)},
		"second": {}, "gave_up": [], "took": {}}
	return R.X_OK


## Keep the original ([param k] = -1) or take result [param k]. Taking writes the new affix into the same slot of the
## same piece (uid, item and slot count unchanged), adds one processing (an adopted result counts as one refresh) and
## a line to the piece's history. Keeping after the first look with 08S3 held leaves the refusal open for 08S3
static func take(rec: Dictionary, pieces: Array, held: Array, k: int) -> String:
	if state(rec) != ST_SHOWN:
		return X_NOT_SHOWN
	var a: Dictionary = rec["appraise"]
	var cur := current(rec)
	var drawn: Array = cur["drawn"]
	if k < -1 or k >= drawn.size():
		return X_PICK
	if k == -1:
		a["state"] = ST_REFUSED if int(a["round"]) == 1 and held.has(R.S3) else ST_DONE
		return R.X_OK
	var p := R.piece(pieces, int(cur["uid"]))
	var slot := int(cur["slot"])
	var rolls: Array = p["rolls"]
	var from := String((rolls[slot] as Dictionary)["id"])
	var to := (drawn[k] as Dictionary).duplicate(true)
	rolls[slot] = to
	p["proc"] = int(p.get("proc", 0)) + 1
	if not p.has("hist"):
		p["hist"] = []
	(p["hist"] as Array).append({"kind": "refresh", "by": "appraise", "slot": slot, "from": from,
		"to": String(to["id"]), "ch": int(rec.get("chapter", 1))})
	a["took"] = {"uid": int(cur["uid"]), "slot": slot, "from": from, "to": String(to["id"])}
	a["state"] = ST_DONE
	return R.X_OK


## Why 08S3 cannot look at slot [param slot] of [param uid] ("" = it can)
static func other_why(rec: Dictionary, pieces: Array, held: Array, uid: int, slot: int) -> String:
	if state(rec) != ST_REFUSED:
		return X_NOT_REFUSED
	if not held.has(R.S3):
		return R.X_NOT_HELD
	if uid == int((rec["appraise"]["first"] as Dictionary)["uid"]):
		return X_SAME
	var p := R.piece(pieces, uid)
	var pw := piece_why(p)
	if pw != R.X_OK:
		return pw
	return R.slot_why(p, slot)


## 08S3: give up every first result and draw one on another piece by the original weights
static func other(rec: Dictionary, pieces: Array, held: Array, uid: int, slot: int, trip_seed: int) -> String:
	var w := other_why(rec, pieces, held, uid, slot)
	if w != R.X_OK:
		return w
	var a: Dictionary = rec["appraise"]
	var p := R.piece(pieces, uid)
	var got := draw(slot_chances(p, slot), 1, seed_of(trip_seed, uid, slot, 2))
	a["gave_up"] = ((a["first"] as Dictionary)["drawn"] as Array).duplicate(true)
	a["second"] = {"uid": uid, "slot": slot, "orig": String((p["rolls"][slot] as Dictionary)["id"]), "s1": "",
		"s2": false, "drawn": _drawn(p, got)}
	a["round"] = 2
	a["state"] = ST_SHOWN
	return R.X_OK


## An open refusal closes (08S3 not used)
static func close(rec: Dictionary) -> bool:
	if state(rec) != ST_REFUSED:
		return false
	rec["appraise"]["state"] = ST_DONE
	return true
#endregion
