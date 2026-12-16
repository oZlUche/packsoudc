## P07-L2-08: a "pick it up on the way back" practice on the sample map ([P07ScavengerReturnMaps]); the rules are
## [P07ScavengerReturn], the cards [P07ScavengerReturnCards].
##
## The practice owns its map, travel and clock, one ground per node (the game's [ItemStash]: what is left there stays
## with the node), a bag (what is carried) and a record kept next to them: what was judged where this chapter and how
## it went, the hits, what each card did, every item found and where it went since, the walk that is under way, a
## choice that waits, a log. Nothing here touches a run, the account, files, the global random stream or the item
## counter (found items take temporary uids; the global counter is handed back).
##
## A found item is written down (identity, place, counts) before it is shown; then it lands on that node's ground
## (never straight into the bag). With no room on the ground, or a forced encounter first, the same items wait and
## land later; a load does the same. A multi-step walk stops where something landed (the rest of the route kept,
## one key goes on); with stopping off it only marks the place.
class_name P07ScavengerReturnPractice
extends RefCounted

const R := preload("res://core/run/faith/p07_scavenger_return.gd")
const M := preload("res://core/run/faith/p07_scavenger_return_maps.gd")
const K := preload("res://core/run/faith/p07_scavenger_return_cards.gd")

const SEED := 20261216
## Item uids found items take (the global counter is handed back)
const UID_BASE := 1_930_000_000
const FIGHTS: Array[StringName] = [&"battle", &"elite", &"core"]

#region refusals of an action
const X_OK := ""
const X_NO_ROAD := "no_road"
const X_PENDING := "pending"          # a choice waits (one more try, or what to do with a batch)
const X_HELD := "held"                # a forced encounter is under way
const X_NO_PENDING := "no_pending"
const X_NOT_HELD := "not_held"        # a card asked for is not held
const X_FULL := "full"                # three hits this chapter: the pocket is off
const X_NO_SWAP := "no_swap"          # no common material at the batch's highest tier
const X_NO_SPLIT := "no_split"        # not a green find of this batch, or no two whites fit the price
const X_ONE_WAY := "one_way"          # a swapped or split batch is not changed again
const X_NOT_HERE := "not_here"        # the item is not on the ground you stand on
const X_NOT_CARRIED := "not_carried"
const X_NO_ROOM := "no_room"          # the ground has no room
const X_NO_WALK := "no_walk"
#endregion

var map_key := M.LOOP
var seed_base := SEED
var world: Dictionary = {}
var record: Dictionary = {}
## The five qual slots: [{slot, card, prefer?}] ([P07ScavengerReturnCards])
var picks: Array = []
var faithless := true
## Reduced motion (the setting): found items are placed, not dropped
var reduced := false
## The pool this sample draws from ({class: [[white], [green]]})
var pool: Dictionary = {}
var ground_cap := 0
## Every found item that still exists: uid → [ItemInstance]
var things: Dictionary = {}
## node id → [ItemStash] (this chapter's map)
var grounds: Dictionary = {}
var bag: ItemStash = null


static func open(key: String = M.LOOP, cards: Array = [], opts: Dictionary = {}) -> P07ScavengerReturnPractice:
	var p := P07ScavengerReturnPractice.new()
	p.map_key = key if M.ALL.has(key) else M.LOOP
	p.seed_base = int(opts.get("seed", SEED))
	p.faithless = bool(opts.get("faithless", true))
	p.reduced = bool(opts.get("reduced", false))
	p.pool = M.pool_of(p.map_key)
	p.ground_cap = M.ground_cap(p.map_key)
	p.world = M.world(1)
	p.bag = ItemStash.new(-2, 0)
	p.record = new_record()
	for c in cards:
		if c is Dictionary:
			K.take(p.picks, String(c.get("card", "")), p.faithless, String(c.get("prefer", "")))
		else:
			K.take(p.picks, String(c), p.faithless)
	p._log({"act": "open", "map": p.map_key, "held": p.held(), "pool": R.pool_size(p.pool)})
	return p


static func new_record() -> Dictionary:
	return {
		"chapter": 1, "judged": {}, "hits": {}, "misses": {}, "returns": {},
		"p2": {"count": {}, "stored": 0, "redeemed": {}, "got": 0, "used": 0, "full": 0},
		"p4": {}, "battles": [], "batches": [], "trace": {}, "waiting": {}, "marks": [],
		"pending": {}, "after": {}, "walk": {"route": [], "stop": true}, "pocket": false, "encounters": [],
		"next_uid": UID_BASE, "log": [],
	}


