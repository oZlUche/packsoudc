## P07-L2-14 A2 practice over [P07ActionLedger] and [P07ActionLedgerCards]: one sample run of Andreus with two enemies
## on map m1, rests, normal upgrades, a map and a faith switch, save and read back, a failed write, a new run, an old
## save. The L2-13 outcomes are fixed records here (no roll): enemy E1's hands land, land, miss; E2's first hand
## misses; 01S5 holds on E1 and fails on E2; each enemy carries three real items (silver nugget, gravestone shard, oil
## lamp). Nothing is saved outside the practice; no real run, skill counter, random stream or item uid is touched.
class_name P07ActionLedgerPractice
extends RefCounted

const L := preload("res://core/run/faith/p07_action_ledger.gd")
const C := preload("res://core/run/faith/p07_action_ledger_cards.gd")

const ITEMS: Array[String] = ["silver_nugget", "gravestone_shard", "oil_lamp"]
const STEALS := {"E1": [L.IN_HIT, L.IN_HIT, L.IN_MISS], "E2": [L.IN_MISS]}
const CHAOS := {"E1": L.IN_STAY, "E2": L.IN_BATTLE}
const GENERIC: Array[String] = ["card_hp_flat", "card_stamina_flat", "card_weapon_damage"]
const FAITHS: Array[String] = ["", "sun", "hunt"]
const X_NO_UP := "no_up"
const X_NO_SAVE := "no_save"
const X_NO_ITEM := "no_item"

var s: Dictionary = {}
var saved := ""
var fail_next := false
var req_n := 0
var last_q: Dictionary = {}
var up_n := 1
var rest_n := 0
var last_rest := ""
var runs := 1
var last: Dictionary = {}
var carried: Array = []


static func open() -> P07ActionLedgerPractice:
	var p := P07ActionLedgerPractice.new()
	p.s = L.fresh("R1")
	p.s["map"] = "m1"
	return p


static func item_def(key: String) -> ItemDef:
	var path := "res://data/items/%s.tres" % key
	return load(path) as ItemDef if ResourceLoader.exists(path) else null


static func cells_of(key: String) -> int:
	var d := item_def(key)
	return d.shape.cell_count() if d != null and d.shape != null else 1


func run_id() -> String:
	return String(s["run"])


func enemy_key(which: String) -> String:
	return "s1:%s:%s:%s" % [run_id(), String(s.get("map", "m1")), which]


## Which sample enemy (E1 / E2) the current encounter faces, "" = none
func facing() -> String:
	var k := String(L.enc(s)["enemy"])
	return k.get_slice(":", 3) if k != "" else ""


func left_items(which: String) -> Array:
	var taken: Array = L.enemy(s, enemy_key(which)).get("taken", [])
	var out: Array = []
	for k in ITEMS:
		if not taken.has(k):
			out.append(k)
	return out


func open_up_id() -> String:
	for id in s["up_order"]:
		if String((s["ups"] as Dictionary)[id]["state"]) == C.UP_OPEN:
			return String(id)
	return ""


## Adopt an operation result. A failed write keeps the old state (the step was not saved), once
func _take(step: Dictionary) -> Dictionary:
	var before := s
	if fail_next and step["state"] != before:
		fail_next = false
		last = L.attempt(before, step, false)
		return last
	s = step["state"]
	last = step
	return step


#region encounter
func enter(which: String) -> Dictionary:
	return _take(L.enter(s, enemy_key(which)))


func rechallenge() -> Dictionary:
	return _take(L.rechallenge(s))


func walk_off() -> Dictionary:
	return _take(L.walk_off(s))


func select(act: String) -> Dictionary:
	return _take(L.select(s, act))


func withdraw() -> Dictionary:
	return _take(L.withdraw(s))


## The request the selected action would send now, with the L2-13 fixed record for it
func _query(act: String, extra: Dictionary = {}) -> Dictionary:
	req_n += 1
	var which := facing()
	var q := {"req": "q%d" % req_n, "enc": int(L.enc(s)["no"]), "ver": int(s["ver"]), "act": act, "hand": L.next_hand(s)}
	match act:
		L.A_STEAL:
			var pool := left_items(which)
			var script: Array = STEALS.get(which, [])
			var hand := L.next_hand(s)
			q["input"] = String(script[hand - 1]) if hand - 1 < script.size() else L.IN_MISS
			if pool.is_empty():
				q["empty"] = true
			elif String(q["input"]) == L.IN_HIT:
				q["item"] = String(pool[0])
				q["cells"] = cells_of(String(pool[0]))
		L.A_CHAOS:
			q["input"] = String(CHAOS.get(which, L.IN_BATTLE))
	for k in extra:
		q[k] = extra[k]
	return q


## Confirm the selected action (or [param act] straight away)
func confirm(act: String = "", extra: Dictionary = {}) -> Dictionary:
	var a := act if act != "" else String(L.enc(s)["sel"])
	if a == "":
		last = L._no(s, L.X_NO_SEL)
		return last
	var q := _query(a, extra)
	last_q = q
	var step := _take(L.request(s, q))
	if bool(step["ok"]) and String(step["res"].get("outcome", "")) == L.O_PICK:
		carried.append(String(q["item"]))
	return step


