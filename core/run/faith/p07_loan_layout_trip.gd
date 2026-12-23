## P07-L2-18 A2: one base character's trips with per-trip loan bags, on an isolated copy of the account.
##
## A trip: the preparation page offers the trip's three loan bags (P07LoanLayout, tags t<trip>:<slot>); closing and
## reopening the page, or giving the preparation up, issues nothing. Setting out writes the trip's one issue record
## (the loans on the board; the ones taken off go back at once). On the way the loans stay through maps and a save read
## back; nothing is issued again. Leaving settles every item first by the usual rules (home to the warehouse, the
## rack for own bags, sent home before leaving, protected ones home even in a defeat, lost in a defeat), then takes
## back the emptied loan bags. A loan bag
## left on the map is gone and not replaced. Settling twice changes nothing. The next trip offers a full new set.
##
## Never on loans: sale, dismantling, crafting, delivery, sending home, protection, transformation, the codex, the lost
## bag, the warehouse or the rack. Own bags of the same kind (bought) and an old save's first gift are own bags: never
## taken back.
##
## Nothing here reaches the real warehouse, rack, codex, shop, smithy, entrust service, protection or lost bag: those
## destinations
## are written to this copy and marked simulated ("sim") in every row.
##
## Account: {"v", "ch", "old", "rack": [{uid, id, src}], "store": [{uid, id, src}], "codex": {id: n},
##   "home": [{uid, id, src, to, trip}], "lost": [...], "back": [{uid, loan, trip, to}], "issues": [{trip, loans, left}],
##   "settled": [trip], "trips", "trip": {} | {n, phase (prep | run | over), lay, map, legacy, outcome}, "saved", "next"}
## Every act returns {"ok", "why", "acc", "note"}; a refused act returns the account it was given, unchanged.
class_name P07LoanLayoutTrip
extends RefCounted

const L := preload("res://core/run/faith/p07_loan_layout.gd")

## Own items and bags in the practice account are numbered from here
const OWN_UID := 9001

const PREP := "prep"
const RUN := "run"
const OVER := "over"
const EXTRACT := "extracted"
const DEFEAT := "defeated"

## What a settlement row is about
const K_LOAN := "loan"
const K_BAG := "own_bag"
const K_ITEM := "item"
const K_PIN := "pin"

## Where it goes
const TO_RECOVER := "recover"
const TO_LEFT := "left"
const TO_GROUND := "ground"
const TO_RACK := "rack"
const TO_STORE := "store"
const TO_ENTRUST := "entrust"
const TO_LOST := "lost"
const TO_STAY := "stay"
const TO_GUARD := "guarded"

## What a player may try on something during a trip
const ACTS := ["sell", "dismantle", "craft", "deliver", "entrust", "protect", "transform", "codex", "lost_bag", "store"]

const WHY_IN_RUN := "in_run"
const WHY_NO_TRIP := "no_trip"
const WHY_NOT_PREP := "not_prep"
const WHY_NOT_RUN := "not_run"
const WHY_ISSUED := "issued"
const WHY_SETTLED := "settled"
const WHY_NO_SAVE := "no_save"
const WHY_LOAN := "loan"
const WHY_NO_THING := "no_thing"
const WHY_NOT_OLD := "not_old"
const WHY_NO_PIN := "no_pin"
const WHY_PIN := "pin_stays"
const WHY_GUARDED := "guarded_now"
const WHYS := [WHY_IN_RUN, WHY_NO_TRIP, WHY_NOT_PREP, WHY_NOT_RUN, WHY_ISSUED, WHY_SETTLED, WHY_NO_SAVE, WHY_LOAN,
	WHY_NO_THING, WHY_NOT_OLD, WHY_NO_PIN, WHY_PIN, WHY_GUARDED]

const SAMPLE_STORE := [&"shortsword", &"salve", &"bandage", &"ration"]