#region the world
func graph() -> MapGraph:
	return world["graph"]


func travel() -> MapTravel:
	return world["travel"]


func origin_of(id: int) -> String:
	return String((world["origins"] as Dictionary).get(id, "special"))


func here() -> int:
	return travel().current_id


func chapter() -> int:
	return int(record["chapter"])


func clock() -> int:
	return travel().clock.total


func held() -> Array[String]:
	return K.held_of(picks)


func holds(card: String) -> bool:
	return held().has(card)


func prefer() -> String:
	return K.prefer_of(picks)


## Take a card at the next qual slot; "" = taken
func take(card: String, prefer_cls: String = "") -> String:
	var at := K.next_slot(picks)
	var why := K.take(picks, card, faithless, prefer_cls)
	if why == "":
		_log({"act": "take", "slot": at, "card": card, "prefer": prefer_cls})
	return why


func key_of(id: int, c: int = -1) -> String:
	return "%d:%d" % [chapter() if c < 0 else c, id]


func hits(c: int = -1) -> int:
	return int((record["hits"] as Dictionary).get(str(chapter() if c < 0 else c), 0))


func judged_of(id: int) -> Dictionary:
	return (record["judged"] as Dictionary).get(key_of(id), {})


func ground_of(id: int) -> ItemStash:
	if not grounds.has(id):
		grounds[id] = ItemStash.new(id, ground_cap)
	return grounds[id]


func pending() -> Dictionary:
	return record["pending"]


func busy_why() -> String:
	if not pending().is_empty():
		return X_PENDING
	if travel().is_holding():
		return X_HELD
	return X_OK
#endregion


#region moving
## What entering [param id] from here would be: {why (road), judge (why it is or is not judged), walked}
func look(id: int) -> Dictionary:
	var intent := MapNavigator.resolve_step(graph(), here(), id)
	if intent == null:
		return {"why": X_NO_ROAD, "judge": "", "walked": false}
	var walked := intent.kind == MoveIntent.STEP
	return {"why": X_OK, "walked": walked, "judge": R.judge_why(origin_of(id), walked, travel().arrivals.has(id),
		not judged_of(id).is_empty(), hits(), id == M.start_id())}


## One step to a neighbour. [param opts] pocket = 07S4 for this judgement. Returns {why, id, time, judge, landed,
## pending, held}
func step_to(id: int, opts: Dictionary = {}) -> Dictionary:
	var out := {"why": busy_why(), "id": id, "time": 0, "judge": "", "landed": 0, "pending": false, "held": false}
	if String(out["why"]) != X_OK:
		return out
	var intent := MapNavigator.resolve_step(graph(), here(), id)
	if intent == null:
		out["why"] = X_NO_ROAD
		return out
	if bool(opts.get("pocket", false)):
		var pw := arm_pocket(true)
		if pw != X_OK:
			out["why"] = pw
			return out
	return _move(intent, out)


## A forced move (an event pushes you): never judged
func force_to(id: int) -> Dictionary:
	var out := {"why": busy_why(), "id": id, "time": 0, "judge": "", "landed": 0, "pending": false, "held": false}
	if String(out["why"]) != X_OK:
		return out
	if not graph().has_node(id) or id == here():
		out["why"] = X_NO_ROAD
		return out
	return _move(MoveIntent.teleport(here(), id, 0), out)


func _move(intent: MoveIntent, out: Dictionary) -> Dictionary:
	var id := intent.to_id
	var seen := travel().arrivals.has(id)
	var was_new := graph().get_node(id).state == MapNode.State.UNVISITED
	var t0 := clock()
	travel().apply(intent)
	var walked := intent.kind == MoveIntent.STEP
	_log({"act": "step", "from": intent.from_id, "to": id, "kind": String(intent.kind), "time": clock() - t0})
	var why := R.judge_why(origin_of(id), walked, seen, not judged_of(id).is_empty(), hits(), id == M.start_id())
	out["judge"] = why
	if walked and seen and origin_of(id) == "pool":
		_returned(id)
	if was_new:
		graph().get_node(id).state = MapNode.State.VISITED
		if FIGHTS.has(graph().get_node(id).type) and not travel().is_holding():
			_fight(id)
	var land0 := _landed_count()
	if why == R.J_OK:
		_judge(id, travel().is_holding())
	else:
		_log({"act": "pass", "id": id, "why": why})
	out["time"] = clock() - t0
	out["landed"] = _landed_count() - land0
	out["pending"] = not pending().is_empty()
	out["held"] = travel().is_holding()
	return out


