## P07-T11 A2: after the swap, set out on the copy and check where every bag and good goes ([P07LoanLayoutTrip]).
##
## The trial's account copy (an old save, the warehouse's own numbers) goes through L2-18's trip on the copy: the
## departure plan is listed before setting out (bags carried, lent bags left on the preparation page, own bags staying
## on the rack, goods carried); set out (the trip's one issue record); save and read back; extract. Leaving lists the
## goods first, then the lent bags carried (taken back), the lent bag not carried (returned at setting out) and the own
## bags (back to the rack), each by its number, and checks them one by one against the account before setting out.
## Settling again or reading back after settling changes nothing; the next trip lends a new set of bags. Only the copy
## is settled; no real run, warehouse, rack or codex is reached (L2-18 marks those rows simulated).
##
## Each step returns {"ok", "why", "state", "note"}; a refused step returns the state it was given, unchanged.
class_name P07TrialPackingTrip
extends RefCounted

const P := preload("res://core/run/faith/p07_trial_packing.gd")
const L := preload("res://core/run/faith/p07_loan_layout.gd")
const T := preload("res://core/run/faith/p07_loan_layout_trip.gd")

## Ledger groups, in the order leaving lists them
const ROW_GOODS := "goods"
const ROW_LOAN := "loan"
const ROW_LEFT := "left"
const ROW_OWN := "own"
const ROW_ORDER := [ROW_GOODS, ROW_LOAN, ROW_LEFT, ROW_OWN]


static func phase(s: Dictionary) -> String:
	return T.phase(s["acc"])


static func trip_no(s: Dictionary) -> int:
	var trip: Dictionary = s["acc"]["trip"]
	return 0 if trip.is_empty() else int(trip["n"])


static func _wrap(s: Dictionary, r: Dictionary, extra: Dictionary = {}) -> Dictionary:
	if not r["ok"]:
		return {"ok": false, "why": String(r["why"]), "state": s, "note": r.get("note", {})}
	var out := P.copy(s)
	out["acc"] = r["acc"]
	for k in extra:
		out[k] = extra[k]
	return {"ok": true, "why": "", "state": out, "note": r.get("note", {})}


## What setting out would take and leave, listed before it is done. Nothing changes.
## {"carry": [{slot, kind, uid, no, loan}], "left": [{slot, uid, loan}], "rack": [{uid, no, id}] (own bags staying on
## the rack), "goods": [{uid, id}]}
static func plan(s: Dictionary) -> Dictionary:
	var r := P.look(s)
	var carry: Array = []
	for row in r["slots"]:
		if String(row["kind"]) != "":
			carry.append({"slot": row["slot"], "kind": row["kind"], "uid": row["uid"], "no": row["no"], "loan": row["loan"]})
	var rack: Array = []
	for e in r["rack"]:
		if String(e["on"]) == "":
			rack.append({"uid": e["uid"], "no": e["no"], "id": e["id"]})
	var goods: Array = []
	for g in r["goods"]:
		goods.append({"uid": g["uid"], "id": g["id"]})
	return {"carry": carry, "left": r["off"], "rack": rack, "goods": goods}


## Set out on the copy. The account as it was just before is kept in the state ("before") for the check on leaving.
static func depart(s: Dictionary) -> Dictionary:
	return _wrap(s, T.depart(s["acc"]), {"before": P.copy(s["acc"])})


## Save the trip and read it back (as a save file would keep it).
static func save_load(s: Dictionary) -> Dictionary:
	var r := T.save(s["acc"])
	if not r["ok"]:
		return _wrap(s, r)
	return _wrap(s, T.load_back(r["acc"]))


## Extract: L2-18 settles the copy (goods first, then the emptied lent bags). The settled rows and the rules' rows are
## kept in the state ("rows", "want") for the ledger and the check.
static func extract(s: Dictionary, items: ItemDatabase = null) -> Dictionary:
	var r := T.settle(s["acc"], items if items != null else P.db(), T.EXTRACT)
	if not r["ok"]:
		return _wrap(s, r)
	return _wrap(s, r, {"rows": r["note"]["rows"], "want": r["note"]["want"]})