## The last confirm sent again (a double click, a resend)
func resend_same() -> Dictionary:
	if last_q.is_empty():
		last = L._no(s, L.X_NO_SEL)
		return last
	return _take(L.request(s, last_q))


## A confirm made on the page before the last one (a new id, the old version)
func resend_old() -> Dictionary:
	if last_q.is_empty():
		last = L._no(s, L.X_NO_SEL)
		return last
	var q := last_q.duplicate()
	req_n += 1
	q["req"] = "q%d" % req_n
	return _take(L.request(s, q))


func take() -> Dictionary:
	return _take(L.took(s))


func tidy() -> Dictionary:
	return _take(L.tidied(s))


## Drop the last thing carried: nothing given back
func drop() -> Dictionary:
	if carried.is_empty():
		last = L._no(s, X_NO_ITEM)
		return last
	var k := String(carried[carried.size() - 1])
	var step := _take(L.dropped(s, k))
	if bool(step["ok"]):
		carried.pop_back()
	return step


func won() -> Dictionary:
	return _take(L.battle_over(s, true))


func lost() -> Dictionary:
	return _take(L.battle_over(s, false))


func haggle(deal: bool) -> Dictionary:
	return confirm(L.A_HAGGLE, {"input": L.IN_DEAL if deal else L.IN_NO_DEAL})


func ransom_done() -> Dictionary:
	return _take(L.ransom_done(s))
#endregion


#region rest, upgrades, switches
func rest() -> Dictionary:
	rest_n += 1
	last_rest = "rest:%s:%s:n%d" % [run_id(), String(s.get("map", "m1")), rest_n]
	return _take(L.rest(s, last_rest))


func rest_again() -> Dictionary:
	return _take(L.rest(s, last_rest))


func rest_cancel() -> Dictionary:
	return _take(L.rest(s, "rest:%s:%s:n%d" % [run_id(), String(s.get("map", "m1")), rest_n + 1], true))


func ctx() -> Dictionary:
	return {"generic": GENERIC, "base": C.LAYERS_BASE, "insight": 0, "faith": String(s.get("faith", ""))}


## A normal upgrade: the next level's pick opens
func level_up() -> Dictionary:
	up_n += 1
	return _take(C.open_up(s, "%s:lv%d:1" % [run_id(), up_n], ctx()))


func pick(card: String) -> Dictionary:
	var id := open_up_id()
	if id == "":
		last = L._no(s, X_NO_UP)
		return last
	return _take(C.pick(s, id, card, "pick:" + id, ctx()))


## The last pick sent again
func pick_again() -> Dictionary:
	if s["up_order"].is_empty():
		last = L._no(s, X_NO_UP)
		return last
	var id := String((s["up_order"] as Array).back())
	var r: Dictionary = (s["ups"] as Dictionary)[id]
	return _take(C.pick(s, id, String(r["pick"]) if String(r["pick"]) != "" else C.C_KEEP, "pick:" + id, ctx()))


func skip() -> Dictionary:
	var id := open_up_id()
	if id == "":
		last = L._no(s, X_NO_UP)
		return last
	return _take(C.skip(s, id))


func switch_map() -> Dictionary:
	return _take(C.switch(s, "map", "m2" if String(s.get("map", "m1")) == "m1" else "m1"))


func switch_faith() -> Dictionary:
	var at := FAITHS.find(String(s.get("faith", "")))
	return _take(C.switch(s, "faith", FAITHS[(at + 1) % FAITHS.size()]))


func toggle_fail() -> void:
	fail_next = not fail_next
#endregion


#region save and runs
func save() -> void:
	saved = JSON.stringify(to_dict())


func load_saved() -> Dictionary:
	if saved == "":
		last = L._no(s, X_NO_SAVE)
		return last
	var d: Variant = L._ints(JSON.parse_string(saved))
	from_dict(d)
	last = L._done(s, {})
	return last


func to_dict() -> Dictionary:
	return {"s": s, "req_n": req_n, "last_q": last_q, "up_n": up_n, "rest_n": rest_n, "last_rest": last_rest,
		"runs": runs, "carried": carried}


func from_dict(d: Dictionary) -> void:
	s = d["s"]
	req_n = int(d["req_n"])
	last_q = d["last_q"]
	up_n = int(d["up_n"])
	rest_n = int(d["rest_n"])
	last_rest = String(d["last_rest"])
	runs = int(d["runs"])
	carried = d["carried"]


func new_run() -> Dictionary:
	runs += 1
	carried = []
	up_n = 1
	rest_n = 0
	last_q = {}
	var step := _take(L.new_run(s, "R%d" % runs))
	s["map"] = "m1"
	return step


## An old save that had [param left] chances and no ledger: kept as it was, not topped up
func old_save(left: int) -> Dictionary:
	runs += 1
	carried = []
	up_n = 1
	rest_n = 0
	last_q = {}
	s = C.from_old("R%d" % runs, left)
	s["map"] = "m1"
	last = L._done(s, {})
	return last
#endregion