## Wait in place: time goes by, nothing is judged
func wait(actions: int) -> Dictionary:
	var why := busy_why()
	if why == X_OK and actions > 0:
		travel().wait(actions)
		_log({"act": "wait", "at": here(), "time": actions})
	return {"why": why, "time": actions if why == X_OK else 0}


## 07P4: a first walking return to a normal node this chapter (counted while the card is held, at most 6)
func _returned(id: int) -> void:
	var c := str(chapter())
	var rets: Array = (record["returns"] as Dictionary).get(c, [])
	if rets.has(id):
		return
	rets.append(id)
	(record["returns"] as Dictionary)[c] = rets
	if not holds(K.P4):
		return
	var pts: Array = (record["p4"] as Dictionary).get(c, [])
	if pts.size() < int(R.NUMBERS["p4_max"]):
		pts.append(id)
		(record["p4"] as Dictionary)[c] = pts
		_log({"act": "old_ground", "id": id, "points": pts.size(), "shield": shield_now()})


## 07P4: the opening shield a fight gets now
func shield_now() -> int:
	if not holds(K.P4):
		return 0
	return R.old_ground_shield(((record["p4"] as Dictionary).get(str(chapter()), []) as Array).size())


func _fight(id: int) -> void:
	var row := {"chapter": chapter(), "id": id, "shield": shield_now()}
	(record["battles"] as Array).append(row)
	_log({"act": "fight", "id": id, "shield": int(row["shield"])})
#endregion


#region the judgement
## 07S4: arm the pocket for the next judgement (pays then, not now). [param on] false = disarm
func arm_pocket(on: bool) -> String:
	if on and not holds(K.S4):
		return X_NOT_HELD
	if on and hits() >= R.MAX_HITS:
		return X_FULL
	record["pocket"] = on
	return X_OK


func _judge(id: int, hold: bool) -> void:
	var k := key_of(id)
	var pocket := bool(record["pocket"]) and holds(K.S4)
	if pocket:
		travel().wait(1, &"pocket")
		record["pocket"] = false
	var chance := R.chance_of(pocket)
	var hit := R.roll(R.stream(seed_base, chapter(), id, "first"), chance)
	(record["judged"] as Dictionary)[k] = {"id": id, "chapter": chapter(), "result": "", "pocket": pocket, "chance": chance, "again": ""}
	_log({"act": "judge", "id": id, "chance": chance, "pocket": pocket, "hit": hit, "hold": hold})
	if hit:
		_hit(id, hold)
	elif holds(K.S2) and hold:
		record["after"] = {"kind": "again", "node": id}     # the empty return is shown once the encounter is over
	elif holds(K.S2):
		record["pending"] = {"kind": "again", "node": id, "hold": false}
	else:
		_miss(id)


## 07S2: pay 1 time, one more try at 20% (the same return; a miss is not tried again)
func again() -> Dictionary:
	var p := pending()
	if String(p.get("kind", "")) != "again":
		return {"why": X_NO_PENDING}
	var id := int(p["node"])
	record["pending"] = {}
	travel().wait(1, &"again")
	var hit := R.roll(R.stream(seed_base, chapter(), id, "again"), R.AGAIN_CHANCE)
	(judged_of(id))["again"] = "hit" if hit else "miss"
	_log({"act": "again", "id": id, "hit": hit})
	var land0 := _landed_count()
	if hit:
		_hit(id, bool(p.get("hold", false)))
	else:
		_miss(id)
	return {"why": X_OK, "hit": hit, "landed": _landed_count() - land0}


## Let the empty return be
func pass_again() -> Dictionary:
	var p := pending()
	if String(p.get("kind", "")) != "again":
		return {"why": X_NO_PENDING}
	record["pending"] = {}
	_miss(int(p["node"]))
	return {"why": X_OK}