const TEXT := {
	"zh": {
		"in_run": "正在远征中", "no_trip": "还没有打开出征准备", "not_prep": "只能在出征准备时做",
		"not_run": "出发后才能这样做", "issued": "这一趟已经借过", "settled": "这一趟已经结算过",
		"no_save": "没有可读回的存档", "loan": "借来的包不能这样处理", "no_thing": "没有这件",
		"not_old": "只有老存档才有没走完的远征", "no_pin": "没有随身之物",
		"pin_stays": "随身之物不能离开角色", "guarded_now": "已经保护了",
		"guarded": "受保护，战败也带回仓库", "protect": "保护", "bought": "自购",
		"recover": "回收", "left": "出发时没带，当场归还", "ground": "留在地图上，不补发", "rack": "回包架",
		"store": "进仓库", "entrust": "托付送回", "lost": "战败遗失", "stay": "随身之物，下一趟照常带着",
		"loan_k": "借包", "own_bag": "自有包", "item": "物品", "pin": "随身之物",
		"own": "自带", "field": "路上所得", "gift": "首赠", "kit": "样例",
		"sell": "出售", "dismantle": "拆解", "craft": "加工", "deliver": "交货", "transform": "变形",
		"codex": "图鉴登记", "lost_bag": "进遗失包", "sim": "模拟",
		"extracted": "撤离", "defeated": "战败",
	},
	"en": {
		"in_run": "An expedition is under way", "no_trip": "The preparation page isn't open",
		"not_prep": "Only while preparing", "not_run": "Only after setting out",
		"issued": "This trip's bags were already lent", "settled": "This trip is already settled",
		"no_save": "No save to read back", "loan": "A lent bag can't be used this way", "no_thing": "No such thing",
		"not_old": "Only an old save has an unfinished expedition", "no_pin": "No fixed item",
		"pin_stays": "A fixed item stays with the character", "guarded_now": "Already protected",
		"guarded": "Protected, home even in defeat", "protect": "protect", "bought": "bought",
		"recover": "Taken back", "left": "Not taken, returned at once", "ground": "Left on the map, not replaced",
		"rack": "To the bag rack", "store": "To the warehouse", "entrust": "Sent home",
		"lost": "Lost in defeat", "stay": "Fixed item, carried again next trip",
		"loan_k": "lent bag", "own_bag": "own bag", "item": "item", "pin": "fixed item",
		"own": "brought", "field": "found", "gift": "first gift", "kit": "sample",
		"sell": "sell", "dismantle": "dismantle", "craft": "craft", "deliver": "deliver", "transform": "transform",
		"codex": "codex entry", "lost_bag": "lost bag", "sim": "simulated",
		"extracted": "extracted", "defeated": "defeated",
	},
}


static func text(key: String, lang: String = "zh") -> String:
	var t: Dictionary = TEXT.get(lang, TEXT["zh"])
	return String(t.get(key, L.text(key, lang)))


#region account
## A practice account for [param ch]. An old save already holds the character's first gift on its rack (own bags,
## src "gift"); a new save under this candidate holds none (the first trip only lends). The warehouse copy holds the
## sample start items. [param bought] puts bags of those ids on the rack as bought own bags (src "bought").
static func account(ch: CharacterDef, old_save: bool, bought: Array = []) -> Dictionary:
	var acc := {"v": 1, "ch": String(ch.id), "old": old_save, "rack": [], "store": [], "codex": {}, "codex_log": [],
		"home": [], "lost": [], "back": [], "issues": [], "settled": [], "trips": 0, "trip": {}, "saved": "",
		"next": OWN_UID, "gift": [], "bought": []}
	for id in bought:
		var uid := _own_uid(acc)
		(acc["rack"] as Array).append({"uid": uid, "id": StringName(id), "src": "bought"})
		(acc["bought"] as Array).append(uid)
	if old_save:
		for id in ch.starting_bags:
			var uid := _own_uid(acc)
			(acc["rack"] as Array).append({"uid": uid, "id": StringName(id), "src": "gift"})
			(acc["gift"] as Array).append(uid)
	for id in SAMPLE_STORE:
		(acc["store"] as Array).append({"uid": _own_uid(acc), "id": id, "src": L.SRC_OWN})
	return acc