## Settle once more (refused: settled; nothing changes).
static func settle_again(s: Dictionary, items: ItemDatabase = null) -> Dictionary:
	return _wrap(s, T.settle(s["acc"], items if items != null else P.db(), T.EXTRACT))


## Read the save back after settling (refused: settled; nothing changes).
static func load_again(s: Dictionary) -> Dictionary:
	return _wrap(s, T.load_back(s["acc"]))


## Close the preparation page and open it again: nothing was lent, the same trip's bags are offered again (the same
## numbers); the swap and the goods' spots are dropped (the page starts from the plan).
static func reopen(s: Dictionary) -> Dictionary:
	var r := T.close(s["acc"])
	if not r["ok"]:
		return _wrap(s, r)
	return _wrap(s, T.open(r["acc"]))


## After settling: open the next trip's preparation page (a new set of lent bags, new tags and numbers).
static func next_trip(s: Dictionary) -> Dictionary:
	if phase(s) != T.OVER:
		return {"ok": false, "why": T.WHY_NOT_RUN if phase(s) == T.PREP else T.WHY_IN_RUN, "state": s, "note": {}}
	var acc: Dictionary = P.copy(s["acc"])
	acc["trip"] = {}
	var r := T.open(acc)
	if not r["ok"]:
		return _wrap(s, r)
	return _wrap(s, r, {"rows": [], "want": {}})


## The settled rows grouped and ordered as leaving lists them: goods, lent bags carried and taken back, lent bags not
## carried (returned at setting out), own bags back to the rack. Inside a group by number.
static func ledger(rows: Array) -> Array:
	var out: Array = []
	for group in ROW_ORDER:
		var part: Array = []
		for r in rows:
			if _group_of(r) == group:
				part.append(r)
		part.sort_custom(_by_uid)
		for r in part:
			var row: Dictionary = (r as Dictionary).duplicate()
			row["group"] = group
			out.append(row)
	return out


static func _group_of(r: Dictionary) -> String:
	var kind := String(r["kind"])
	if kind == T.K_ITEM:
		return ROW_GOODS
	if kind == T.K_LOAN:
		return ROW_LEFT if String(r["to"]) == T.TO_LEFT else ROW_LOAN
	if kind == T.K_BAG:
		return ROW_OWN
	return ""


static func _by_uid(a: Dictionary, b: Dictionary) -> bool:
	return int(a["uid"]) < int(b["uid"])


## The check after leaving, one list per kind of problem (all empty = every number accounted for):
## L2-18's differences for the trip (lent / taken back, loans kept anywhere, own bags taken back, lent twice, rows
## against the rules), plus: a good that set out and is not in the warehouse copy exactly once, a good in the warehouse
## copy more than once, an own bag (first gift or bought) not on the rack exactly once, a codex count that grew by more
## than the rows that reached the warehouse or the rack.
static func check(s: Dictionary) -> Dictionary:
	var acc: Dictionary = s["acc"]
	var before: Dictionary = s.get("before", {})
	var n := trip_no(s)
	var out := T.diff(acc, n, s.get("rows", []), s.get("want", {}))
	var store_n := {}
	for e in acc["store"]:
		store_n[int(e["uid"])] = int(store_n.get(int(e["uid"]), 0)) + 1
	var goods_off: Array = []
	for m in s["made"]:
		if int(store_n.get(int(m["uid"]), 0)) != 1:
			goods_off.append(int(m["uid"]))
	var store_twice: Array = []
	for uid in store_n:
		if int(store_n[uid]) > 1:
			store_twice.append(int(uid))
	var rack_n := {}
	for e in acc["rack"]:
		rack_n[int(e["uid"])] = int(rack_n.get(int(e["uid"]), 0)) + 1
	var own_off: Array = []
	for uid in (acc["gift"] as Array) + (acc.get("bought", []) as Array):
		if int(rack_n.get(int(uid), 0)) != 1:
			own_off.append(int(uid))
	var codex_off: Array = []
	if not before.is_empty():
		var reached := {}
		for r in s.get("rows", []):
			if String(r["to"]) in [T.TO_STORE, T.TO_RACK, T.TO_GUARD]:
				reached[String(r["id"])] = int(reached.get(String(r["id"]), 0)) + 1
		var cx: Dictionary = acc["codex"]
		var cx0: Dictionary = before["codex"]
		for id in cx:
			if int(cx[id]) - int(cx0.get(id, 0)) != int(reached.get(String(id), 0)):
				codex_off.append(String(id))
	out["goods_off"] = goods_off
	out["store_twice"] = store_twice
	out["own_off"] = own_off
	out["codex_off"] = codex_off
	return out