func _miss(id: int) -> void:
	var c := str(chapter())
	(judged_of(id))["result"] = "miss"
	var ms: Array = (record["misses"] as Dictionary).get(c, [])
	ms.append(id)
	(record["misses"] as Dictionary)[c] = ms
	_log({"act": "miss", "id": id})
	if not holds(K.P2):
		return
	var p2: Dictionary = record["p2"]
	var n := int((p2["count"] as Dictionary).get(c, 0)) + 1
	(p2["count"] as Dictionary)[c] = n
	if n % int(R.NUMBERS["p2_misses"]) != 0:
		return
	if int(p2["stored"]) < int(R.NUMBERS["p2_store"]):
		p2["stored"] = int(p2["stored"]) + 1
		p2["got"] = int(p2["got"]) + 1
		_log({"act": "store", "id": id})
	else:
		p2["full"] = int(p2["full"]) + 1
		_log({"act": "store_full", "id": id})


func _hit(id: int, hold: bool) -> void:
	var c := str(chapter())
	var drawn := R.draw_batch(pool, R.stream(seed_base, chapter(), id, "batch"), prefer())
	if drawn.is_empty():
		(judged_of(id))["result"] = "empty"     # nothing to find: no hit spent, the node stays checked
		_log({"act": "empty", "id": id})
		return
	(record["hits"] as Dictionary)[c] = hits() + 1
	(judged_of(id))["result"] = "hit"
	var uids: Array = []
	for d in drawn:
		uids.append(_make(String(d["id"]), id, "found"))
	var p2: Dictionary = record["p2"]
	var redeemed := int((p2["redeemed"] as Dictionary).get(c, 0))
	if holds(K.P2) and int(p2["stored"]) > 0 and redeemed < int(R.NUMBERS["p2_redeem"]):
		var whites: Array = (pool[R.C_CRAFT] as Array)[0]
		if not whites.is_empty():
			var rng := R.stream(seed_base, chapter(), id, "reserve")
			uids.append(_make(String(whites[rng.randi_range(0, whites.size() - 1)]), id, "reserve"))
			p2["stored"] = int(p2["stored"]) - 1
			p2["used"] = int(p2["used"]) + 1
			(p2["redeemed"] as Dictionary)[c] = redeemed + 1
			_log({"act": "redeem", "id": id, "uid": int(uids.back())})
	var n := (record["batches"] as Array).size()
	var row := {"n": n, "chapter": chapter(), "node": id, "uids": uids, "state": "new", "swap": "", "split": []}
	(record["batches"] as Array).append(row)
	_log({"act": "hit", "id": id, "uids": uids.duplicate(), "hits": hits()})
	if hold:
		row["state"] = "held"     # shown (and chosen over) once the encounter is over
	elif _can_choose(n):
		row["state"] = "choose"
		record["pending"] = {"kind": "batch", "batch": n, "hold": false}
	else:
		_land(n)


## 07S1 or 07S3 has something to offer on batch [param n]
func _can_choose(n: int) -> bool:
	return (holds(K.S1) and swap_offer(n) != "") or (holds(K.S3) and not split_offers(n).is_empty())


## A new found item (temporary uid), written down before it is shown
func _make(def_id: String, node: int, how: String, from_uid: int = -1) -> int:
	var def := M.items().get_def(StringName(def_id))
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = int(record["next_uid"])
	var inst := ItemInstance.create(def)
	record["next_uid"] = ItemInstance._next_uid
	ItemInstance._next_uid = saved
	things[inst.uid] = inst
	var row := {"uid": inst.uid, "id": def_id, "cls": R.class_of(def), "rarity": def.rarity, "chapter": chapter(), "node": node,
		"how": how, "where": "found:%d" % node, "path": ["found:%d" % node]}
	if from_uid >= 0:
		row["from"] = from_uid
	(record["trace"] as Dictionary)[str(inst.uid)] = row
	return inst.uid
#endregion


#region a batch before it lands (07S1 / 07S3)
func batch(n: int) -> Dictionary:
	var all: Array = record["batches"]
	return all[n] if n >= 0 and n < all.size() else {}


func _rows_of(n: int) -> Array:
	var out: Array = []
	for u in batch(n).get("uids", []):
		out.append((record["trace"] as Dictionary)[str(int(u))])
	return out