static func _own_uid(acc: Dictionary) -> int:
	var n := int(acc["next"])
	acc["next"] = n + 1
	return n


static func _refuse(acc: Dictionary, why: String, note: Dictionary = {}) -> Dictionary:
	return {"ok": false, "why": why, "acc": acc, "note": note}


static func _done(acc: Dictionary, note: Dictionary = {}) -> Dictionary:
	return {"ok": true, "why": "", "acc": acc, "note": note}


static func _ch(acc: Dictionary) -> CharacterDef:
	return load("res://data/characters/%s.tres" % String(acc["ch"])) as CharacterDef


static func phase(acc: Dictionary) -> String:
	var trip: Dictionary = acc["trip"]
	return "" if trip.is_empty() else String(trip["phase"])
#endregion


#region preparation
## Open the preparation page. A new trip when none is open (its number = trips set out + 1); the same copy again when
## one is being prepared (nothing new is lent); refused while an expedition is under way.
static func open(acc: Dictionary) -> Dictionary:
	var p := phase(acc)
	if p == RUN:
		return _refuse(acc, WHY_IN_RUN)
	if p == PREP:
		return _done(acc, {"again": true})
	var out := acc.duplicate(true)
	var n := int(out["trips"]) + 1
	var owned: Array = []
	for e in out["rack"]:
		owned.append({"uid": e["uid"], "id": e["id"]})
	out["trip"] = {"n": n, "phase": PREP, "lay": L.fresh(_ch(out), n, owned), "map": 1, "legacy": false, "outcome": ""}
	return _done(out, {"trip": n})


## Close the page or give the preparation up: the copy is dropped, nothing was lent, the rack and warehouse copies
## are as they were.
static func close(acc: Dictionary) -> Dictionary:
	if phase(acc) != PREP:
		return _refuse(acc, WHY_NOT_PREP)
	var out := acc.duplicate(true)
	out["trip"] = {}
	return _done(out)


## A layout step on the preparation copy: swap (slot, own uid), unload (slot), put_back (slot), restore, undo,
## move_bag (slot, at).
static func lay(acc: Dictionary, db: ItemDatabase, step: String, args: Array = []) -> Dictionary:
	if phase(acc) != PREP:
		return _refuse(acc, WHY_NOT_PREP)
	var s: Dictionary = acc["trip"]["lay"]
	var r: Dictionary
	match step:
		"swap":
			r = L.swap_own(s, db, String(args[0]), int(args[1]))
		"unload":
			r = L.unload(s, db, String(args[0]))
		"put_back":
			r = L.put_back(s, db, String(args[0]))
		"restore":
			r = L.restore(s, db)
		"undo":
			r = L.undo(s)
		"move_bag":
			r = L.move_bag(s, db, String(args[0]), args[1])
		_:
			return _refuse(acc, WHY_NO_THING)
	if not r["ok"]:
		return _refuse(acc, String(r["why"]), r["note"])
	var out := acc.duplicate(true)
	out["trip"]["lay"] = r["state"]
	return _done(out, r["note"])


## Pack an own item from the warehouse copy (first free spot). It leaves the warehouse copy only on setting out.
static func carry(acc: Dictionary, db: ItemDatabase, uid: int) -> Dictionary:
	if phase(acc) != PREP:
		return _refuse(acc, WHY_NOT_PREP)
	var e := _find(acc["store"], uid)
	if e.is_empty() or L._item_at(acc["trip"]["lay"], uid) >= 0:
		return _refuse(acc, WHY_NO_THING)
	var r := L.add_fit(acc["trip"]["lay"], db, StringName(e["id"]), L.SRC_OWN, uid)
	if not r["ok"]:
		return _refuse(acc, String(r["why"]), r["note"])
	var out := acc.duplicate(true)
	out["trip"]["lay"] = r["state"]
	return _done(out, {"uid": uid})


