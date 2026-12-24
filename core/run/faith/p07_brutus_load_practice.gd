## P07-L2-10: a "when to drop the load" practice on the sample map ([P07BrutusLoadMaps]); the rules are
## [P07BrutusLoad], the cards [P07BrutusLoadCards].
##
## The practice owns its map, travel and clock, a ground per node of this chapter's map (what you put down stays
## there), what is carried, a gold purse and a record kept next to them: 03P2's count, store and cuts cashed per
## chapter, each card use, each fight's weight and opening shield, and a log. Nothing here touches a run, the account,
## files, the global random stream or the item counter: goods are named by key, never made into items.
##
## A move is billed by [method P07BrutusLoad.bill] first (hard cap, card refusals, fee, cuts) and only then made: the
## travel spends the billed time (its own load multiplier stays 1, the bill has it already). A refused bill changes
## nothing. A preview ([method look]) never changes anything either.
class_name P07BrutusLoadPractice
extends RefCounted

const R := preload("res://core/run/faith/p07_brutus_load.gd")
const M := preload("res://core/run/faith/p07_brutus_load_maps.gd")
const K := preload("res://core/run/faith/p07_brutus_load_cards.gd")

const GOLD := 10                     # the sample purse
const FIGHTS: Array[StringName] = [&"battle", &"elite", &"core"]

#region refusals of an action besides the bill's
const X_OK := ""
const X_NO_ROAD := "no_road"
const X_NOT_CARRIED := "not_carried"
const X_NOT_HERE := "not_here"
const X_BAD := "bad"
#endregion

## Sample routes over the same goods: [action, arg]. "drop" / "pick" a good here, "step" to a node, "wait" n
const ROUTE_CARRY := "carry"
const ROUTE_LIGHT := "light"
const ROUTES := {
	ROUTE_CARRY: [["drop", "keg"], ["step", 1], ["step", 2], ["step", 3], ["step", 6]],
	ROUTE_LIGHT: [["drop", "maul"], ["drop", "plate"], ["drop", "tower"], ["drop", "keg"], ["drop", "mortar"],
		["drop", "cabbage"], ["step", 4], ["step", 5], ["step", 9], ["step", 8], ["step", 4], ["step", 0],
		["pick", "maul"], ["pick", "plate"], ["pick", "tower"], ["pick", "mortar"], ["pick", "cabbage"],
		["step", 1], ["step", 2], ["step", 3], ["step", 6]],
}
const ROUTE_KEYS: Array[String] = [ROUTE_CARRY, ROUTE_LIGHT]
## Variants: no card, the cards held but never asked, the cards held and used where they help
const NONE := "none"
const HOLD := "hold"
const USE := "use"
const VARIANTS: Array[String] = [NONE, HOLD, USE]

var cap_key := M.CAP_BRUTUS
var world: Dictionary = {}
var record: Dictionary = {}
## The five qual slots: [{slot, card}] ([P07BrutusLoadCards])
var picks: Array = []
var faithless := true


static func open(cards: Array = [], opts: Dictionary = {}) -> P07BrutusLoadPractice:
	var p := P07BrutusLoadPractice.new()
	p.cap_key = String(opts.get("cap", M.CAP_BRUTUS))
	if not M.CAPS.has(p.cap_key):
		p.cap_key = M.CAP_BRUTUS
	p.faithless = bool(opts.get("faithless", true))
	p.world = M.world(1)
	p.record = new_record(int(opts.get("gold", GOLD)), opts.get("carry", M.all_goods()))
	for c in cards:
		K.take(p.picks, String(c), p.faithless)
	p._log({"act": "open", "cap": p.cap(), "weight": p.weight(), "held": p.held()})
	return p