## 07S1: what the batch could be swapped for ("" = nothing at its highest tier)
func swap_offer(n: int) -> String:
	var b := batch(n)
	if b.is_empty():
		return ""
	return R.swap_for(_rows_of(n), pool, R.stream(seed_base, int(b["chapter"]), int(b["node"]), "swap:%d" % n))


## 07S3: {uid of a green find: [white id, white id]}
func split_offers(n: int) -> Dictionary:
	var out := {}
	var b := batch(n)
	for row in _rows_of(n):
		if int(row["rarity"]) != 1:
			continue
		var price := R.sell_of(M.items().get_def(StringName(String(row["id"]))), M.econ())
		var pair := R.split_for(String(row["cls"]), price, pool, M.items(), M.econ(),
			R.stream(seed_base, int(b["chapter"]), int(b["node"]), "split:%d" % int(row["uid"])))
		if not pair.is_empty():
			out[int(row["uid"])] = pair
	return out


func _batch_wait() -> int:
	var p := pending()
	return int(p["batch"]) if String(p.get("kind", "")) == "batch" else -1


## Keep the batch as it is
func keep_batch() -> Dictionary:
	var n := _batch_wait()
	if n < 0:
		return {"why": X_NO_PENDING}
	return {"why": X_OK, "landed": _after_choice(n, "kept")}


## 07S1: the whole batch for one common material of its highest tier (the new one is not changed again)
func swap_batch() -> Dictionary:
	var n := _batch_wait()
	if n < 0:
		return {"why": X_NO_PENDING}
	if not holds(K.S1):
		return {"why": X_NOT_HELD}
	var id := swap_offer(n)
	if id == "":
		return {"why": X_NO_SWAP}
	var b := batch(n)
	var gone: Array = b["uids"]
	for u in gone:
		_gone(int(u), "swapped")
	var nu := _make(id, int(b["node"]), "swap")
	b["uids"] = [nu]
	b["swap"] = id
	b["gave"] = gone.duplicate()
	_log({"act": "swap", "batch": n, "gave": gone.duplicate(), "uid": nu})
	return {"why": X_OK, "uid": nu, "landed": _after_choice(n, "swapped")}


## 07S3: one green find for two whites of its class (not swapped after)
func split_item(uid: int) -> Dictionary:
	var n := _batch_wait()
	if n < 0:
		return {"why": X_NO_PENDING}
	if not holds(K.S3):
		return {"why": X_NOT_HELD}
	var offers := split_offers(n)
	if not offers.has(uid):
		return {"why": X_NO_SPLIT}
	var b := batch(n)
	var uids: Array = b["uids"]
	var at := uids.find(uid)
	_gone(uid, "split")
	var made: Array = []
	for id in offers[uid]:
		made.append(_make(String(id), int(b["node"]), "split", uid))
	uids.remove_at(at)
	for i in made.size():
		uids.insert(at + i, made[i])
	b["split"] = [uid, made.duplicate()]
	_log({"act": "split", "batch": n, "gave": uid, "uids": made.duplicate()})
	return {"why": X_OK, "uids": made, "landed": _after_choice(n, "split")}


func _after_choice(n: int, state: String) -> int:
	var hold := bool(pending().get("hold", false))
	record["pending"] = {}
	var b := batch(n)
	b["choice"] = state
	if hold and travel().is_holding():
		b["state"] = "held"
		return 0
	var land0 := _landed_count()
	_land(n)
	return _landed_count() - land0


func _gone(uid: int, how: String) -> void:
	var row: Dictionary = (record["trace"] as Dictionary)[str(uid)]
	row["where"] = "gone:" + how
	(row["path"] as Array).append(row["where"])
	things.erase(uid)
#endregion


#region landing, the ground and the bag
## Land a batch on its node's ground; what finds no room waits for room (same items)
func _land(n: int) -> void:
	var b := batch(n)
	var node := int(b["node"])
	var g := ground_of(node)
	var plan := R.land_plan((b["uids"] as Array).size(), g.cell_norm.x, reduced)
	var landed: Array = []
	for i in (b["uids"] as Array).size():
		var u := int(b["uids"][i])
		if g.is_full():
			_wait_for_room(node, u)
			continue
		var at: Dictionary = plan[i]
		_put_down(node, u, at["spot"], bool(at["fall"]))
		landed.append({"uid": u, "spot": [snappedf((at["spot"] as Vector2).x, 0.0001), (at["spot"] as Vector2).y], "delay": float(at["delay"]), "fall": bool(at["fall"])})
	b["state"] = "landed"
	b["landed"] = landed
	if not landed.is_empty() or (record["waiting"] as Dictionary).has(str(node)):
		var marks: Array = record["marks"]
		if not marks.has(node):
			marks.append(node)
	_log({"act": "land", "batch": n, "node": node, "uids": b["uids"].duplicate(), "landed": landed.size()})