static func _find(list: Array, uid: int) -> Dictionary:
	for e in list:
		if int(e["uid"]) == uid:
			return e
	return {}


## Set out: the trip's one issue record (loans on the board, loans taken off returned at once); own bags swapped in and
## packed own items leave the rack and warehouse copies.
static func depart(acc: Dictionary) -> Dictionary:
	if phase(acc) != PREP:
		return _refuse(acc, WHY_NOT_PREP)
	var n := int(acc["trip"]["n"])
	for rec in acc["issues"]:
		if int(rec["trip"]) == n:
			return _refuse(acc, WHY_ISSUED)
	var out := acc.duplicate(true)
	var trip: Dictionary = out["trip"]
	var c := L.carried(trip["lay"])
	var loans: Array = []
	for e in trip["lay"]["bags"]:
		if String(e["kind"]) == L.LOAN:
			loans.append({"uid": e["uid"], "loan": e["loan"], "slot": e["slot"], "id": e["id"]})
	(out["issues"] as Array).append({"trip": n, "loans": loans, "left": c["left"].duplicate(true)})
	for e in c["left"]:
		(out["back"] as Array).append({"uid": e["uid"], "loan": e["loan"], "trip": n, "to": TO_LEFT})
	var on_board := {}
	for e in trip["lay"]["bags"]:
		on_board[int(e["uid"])] = true
	for e in trip["lay"]["items"]:
		on_board[int(e["uid"])] = true
	out["rack"] = (out["rack"] as Array).filter(func(e): return not on_board.has(int(e["uid"])))
	out["store"] = (out["store"] as Array).filter(func(e): return not on_board.has(int(e["uid"])))
	out["trips"] = int(out["trips"]) + 1
	trip["lay"] = L.enter_run(trip["lay"])["state"]
	trip["phase"] = RUN
	return _done(out, {"trip": n, "loans": loans.size()})


## An old save with an expedition already under way from before this candidate: its own bags (the first gift) on the
## board, no loans and no issue record. It settles by the old rules; the next trip lends.
static func legacy_trip(acc: Dictionary, db: ItemDatabase) -> Dictionary:
	if not bool(acc["old"]):
		return _refuse(acc, WHY_NOT_OLD)
	if phase(acc) != "":
		return _refuse(acc, WHY_IN_RUN)
	var out := acc.duplicate(true)
	var ch := _ch(out)
	var s := L.fresh(ch, 0)
	s["bags"] = []
	s["phase"] = L.RUN
	var b: GridInventory = L.board_of(s, db)["board"]     # the mask and the fixed items, without bumping the uid counter
	var slot := 0
	for e in out["rack"]:
		var d := db.get_def(StringName(e["id"]))
		var fit := b.find_first_fit(d, true)
		if not fit["found"]:
			continue
		var inst := ItemInstance.new()
		inst.uid = int(e["uid"])
		inst.def = d
		b.place(inst, fit["origin"], int(fit["rotation"]))
		(s["bags"] as Array).append({"uid": e["uid"], "id": e["id"], "at": fit["origin"], "rot": int(fit["rotation"]),
			"slot": "ABCDEFGH"[slot], "kind": L.OWN, "loan": ""})
		slot += 1
	s["own_seen"] = (s["bags"] as Array).map(func(e): return int(e["uid"]))
	var taken := {}
	for e in s["bags"]:
		taken[int(e["uid"])] = true
	out["rack"] = (out["rack"] as Array).filter(func(e): return not taken.has(int(e["uid"])))
	out["trip"] = {"n": 0, "phase": RUN, "lay": s, "map": 1, "legacy": true, "outcome": ""}
	return _done(out, {"bags": (s["bags"] as Array).size()})
#endregion