static func check_empty(c: Dictionary) -> bool:
	return T.diff_empty(c)


## Set out, save and read back, extract from [param s] in one go (for the comparison and the tests). {"state",
## "ledger", "check", "trail": [{step, ok, why}]}
static func walk(s: Dictionary, items: ItemDatabase = null) -> Dictionary:
	var d := items if items != null else P.db()
	var trail: Array = []
	var cur := s
	for step in ["depart", "save_load", "extract"]:
		var r: Dictionary
		match step:
			"depart":
				r = depart(cur)
			"save_load":
				r = save_load(cur)
			_:
				r = extract(cur, d)
		trail.append({"step": step, "ok": bool(r["ok"]), "why": String(r["why"])})
		if not r["ok"]:
			return {"state": cur, "ledger": [], "check": {}, "trail": trail}
		cur = r["state"]
	return {"state": cur, "ledger": ledger(cur["rows"]), "check": check(cur), "trail": trail}


## The start and the chosen layout, each walked through the trip: which bags went along and where everything went.
## {"start": walk of the sample's start, "chosen": walk of [param s], "start_loans": slots carried as loans,
## "chosen_loans": the same for the choice}
static func contrast(s: Dictionary, items: ItemDatabase = null) -> Dictionary:
	var d := items if items != null else P.db()
	var a := walk(P.fresh(String(s["sample"]), d), d)
	var b := walk(s, d)
	return {"start": a, "chosen": b, "start_loans": _loans_of(a["ledger"]), "chosen_loans": _loans_of(b["ledger"])}


static func _loans_of(rows: Array) -> Array:
	var out: Array = []
	for r in rows:
		if String(r["group"]) == ROW_LOAN:
			out.append(String(r["was"]))
	out.sort()
	return out


## The bags offered on the open preparation page, by identity (for reopening and the next trip): lent [{slot, uid,
## loan}] and own [{uid}] (on the board as own or still offered).
static func offered(s: Dictionary) -> Dictionary:
	var lay := P.lay_of(s)
	var loans: Array = []
	var owns: Array = []
	for list in ["bags", "off"]:
		for e in lay[list]:
			if String(e["kind"]) == L.LOAN:
				loans.append({"slot": e["slot"], "uid": e["uid"], "loan": e["loan"]})
			else:
				owns.append(int(e["uid"]))
	for e in lay["own"]:
		owns.append(int(e["uid"]))
	loans.sort_custom(func(a, b): return String(a["slot"]) < String(b["slot"]))
	owns.sort()
	return {"loans": loans, "owns": owns}


## Every number on the copy (bags on the board, taken off, offered, goods) once: the ones used twice. [] = none.
static func dup_uids(s: Dictionary) -> Array:
	var lay := P.lay_of(s)
	var seen := {}
	var dup: Array = []
	for list in ["bags", "off", "own", "items"]:
		for e in lay[list]:
			var uid := int(e["uid"])
			if seen.has(uid) and not dup.has(uid):
				dup.append(uid)
			seen[uid] = true
	return dup