func _put_down(node: int, u: int, spot: Vector2, fall: bool) -> void:
	var g := ground_of(node)
	var inst: ItemInstance = things[u]
	g.insert(inst, -1, spot if ItemStash.has_spot_value(spot) else g.next_free_spot(inst))
	g.landing_from[u] = fall
	_where(u, "ground:%d" % node)


func _wait_for_room(node: int, u: int) -> void:
	var w: Array = (record["waiting"] as Dictionary).get(str(node), [])
	w.append(u)
	(record["waiting"] as Dictionary)[str(node)] = w
	_where(u, "waiting:%d" % node)


## Land what waits at [param node] while there is room (in the order it came)
func _settle(node: int) -> int:
	var w: Array = (record["waiting"] as Dictionary).get(str(node), [])
	var n := 0
	while not w.is_empty() and not ground_of(node).is_full():
		var u := int(w.pop_front())
		_put_down(node, u, ItemStash.NO_SPOT, not reduced)
		n += 1
	if w.is_empty():
		(record["waiting"] as Dictionary).erase(str(node))
	if n > 0:
		_log({"act": "settle", "node": node, "landed": n})
	return n


func _where(u: int, at: String) -> void:
	var row: Dictionary = (record["trace"] as Dictionary)[str(u)]
	row["where"] = at
	(row["path"] as Array).append(at)


func _landed_count() -> int:
	var n := 0
	for b in record["batches"]:
		n += (b.get("landed", []) as Array).size()
	return n


## Pick an item up from the ground you stand on (only there: the note cannot take it from afar)
func pick(uid: int) -> String:
	var g := ground_of(here())
	if not g.has_item(uid):
		return X_NOT_HERE
	var inst := g.remove(uid)
	bag.insert(inst)
	if (record["trace"] as Dictionary).has(str(uid)):
		_where(uid, "bag")
	_log({"act": "pick", "uid": uid, "at": here()})
	_settle(here())
	return X_OK


## Put an item down on the ground you stand on
func put(uid: int) -> String:
	if not bag.has_item(uid):
		return X_NOT_CARRIED
	if ground_of(here()).is_full():
		return X_NO_ROOM
	var inst := bag.remove(uid)
	var g := ground_of(here())
	g.insert(inst, -1, g.next_free_spot(inst))
	g.landing_from[uid] = false
	if (record["trace"] as Dictionary).has(str(uid)):
		_where(uid, "ground:%d" % here())
	_log({"act": "put", "uid": uid, "at": here()})
	return X_OK


## A forced encounter is set on [param id]: the next arrival there holds until it is over
func set_encounter(id: int, on: bool = true) -> void:
	var e: Array = record["encounters"]
	if on and not e.has(id):
		e.append(id)
	elif not on:
		e.erase(id)
	_gate()


func _gate() -> void:
	var e: Array = record["encounters"]
	travel().arrival_gate = func(intent: MoveIntent, _first: bool) -> bool: return e.has(intent.to_id)


## The forced encounter is over: the node is entered, what was found there is shown now
func end_encounter() -> Dictionary:
	if not travel().is_holding():
		return {"why": X_NO_PENDING}
	if not pending().is_empty():
		return {"why": X_PENDING}
	var id := int((travel().held["intent"] as MoveIntent).to_id)
	travel().finish_arrival()
	(record["encounters"] as Array).erase(id)
	var land0 := _landed_count()
	_log({"act": "encounter_over", "id": id})
	var after: Dictionary = record["after"]
	if String(after.get("kind", "")) == "again":
		record["after"] = {}
		record["pending"] = {"kind": "again", "node": int(after["node"]), "hold": false}
		_log({"act": "after", "id": id, "what": "again"})
	for b in record["batches"]:
		if int(b["node"]) == id and String(b["state"]) == "held":
			var n := int(b["n"])
			if _can_choose(n):
				b["state"] = "choose"
				record["pending"] = {"kind": "batch", "batch": n, "hold": false}
				_log({"act": "after", "id": id, "what": "choose"})
			else:
				_land(n)
	return {"why": X_OK, "landed": _landed_count() - land0}