#region on the way
## Something found on the way, packed at the first free spot (src field).
static func pick(acc: Dictionary, db: ItemDatabase, id: StringName) -> Dictionary:
	if phase(acc) != RUN:
		return _refuse(acc, WHY_NOT_RUN)
	var out := acc.duplicate(true)
	var r := L.add_fit(out["trip"]["lay"], db, id, L.SRC_FIELD, _own_uid(out))
	if not r["ok"]:
		return _refuse(acc, String(r["why"]), r["note"])
	out["trip"]["lay"] = r["state"]
	return _done(out, {"uid": int(out["next"]) - 1})


## Marcus moves his phalera into the leather bag's centre (one bag cell).
static func move_pin(acc: Dictionary, db: ItemDatabase) -> Dictionary:
	if phase(acc) != RUN:
		return _refuse(acc, WHY_NOT_RUN)
	var s: Dictionary = acc["trip"]["lay"]
	var plan := L.plan_of(String(acc["ch"]))
	for e in s["items"]:
		if String(e["src"]) == L.PIN and plan.has("move_to"):
			var r := L.move_item(s, db, int(e["uid"]), plan["move_to"])
			if not r["ok"]:
				return _refuse(acc, String(r["why"]))
			var out := acc.duplicate(true)
			out["trip"]["lay"] = r["state"]
			return _done(out)
	return _refuse(acc, WHY_NO_PIN)


## Send an item home before leaving (the entrust service is not wired: simulated). A bag can't be sent this way; a
## lent bag never.
static func entrust(acc: Dictionary, uid: int) -> Dictionary:
	if phase(acc) != RUN:
		return _refuse(acc, WHY_NOT_RUN)
	var s: Dictionary = acc["trip"]["lay"]
	if _bag(s, uid).size() > 0:
		return _refuse(acc, WHY_LOAN if String(_bag(s, uid)["kind"]) == L.LOAN else WHY_NO_THING)
	var r := L.take_item(s, uid)
	if not r["ok"]:
		return _refuse(acc, WHY_NO_THING if String(r["why"]) == L.WHY_NO_ITEM else String(r["why"]))
	var e: Dictionary = r["note"]["item"]
	var out := acc.duplicate(true)
	out["trip"]["lay"] = r["state"]
	(out["home"] as Array).append({"uid": e["uid"], "id": e["id"], "src": e["src"], "to": TO_ENTRUST,
		"trip": int(acc["trip"]["n"]), "sim": true})
	(out["store"] as Array).append({"uid": e["uid"], "id": e["id"], "src": e["src"]})
	_codex(out, StringName(e["id"]), int(e["uid"]))
	return _done(out, {"uid": uid})


## Protect an item for this trip (simulated: the usual protection is not reached): in a defeat it goes home instead of
## being lost. Never a lent bag or a fixed item.
static func protect(acc: Dictionary, uid: int) -> Dictionary:
	if phase(acc) != RUN:
		return _refuse(acc, WHY_NOT_RUN)
	var s: Dictionary = acc["trip"]["lay"]
	if _bag(s, uid).size() > 0:
		return _refuse(acc, WHY_LOAN if String(_bag(s, uid)["kind"]) == L.LOAN else WHY_NO_THING)
	var i := L._item_at(s, uid)
	if i < 0:
		return _refuse(acc, WHY_NO_THING)
	if String(s["items"][i]["src"]) == L.PIN:
		return _refuse(acc, WHY_PIN)
	if uid in acc["trip"].get("guard", []):
		return _refuse(acc, WHY_GUARDED)
	var out := acc.duplicate(true)
	var guard: Array = out["trip"].get("guard", [])
	guard.append(uid)
	out["trip"]["guard"] = guard
	return _done(out, {"uid": uid, "sim": true})


static func _bag(s: Dictionary, uid: int) -> Dictionary:
	for e in s["bags"]:
		if int(e["uid"]) == uid:
			return e
	return {}