static func new_record(purse: int, carry: Array) -> Dictionary:
	var keys: Array = []
	for k in carry:
		if M.GOODS.has(String(k)) and not keys.has(String(k)):
			keys.append(String(k))
	return {
		"chapter": 1, "gold": purse, "gold0": purse, "carried": keys, "grounds": {}, "left": [],
		"p2": {"count": 0, "stored": 0, "counted": [], "cashed": {}, "got": 0, "used": 0},
		"uses": [], "fights": [], "moves": [], "peak": 0, "log": [],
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


func gold() -> int:
	return int(record["gold"])


func held() -> Array[String]:
	return K.held_of(picks) if faithless else [] as Array[String]


func holds(card: String) -> bool:
	return held().has(card)


func take(card: String) -> String:
	var at := K.next_slot(picks)
	var why := K.take(picks, card, faithless)
	if why == "":
		_log({"act": "take", "slot": at, "card": card})
	return why


func carried() -> Array:
	return record["carried"]


func cap() -> int:
	return M.cap_of(cap_key)


func weight() -> int:
	return M.weight_of(carried())


func light() -> bool:
	return R.half_light(weight(), cap())


func hard() -> int:
	return R.hard_cap(cap())


## 03P1's opening shield at this weight (0 when the card is not held)
func shield_now() -> int:
	return R.shield_of(weight(), cap()) if holds("03P1") else 0


func p2() -> Dictionary:
	return record["p2"]


func cashed(c: int = -1) -> int:
	return int((p2()["cashed"] as Dictionary).get(str(chapter() if c < 0 else c), 0))


func ground_of(id: int) -> Array:
	return (record["grounds"] as Dictionary).get(str(id), [])
#endregion


#region goods
func drop(key: String) -> String:
	if not carried().has(key):
		return X_NOT_CARRIED
	carried().erase(key)
	var g: Array = ground_of(here()).duplicate()
	g.append(key)
	(record["grounds"] as Dictionary)[str(here())] = g
	_log({"act": "drop", "key": key, "at": here(), "weight": weight()})
	return X_OK


func pick(key: String) -> String:
	var g: Array = ground_of(here()).duplicate()
	if not g.has(key):
		return X_NOT_HERE
	g.erase(key)
	(record["grounds"] as Dictionary)[str(here())] = g
	carried().append(key)
	_log({"act": "pick", "key": key, "at": here(), "weight": weight()})
	return X_OK
#endregion


#region moving
func intent_to(id: int) -> MoveIntent:
	if graph() == null or not graph().has_node(id) or id == here():
		return null
	return MapNavigator.resolve_step(graph(), here(), id)


## The bill a move to [param id] would get. [param opts] s1 / s2 = ask that card; auto = ask each where it helps
## (03S2 is left out when a stored 03P2 cut would be cashed instead)
func look(id: int, opts: Dictionary = {}) -> Dictionary:
	var intent := intent_to(id)
	if intent == null:
		return {"why": X_NO_ROAD, "time": 0, "fee": 0}
	var m := {"kind": "step" if intent.kind == MoveIntent.STEP else "teleport", "base": intent.action_cost,
		"weight": weight(), "cap": cap(), "gold": gold(), "held": held(), "stored": int(p2()["stored"]),
		"cashed": cashed(), "s1": bool(opts.get("s1", false)), "s2": bool(opts.get("s2", false))}
	if bool(opts.get("auto", false)):
		m["s1"] = R.s1_why(held(), m["kind"] == "step", R.extra_of(int(m["base"]), weight(), cap()),
			gold()) == R.W_OK
		var plain := R.bill(m.merged({"s2": false}, true))
		m["s2"] = String(plain["p2"]["why"]) != R.P_OK and R.s2_why(held(), m["kind"] == "step", light(),
			int(m["base"]), gold() - int(plain["fee"])) == R.W_OK
	var b := R.bill(m)
	b["kind"] = String(m["kind"])
	b["to"] = id
	return b


## Make the move (after its bill). Returns the bill plus {counted (why an arrival did or did not count), stored,
## made}
func step_to(id: int, opts: Dictionary = {}) -> Dictionary:
	var b := look(id, opts)
	b["made"] = false
	if String(b["why"]) != R.W_OK:
		_log({"act": "refused", "to": id, "why": String(b["why"]), "weight": weight()})
		return b
	var intent := intent_to(id)
	var walked := intent.kind == MoveIntent.STEP
	var was_light := light()
	var seen := travel().arrivals.has(id)
	var paid := MoveIntent.step(intent.from_id, intent.to_id, int(b["time"])) if walked \
		else MoveIntent.teleport(intent.from_id, intent.to_id, int(b["time"]))
	var from := here()
	travel().action_cost_mult = 1
	if not travel().apply(paid):
		b["why"] = X_NO_ROAD
		return b
	b["made"] = true
	record["gold"] = gold() - int(b["fee"])
	var row := {"chapter": chapter(), "from": from, "to": id, "kind": b["kind"], "base": b["base"], "extra": b["extra"],
		"old": b["old"], "time": b["time"], "fee": b["fee"], "weight": weight()}
	record["peak"] = maxi(int(record["peak"]), weight())
	for card in ["s1", "s2"]:
		if bool(b[card]["asked"]):
			_use("03" + card.to_upper(), from, id, int(b[card]["cut"]), int(R.NUMBERS[card + "_fee"]))
	if String(b["p2"]["why"]) == R.P_OK:
		p2()["stored"] = int(p2()["stored"]) - 1
		p2()["used"] = int(p2()["used"]) + 1
		(p2()["cashed"] as Dictionary)[str(chapter())] = cashed() + 1
		_use("03P2", from, id, int(b["p2"]["cut"]), 0)
	(record["moves"] as Array).append(row)
	var cw := R.count_why(held(), walked, was_light, origin_of(id), seen, int(p2()["stored"]))
	b["counted"] = cw
	if cw == R.C_OK:
		var key := "%d:%d" % [chapter(), id]
		(p2()["counted"] as Array).append(key)
		p2()["count"] = int(p2()["count"]) + 1
		if int(p2()["count"]) >= int(R.NUMBERS["p2_need"]):
			p2()["count"] = 0
			p2()["stored"] = int(p2()["stored"]) + 1
			p2()["got"] = int(p2()["got"]) + 1
	b["stored"] = int(p2()["stored"])
	_log({"act": "step", "from": from, "to": id, "kind": b["kind"], "time": b["time"], "old": b["old"],
		"fee": b["fee"], "p2": String(b["p2"]["why"]), "count": cw, "stored": b["stored"]})
	if not seen and FIGHTS.has(graph().get_node(id).type):
		_fight(id)
	return b


## Wait in place: time goes by; nothing counts, nothing is cashed, no card
func wait(actions: int) -> Dictionary:
	if actions <= 0:
		return {"why": X_BAD, "time": 0}
	travel().wait(actions)
	_log({"act": "wait", "at": here(), "time": actions})
	return {"why": X_OK, "time": actions}


func _use(card: String, from: int, to: int, cut: int, fee: int) -> void:
	(record["uses"] as Array).append({"card": card, "chapter": chapter(), "from": from, "to": to, "cut": cut,
		"fee": fee, "at": clock()})


## A fight's start: the weight it is fought at and 03P1's opening shield (no battle is run in A1)
func _fight(id: int) -> void:
	var row := {"chapter": chapter(), "node": id, "weight": weight(), "cap": cap(),
		"tier": R.tier_of(weight(), cap()), "shield": shield_now(), "held": holds("03P1")}
	(record["fights"] as Array).append(row)
	_log({"act": "fight", "node": id, "weight": row["weight"], "shield": row["shield"]})
#endregion


#region chapters, saving
## The next chapter: a fresh map; what lies on this map's ground is left behind; the store and count go on, the
## cuts cashed are counted per chapter
func next_chapter() -> void:
	var left: Array = []
	for k in (record["grounds"] as Dictionary).keys():
		for g in (record["grounds"] as Dictionary)[k]:
			left.append(String(g))
	(record["left"] as Array).append_array(left)
	record["grounds"] = {}
	record["chapter"] = chapter() + 1
	world = M.world(chapter())
	_log({"act": "chapter", "chapter": chapter(), "left": left, "stored": int(p2()["stored"]),
		"count": int(p2()["count"])})


func to_dict() -> Dictionary:
	return {"v": 1, "cap": cap_key, "faithless": faithless, "picks": picks.duplicate(true),
		"record": record.duplicate(true), "graph": graph().to_dict(), "travel": travel().to_dict()}


static func restore(d: Dictionary) -> P07BrutusLoadPractice:
	if int(d.get("v", 0)) != 1 or not d.has("record") or not d.has("graph"):
		return null
	var p := P07BrutusLoadPractice.new()
	p.cap_key = String(d.get("cap", M.CAP_BRUTUS))
	p.faithless = bool(d.get("faithless", true))
	p.picks = (d.get("picks", []) as Array).duplicate(true)
	p.record = (d["record"] as Dictionary).duplicate(true)
	p.world = M.world(int(p.record.get("chapter", 1)), {"graph": d["graph"], "travel": d.get("travel", {})})
	return p
#endregion


#region routes
func _log(row: Dictionary) -> void:
	row["t"] = clock()
	(record["log"] as Array).append(row)


## Run one action of a route ("drop" / "pick" / "step" / "wait"); [param auto] asks the cards where they help
func act(a: Array, auto: bool) -> Dictionary:
	match String(a[0]):
		"drop":
			return {"why": drop(String(a[1]))}
		"pick":
			return {"why": pick(String(a[1]))}
		"step":
			return step_to(int(a[1]), {"auto": auto})
		"wait":
			return wait(int(a[1]))
	return {"why": X_BAD}


## A sample route with a variant: [constant NONE] no card, [constant HOLD] the A1 trip (or opts.cards) held but never
## asked, [constant USE] the same cards asking where they help
static func run_route(route: String, variant: String, opts: Dictionary = {}) -> P07BrutusLoadPractice:
	var cards: Array = [] if variant == NONE else opts.get("cards", K.TRIPS[K.TRIP_ROAD])
	var p := open(cards, opts)
	for a in ROUTES.get(route, []):
		p.act(a, variant == USE)
	return p


## What a route came to: {time, old (no-card time of the same moves), gold, fee, moves, refused, fights [[node,
## weight, shield]], peak (the heaviest weight a move was made at), hard, over, uses {card: n}, stored, got, used}
func result() -> Dictionary:
	var old := 0
	for m in record["moves"]:
		old += int(m["old"])
	var uses := {}
	for u in record["uses"]:
		uses[String(u["card"])] = int(uses.get(String(u["card"]), 0)) + 1
	var refused := 0
	for row in record["log"]:
		if String(row["act"]) == "refused":
			refused += 1
	var fights: Array = []
	for f in record["fights"]:
		fights.append([int(f["node"]), int(f["weight"]), int(f["shield"])])
	return {"time": clock(), "old": old, "gold": gold(), "fee": int(record["gold0"]) - gold(),
		"moves": (record["moves"] as Array).size(), "refused": refused, "fights": fights,
		"peak": int(record["peak"]), "hard": hard(), "over": int(record["peak"]) > hard(), "uses": uses,
		"stored": int(p2()["stored"]), "got": int(p2()["got"]), "used": int(p2()["used"])}
#endregion