#endregion


#region the bag (07P3)
## Own finds (found by scavenging, swapped or split) still carried: [{uid, weight}]
func own_carried() -> Array:
	var out: Array = []
	for inst in bag.items():
		var u := (inst as ItemInstance).uid
		if (record["trace"] as Dictionary).has(str(u)):
			out.append({"uid": u, "weight": ItemWeight.of((inst as ItemInstance).def)})
	return out


func cuts() -> Dictionary:
	return R.light_cuts(own_carried()) if holds(K.P3) else {}


## What the bag weighs to move (07P3 cuts taken off)
func move_weight() -> int:
	var w := 0
	for inst in bag.items():
		w += ItemWeight.of((inst as ItemInstance).def)
	for u in cuts():
		w -= int(cuts()[u])
	return w
#endregion


#region a multi-step walk
## The route to [param to]: the shortest by time, middle nodes only through reached ones (the map screen's rule);
## [] = a neighbour or no road
func walk_path(to: int) -> Array[int]:
	var out: Array[int] = []
	var g := graph()
	var from := here()
	if not g.has_node(to) or to == from:
		return out
	var cost := {from: 0}
	var prev := {}
	var frontier: Array[int] = [from]
	while not frontier.is_empty():
		var best := 0
		for i in frontier.size():
			if int(cost[frontier[i]]) < int(cost[frontier[best]]):
				best = i
		var at: int = frontier.pop_at(best)
		if at == to:
			break
		if at != from and not g.get_node(at).is_visited():
			continue
		for nb in MapNavigator.available_moves(g, at):
			var intent := MapNavigator.resolve_step(g, at, nb)
			if intent == null:
				continue
			var c := int(cost[at]) + maxi(1, intent.action_cost)
			if not cost.has(nb) or c < int(cost[nb]):
				cost[nb] = c
				prev[nb] = at
				if not frontier.has(nb):
					frontier.append(nb)
	if not prev.has(to):
		return out
	var back := to
	while back != from:
		out.push_front(back)
		back = int(prev[back])
	return out


## Walk to [param to] step by step; [param stop] = stop where something landed (the rest of the route kept)
func walk_to(to: int, stop: bool = true) -> Dictionary:
	var why := busy_why()
	if why != X_OK:
		return {"why": why}
	var route := walk_path(to)
	if route.is_empty():
		return {"why": X_NO_ROAD}
	record["walk"] = {"route": route.duplicate(), "stop": stop, "to": to}
	_log({"act": "walk", "to": to, "route": route.duplicate(), "stop": stop})
	return walk_on()


## Go on along the kept route
func walk_on() -> Dictionary:
	var w: Dictionary = record["walk"]
	var route: Array = w["route"]
	if route.is_empty():
		return {"why": X_NO_WALK}
	var steps: Array = []
	while not route.is_empty():
		var r := step_to(int(route.pop_front()))
		steps.append(r)
		if String(r["why"]) != X_OK:
			route.clear()
			break
		if bool(r["pending"]) or bool(r["held"]) or (bool(w["stop"]) and int(r["landed"]) > 0):
			break
	return {"why": X_OK, "steps": steps, "left": route.duplicate(), "at": here()}


## Stop the walk where you are (what is not reached yet is not judged)
func stop_walk() -> bool:
	var route: Array = record["walk"]["route"]
	if route.is_empty():
		return false
	_log({"act": "walk_stop", "at": here(), "left": route.duplicate()})
	route.clear()
	return true


func walking() -> bool:
	return not (record["walk"]["route"] as Array).is_empty()
#endregion