static func _codex(acc: Dictionary, id: StringName, uid: int) -> void:
	var cx: Dictionary = acc["codex"]
	cx[String(id)] = int(cx.get(String(id), 0)) + 1
	(acc["codex_log"] as Array).append(uid)


## May the player [param act] (one of [constant ACTS]) on [param uid] now? A lent bag: never. Own bags and items: by
## their usual eligibility, which this copy does not run (the answer says so). Nothing changes.
static func may(acc: Dictionary, act: String, uid: int) -> Dictionary:
	if not act in ACTS:
		return _refuse(acc, WHY_NO_THING)
	var trip: Dictionary = acc["trip"]
	if trip.is_empty():
		return _refuse(acc, WHY_NO_TRIP)
	var s: Dictionary = trip["lay"]
	var bag := _bag(s, uid)
	if not bag.is_empty():
		if String(bag["kind"]) == L.LOAN:
			return _refuse(acc, WHY_LOAN, {"act": act, "kind": K_LOAN})
		return _done(acc, {"act": act, "kind": K_BAG, "sim": true})
	if L._item_at(s, uid) >= 0:
		var e: Dictionary = s["items"][L._item_at(s, uid)]
		if String(e["src"]) == L.PIN:
			return _refuse(acc, WHY_PIN, {"act": act, "kind": K_PIN})
		return _done(acc, {"act": act, "kind": K_ITEM, "sim": true})
	return _refuse(acc, WHY_NO_THING)


## Leave an empty lent bag on the map: gone for this trip, not replaced.
static func drop(acc: Dictionary, db: ItemDatabase, slot: String) -> Dictionary:
	if phase(acc) != RUN:
		return _refuse(acc, WHY_NOT_RUN)
	var r := L.drop_bag(acc["trip"]["lay"], db, slot)
	if not r["ok"]:
		return _refuse(acc, String(r["why"]))
	var out := acc.duplicate(true)
	out["trip"]["lay"] = r["state"]
	return _done(out, r["note"])


## The next map or chapter: the loans stay, nothing is lent again.
static func next_map(acc: Dictionary) -> Dictionary:
	if phase(acc) != RUN:
		return _refuse(acc, WHY_NOT_RUN)
	var out := acc.duplicate(true)
	out["trip"]["map"] = int(out["trip"]["map"]) + 1
	return _done(out, {"map": out["trip"]["map"]})


## Save the trip as text (var_to_str, what a save file keeps) and read it back.
static func save(acc: Dictionary) -> Dictionary:
	if phase(acc) != RUN:
		return _refuse(acc, WHY_NOT_RUN)
	var out := acc.duplicate(true)
	var core: Dictionary = (out["trip"] as Dictionary).duplicate(true)
	(core["lay"] as Dictionary).erase("hist")
	out["saved"] = var_to_str(core)
	return _done(out, {"chars": String(out["saved"]).length()})


static func load_back(acc: Dictionary) -> Dictionary:
	if String(acc["saved"]) == "":
		return _refuse(acc, WHY_NO_SAVE)
	var back = str_to_var(String(acc["saved"]))
	if not back is Dictionary:
		return _refuse(acc, WHY_NO_SAVE)
	if int((back as Dictionary)["n"]) in acc["settled"]:
		return _refuse(acc, WHY_SETTLED)
	var out := acc.duplicate(true)
	(back as Dictionary)["lay"]["hist"] = []
	out["trip"] = back
	return _done(out)
#endregion


#region leaving
## Leave the trip ([param outcome] extracted or defeated). Items first, by the usual rules: extracted, items go to the
## warehouse and own bags to the rack (each one a codex count); defeated, they are lost. Items sent home are already
## home. Fixed items stay with the character. Then the emptied lent bags are taken back (never the codex, warehouse,
## rack or lost bag); a lent bag left on the map stays gone. A trip settles once.
## note.rows = [{uid, id, kind, src, was, to, sim}], note.want = the same rows from the rules alone.
static func settle(acc: Dictionary, db: ItemDatabase, outcome: String) -> Dictionary:
	if phase(acc) == OVER or (phase(acc) == RUN and int(acc["trip"]["n"]) in acc["settled"]):
		return _refuse(acc, WHY_SETTLED)
	if phase(acc) != RUN:
		return _refuse(acc, WHY_NOT_RUN)
	var out := acc.duplicate(true)
	var trip: Dictionary = out["trip"]
	var n := int(trip["n"])
	var s: Dictionary = trip["lay"]
	var won := outcome == EXTRACT
	var rows: Array = []
	var holder := _holders(s, db)
	var guard: Array = trip.get("guard", [])
	for e in s["items"]:
		var src := String(e["src"])
		var kind := K_PIN if src == L.PIN else K_ITEM
		var to := TO_STAY if kind == K_PIN else (TO_STORE if won else (TO_GUARD if int(e["uid"]) in guard else TO_LOST))
		rows.append({"uid": int(e["uid"]), "id": StringName(e["id"]), "kind": kind, "src": src,
			"was": holder.get(int(e["uid"]), ""), "to": to, "sim": kind != K_PIN})
	for e in s["bags"]:
		if String(e["kind"]) == L.LOAN:
			rows.append({"uid": int(e["uid"]), "id": StringName(e["id"]), "kind": K_LOAN, "src": String(e["loan"]),
				"was": String(e["slot"]), "to": TO_RECOVER, "sim": false})
		else:
			var src2 := "gift" if int(e["uid"]) in acc["gift"] else ("bought" if int(e["uid"]) in acc.get("bought", []) else L.SRC_OWN)
			rows.append({"uid": int(e["uid"]), "id": StringName(e["id"]), "kind": K_BAG, "src": src2,
				"was": String(e["slot"]), "to": TO_RACK if won else TO_LOST, "sim": true})
	for e in s.get("ground", []):
		rows.append({"uid": int(e["uid"]), "id": StringName(e["id"]), "kind": K_LOAN if String(e["kind"]) == L.LOAN else K_BAG,
			"src": String(e.get("loan", "")), "was": "map", "to": TO_GROUND, "sim": false})
	for e in s["off"]:
		rows.append({"uid": int(e["uid"]), "id": StringName(e["id"]), "kind": K_LOAN, "src": String(e["loan"]),
			"was": "off", "to": TO_LEFT, "sim": false})
	for r in rows:
		match String(r["to"]):
			TO_STORE, TO_GUARD:
				(out["home"] as Array).append({"uid": r["uid"], "id": r["id"], "src": r["src"], "to": r["to"], "trip": n, "sim": true})
				(out["store"] as Array).append({"uid": r["uid"], "id": r["id"], "src": r["src"]})
				_codex(out, r["id"], int(r["uid"]))
			TO_RACK:
				(out["rack"] as Array).append({"uid": r["uid"], "id": r["id"], "src": r["src"]})
				_codex(out, r["id"], int(r["uid"]))
			TO_LOST:
				(out["lost"] as Array).append({"uid": r["uid"], "id": r["id"], "src": r["src"], "to": TO_LOST, "trip": n, "sim": true})
			TO_RECOVER, TO_GROUND:
				if String(r["kind"]) == K_LOAN:
					(out["back"] as Array).append({"uid": r["uid"], "loan": r["src"], "trip": n, "to": r["to"]})
	(out["settled"] as Array).append(n)
	trip["phase"] = OVER
	trip["outcome"] = outcome
	return _done(out, {"rows": rows, "want": want_rows(acc, outcome)})