#region chapters, save and load
## The next chapter: another map; what lies on this map's grounds stays behind; the bag goes on
func next_chapter() -> Dictionary:
	var why := busy_why()
	if why != X_OK:
		return {"why": why}
	for node in grounds:
		for inst in (grounds[node] as ItemStash).items():
			var u := (inst as ItemInstance).uid
			if (record["trace"] as Dictionary).has(str(u)):
				_where(u, "left:%d:%d" % [chapter(), int(node)])
			things.erase(u)
	for node in record["waiting"]:
		for u in record["waiting"][node]:
			_where(int(u), "left:%d:%s" % [chapter(), String(node)])
			things.erase(int(u))
	record["waiting"] = {}
	record["marks"] = []
	grounds = {}
	record["chapter"] = chapter() + 1
	record["pocket"] = false
	record["walk"] = {"route": [], "stop": bool(record["walk"]["stop"])}
	record["encounters"] = []
	world = M.world(chapter())
	_gate()
	_log({"act": "chapter", "chapter": chapter()})
	return {"why": X_OK}


func to_dict() -> Dictionary:
	var ground_rows := {}
	for node in grounds:
		var g: ItemStash = grounds[node]
		var rows: Array = []
		for inst in g.items():
			var u := (inst as ItemInstance).uid
			var s := g.spot_of(u)
			rows.append([u, s.x, s.y])
		if not rows.is_empty():
			ground_rows[str(node)] = rows
	var bag_rows: Array = []
	for inst in bag.items():
		bag_rows.append((inst as ItemInstance).to_dict())
	var thing_rows := {}
	for u in things:
		thing_rows[str(u)] = (things[u] as ItemInstance).to_dict()
	return {"map": map_key, "seed": seed_base, "faithless": faithless, "reduced": reduced, "picks": picks.duplicate(true),
		"graph": graph().to_dict(), "travel": travel().to_dict(), "record": record.duplicate(true),
		"things": thing_rows, "grounds": ground_rows, "bag": bag_rows}


static func restore(d: Dictionary) -> P07ScavengerReturnPractice:
	var p := P07ScavengerReturnPractice.new()
	p.map_key = String(d.get("map", M.LOOP))
	p.seed_base = int(d.get("seed", SEED))
	p.faithless = bool(d.get("faithless", true))
	p.reduced = bool(d.get("reduced", false))
	p.pool = M.pool_of(p.map_key)
	p.ground_cap = M.ground_cap(p.map_key)
	for row in d.get("picks", []):
		var r := {"slot": int(row["slot"]), "card": String(row["card"])}
		if row.has("prefer"):
			r["prefer"] = String(row["prefer"])
		p.picks.append(r)
	p.world = M.world(1, {"graph": d["graph"], "travel": d["travel"]})
	p.record = _norm(d.get("record", {}))
	var it := M.items()
	for k in d.get("things", {}):
		var inst := ItemInstance.from_dict(d["things"][k], it)
		if inst != null:
			p.things[inst.uid] = inst
	p.bag = ItemStash.new(-2, 0)
	for row in d.get("bag", []):
		var inst := ItemInstance.from_dict(row, it)
		if inst != null:
			p.bag.insert(inst)
	for k in d.get("grounds", {}):
		var node := int(String(k))
		for row in d["grounds"][k]:
			var u := int(row[0])
			if p.things.has(u):
				var g := p.ground_of(node)
				g.insert(p.things[u], -1, Vector2(float(row[1]), float(row[2])))
				g.landing_from[u] = false     # it lay there already: no fall after a load
	for inst in p.bag.items():
		p.things[(inst as ItemInstance).uid] = inst
	p._gate()
	for node in (p.record["waiting"] as Dictionary).keys():
		p._settle(int(String(node)))
	return p


## A record read back from JSON: whole numbers back to int (the chances, delays and spots stay floats)
static func _norm(r0: Dictionary) -> Dictionary:
	var r := new_record()
	for k in r0:
		r[k] = _whole(r0[k], String(k))
	return r


const FLOAT_KEYS: Array[String] = ["chance", "delay", "spot"]


static func _whole(v: Variant, key: String = "") -> Variant:
	if FLOAT_KEYS.has(key):
		return v
	if v is float and is_equal_approx(v, roundf(v)):
		return int(v)
	if v is Array:
		var out: Array = []
		for x in v:
			out.append(_whole(x))
		return out
	if v is Dictionary:
		var out := {}
		for k in v:
			out[k] = _whole(v[k], String(k))
		return out
	return v


func _log(line: Dictionary) -> void:
	line["t"] = clock() if not world.is_empty() else 0
	line["chapter"] = chapter() if record.has("chapter") else 1
	(record["log"] as Array).append(line)
#endregion