## Which bag each item lies in (slot letter, "A+B" across two, "" on its own base).
static func _holders(s: Dictionary, db: ItemDatabase) -> Dictionary:
	var cells := {}
	for e in s["bags"]:
		var d := db.get_def(StringName(e["id"]))
		if d == null:
			continue
		for c in d.cells_rotated(int(e["rot"])):
			cells[(e["at"] as Vector2i) + c] = String(e["slot"])
	var out := {}
	for e in s["items"]:
		var d := db.get_def(StringName(e["id"]))
		if d == null:
			continue
		var slots := PackedStringArray()
		for c in d.cells_rotated(int(e["rot"])):
			var sl := String(cells.get((e["at"] as Vector2i) + c, ""))
			if sl != "" and not slots.has(sl):
				slots.append(sl)
		out[int(e["uid"])] = "+".join(slots)
	return out


## The destinations from the rules alone, written without the settling code: by kind and outcome only.
static func want_rows(acc: Dictionary, outcome: String) -> Dictionary:
	var s: Dictionary = acc["trip"]["lay"]
	var won := outcome == EXTRACT
	var want := {}
	var guarded := {}
	for uid in acc["trip"].get("guard", []):
		guarded[int(uid)] = true
	for e in s["items"]:
		if String(e["src"]) == L.PIN:
			want[int(e["uid"])] = TO_STAY
		elif won:
			want[int(e["uid"])] = TO_STORE
		else:
			want[int(e["uid"])] = TO_GUARD if guarded.has(int(e["uid"])) else TO_LOST
	for e in s["bags"]:
		want[int(e["uid"])] = TO_RECOVER if String(e["kind"]) == L.LOAN else (TO_RACK if won else TO_LOST)
	for e in s.get("ground", []):
		want[int(e["uid"])] = TO_GROUND
	for e in s["off"]:
		want[int(e["uid"])] = TO_LEFT
	return want
#endregion


#region checking a finished trip
## The differences for trip [param n] (all must be empty): lent minus accounted (taken back, returned at once, left on
## the map), accounted minus lent, items of the trip with no destination, any lent uid in the warehouse, rack, codex
## or lost copies, any own bag (first gift or bought) taken back, any trip lent twice, settled rows that differ from
## the rules.
static func diff(acc: Dictionary, n: int, rows: Array = [], want: Dictionary = {}) -> Dictionary:
	var lent := {}
	var issued := 0
	for rec in acc["issues"]:
		if int(rec["trip"]) != n:
			continue
		issued += 1
		for e in rec["loans"]:
			lent[int(e["uid"])] = true
		for e in rec["left"]:
			lent[int(e["uid"])] = true
	var back := {}
	var twice: Array = []
	for e in acc["back"]:
		if int(e["trip"]) != n:
			continue
		if back.has(int(e["uid"])):
			twice.append(int(e["uid"]))
		back[int(e["uid"])] = true
	var out := {"lent_not_back": [], "back_not_lent": [], "loan_kept": [], "own_taken": [], "issued_twice": [],
		"back_twice": twice, "rows_off": []}
	for uid in lent:
		if not back.has(uid):
			out["lent_not_back"].append(uid)
	for uid in back:
		if not lent.has(uid):
			out["back_not_lent"].append(uid)
	for list in ["rack", "store", "home", "lost"]:
		for e in acc[list]:
			if int(e["uid"]) >= L.LOAN_UID:
				out["loan_kept"].append([list, int(e["uid"])])
	for uid in acc["codex_log"]:
		if int(uid) >= L.LOAN_UID:
			out["loan_kept"].append(["codex", int(uid)])
	for e in acc["back"]:
		if int(e["uid"]) < L.LOAN_UID:
			out["own_taken"].append(int(e["uid"]))
	if issued > 1:
		out["issued_twice"].append(n)
	for r in rows:
		if String(want.get(int(r["uid"]), "")) != String(r["to"]):
			out["rows_off"].append(int(r["uid"]))
	if rows.size() != want.size():
		out["rows_off"].append(-1)
	return out


static func diff_empty(d: Dictionary) -> bool:
	for k in d:
		if not (d[k] as Array).is_empty():
			return false
	return true
#endregion
