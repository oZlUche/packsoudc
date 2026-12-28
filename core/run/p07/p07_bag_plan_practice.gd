## MOD-02 A2: a constructed trip for the bag's plan, pure. Three fights in a row (the third one's targets go away), a bag
## with two same-named swords and a crossbow, the faith (Sun or Hunt), the bag's intents with undo and clear, a per-fight
## override, and the changes that make everything resolve again: swap a sword for another of the same name, sell one,
## change faith, another foe at the same spot, reorder the bag, save and read back. Each fight is opened (the resolved
## plan is shown), optionally changed for this fight, then started with one confirm; the start locks the resolution
## into the log and clears the override. Nothing is paid; no real run, fight or save is touched.
##
## State: {v, faith, weapons: [{uid, id, name, why}], intents, undo: [intents], at (fight index), foe (variant of the
## current spot), open (the fight is shown), override, log: [{battle, foe, faith, source per ability, use, value, why,
## clicks}], n_uid}. Every operation returns {ok, why, state, res}, never changes its input.
class_name P07BagPlanPractice
extends RefCounted

const B := preload("res://core/run/p07/p07_bag_plan.gd")

const V := 1
const SUN := B.SUN
const HUNT := B.HUNT
const UID_FIRST := 1 << 29

## The constructed fights: the spot, the Sun's own refusal for that fight, the Hunt's visible marks. "alt" = another
## foe at the same spot (a changed encounter)
const FIGHTS: Array = [
	{"node": 1, "foe": "wolves", "sun_why": "", "mains": ["armor", "regen", "tempo"], "rec": "armor"},
	{"node": 2, "foe": "golem", "sun_why": "", "mains": ["armor", "tempo"], "rec": "armor"},
	{"node": 3, "foe": "lamp", "sun_why": "always_day", "mains": ["armor"], "rec": "armor"},
]
const ALT := {"node": 2, "foe": "shade", "sun_why": "", "mains": ["regen", "tempo"], "rec": "regen"}

const X_OK := ""
const X_OPEN := "open"          # a fight is shown: finish it first
const X_CLOSED := "closed"      # no fight is shown
const X_DONE := "done"          # all three fights are over
const X_NOTHING := "nothing"    # nothing to undo
const X_UID := "uid"            # no such weapon


static func fresh(faith: String = SUN) -> Dictionary:
	return {"v": V, "faith": faith if faith in [SUN, HUNT] else SUN, "weapons": [
		{"uid": UID_FIRST + 1, "id": "shortsword", "name": "制式短剑", "why": ""},
		{"uid": UID_FIRST + 2, "id": "shortsword", "name": "制式短剑", "why": ""},
		{"uid": UID_FIRST + 3, "id": "hand_crossbow", "name": "手弩", "why": "receiver_gone"}],
		"intents": B.empty_intents(), "undo": [], "at": 0, "foe": "", "open": false, "override": {}, "log": [], "n_uid": UID_FIRST + 4}


static func _done(s: Dictionary, res: Dictionary = {}) -> Dictionary:
	return {"ok": true, "why": X_OK, "state": s, "res": res}


static func _no(s: Dictionary, why: String) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "res": {}}


#region facts
static func fight_of(s: Dictionary) -> Dictionary:
	var i := int(s["at"])
	if i >= FIGHTS.size():
		return {}
	var f: Dictionary = FIGHTS[i]
	return ALT if String(s["foe"]) == String(ALT["foe"]) and int(ALT["node"]) == int(f["node"]) else f


## The battle key the host would give (the spot and the foe); "" when no fight is shown
static func battle_of(s: Dictionary) -> String:
	var f := fight_of(s)
	return "%d|%s" % [int(f["node"]), String(f["foe"])] if bool(s["open"]) and not f.is_empty() else ""


## The facts [P07BagPlan] reads, as the host's adapter would give them now
static func facts(s: Dictionary) -> Dictionary:
	var f := fight_of(s)
	var opts := {}
	for m in f.get("mains", []):
		opts[String(m)] = (f["mains"] as Array).filter(func(x): return x != m)
	var hr := "only_one" if (f.get("mains", []) as Array).size() < 2 else P07HuntRun.REASON_OK
	return {"battle": battle_of(s),
		SUN: {"on": String(s["faith"]) == SUN, "why": String(f.get("sun_why", "")), "rows": (s["weapons"] as Array).duplicate(true)},
		HUNT: {"on": String(s["faith"]) == HUNT, "reason": hr, "rec": String(f.get("rec", "")), "mains": (f.get("mains", []) as Array).duplicate(),
			"options": opts}}


static func resolved(s: Dictionary) -> Array:
	return B.resolve(facts(s), s["intents"], s["override"])
#endregion


#region the bag's intents (undo keeps every earlier version)
static func _edit(s0: Dictionary, intents: Dictionary) -> Dictionary:
	var s := s0.duplicate(true)
	if intents == s0["intents"]:
		return _done(s)
	(s["undo"] as Array).append(s0["intents"].duplicate(true))
	s["intents"] = intents
	return _done(s)


static func want_sun(s0: Dictionary, uid: int) -> Dictionary:
	if uid != 0 and _weapon(s0, uid).is_empty():
		return _no(s0, X_UID)
	var w := _weapon(s0, uid)
	return _edit(s0, B.set_sun(s0["intents"], uid, String(w.get("id", "")), String(w.get("name", ""))))


## Add [param mark] to the end of the main (or second) preference list, or take it out if it is there
static func toggle_mark(s0: Dictionary, mark: String, second: bool) -> Dictionary:
	var h: Dictionary = s0["intents"][HUNT]
	var mains: Array = (h.get("mains", []) as Array).duplicate()
	var seconds: Array = (h.get("seconds", []) as Array).duplicate()
	var list := seconds if second else mains
	if list.has(mark):
		list.erase(mark)
	else:
		list.append(mark)
	return _edit(s0, B.set_hunt(s0["intents"], mains, seconds))


static func clear(s0: Dictionary, ability: String = "") -> Dictionary:
	return _edit(s0, B.clear(s0["intents"], ability))


static func undo(s0: Dictionary) -> Dictionary:
	if (s0["undo"] as Array).is_empty():
		return _no(s0, X_NOTHING)
	var s := s0.duplicate(true)
	s["intents"] = (s["undo"] as Array).pop_back()
	return _done(s)
#endregion


#region fights
## Show the next fight (the pre-fight page): the plan is resolved from what is visible now
static func meet(s0: Dictionary) -> Dictionary:
	if bool(s0["open"]):
		return _no(s0, X_OPEN)
	if int(s0["at"]) >= FIGHTS.size():
		return _no(s0, X_DONE)
	var s := s0.duplicate(true)
	s["open"] = true
	s["foe"] = String(FIGHTS[int(s["at"])]["foe"])
	return _done(s, {"battle": battle_of(s)})


## This fight only: {"uid"} / {"main", "second"} / {"off": true}; {} takes the change back
static func override(s0: Dictionary, ability: String, choice: Dictionary) -> Dictionary:
	if not bool(s0["open"]):
		return _no(s0, X_CLOSED)
	var s := s0.duplicate(true)
	var ov: Dictionary = s["override"] if String((s["override"] as Dictionary).get("battle", "")) == battle_of(s) else {"battle": battle_of(s)}
	if choice.is_empty():
		ov.erase(ability)
	else:
		ov[ability] = choice.duplicate()
	s["override"] = ov if ov.size() > 1 else {}
	return _done(s)


## Start the fight: one confirm. The resolution is locked into the log, the override is cleared
static func start(s0: Dictionary) -> Dictionary:
	if not bool(s0["open"]):
		return _no(s0, X_CLOSED)
	var s := s0.duplicate(true)
	var rows := resolved(s0)
	var entry := {"battle": battle_of(s0), "foe": String(s0["foe"]), "faith": String(s0["faith"]), "clicks": 1, "rows": rows,
		"input": {"intents": s0["intents"].duplicate(true), "override": (s0["override"] as Dictionary).duplicate(true)}}
	(s["log"] as Array).append(entry)
	s["open"] = false
	s["override"] = {}
	s["at"] = int(s["at"]) + 1
	s["foe"] = ""
	return _done(s, entry)


## Another foe shows up at this spot (only the second fight has one): the override for the old foe no longer counts
static func other_foe(s0: Dictionary) -> Dictionary:
	if not bool(s0["open"]):
		return _no(s0, X_CLOSED)
	var s := s0.duplicate(true)
	var at_alt := String(s["foe"]) == String(ALT["foe"])
	if int(fight_of(s)["node"]) != int(ALT["node"]) and not at_alt:
		return _no(s0, X_CLOSED)
	s["foe"] = String(FIGHTS[int(s["at"])]["foe"]) if at_alt else String(ALT["foe"])
	return _done(s, {"battle": battle_of(s)})
#endregion


#region the bag and the faith
static func _weapon(s: Dictionary, uid: int) -> Dictionary:
	for w in s["weapons"]:
		if int(w["uid"]) == uid:
			return w
	return {}


## Swap [param uid] for another weapon of the same kind (a new instance)
static func swap_same(s0: Dictionary, uid: int) -> Dictionary:
	var w := _weapon(s0, uid)
	if w.is_empty():
		return _no(s0, X_UID)
	var s := s0.duplicate(true)
	var arr: Array = s["weapons"]
	for i in arr.size():
		if int(arr[i]["uid"]) == uid:
			var nw: Dictionary = (arr[i] as Dictionary).duplicate()
			nw["uid"] = int(s["n_uid"])
			arr[i] = nw
	s["n_uid"] = int(s["n_uid"]) + 1
	return _done(s, {"uid": int(s["n_uid"]) - 1})


static func sell(s0: Dictionary, uid: int) -> Dictionary:
	if _weapon(s0, uid).is_empty():
		return _no(s0, X_UID)
	var s := s0.duplicate(true)
	s["weapons"] = (s["weapons"] as Array).filter(func(w): return int(w["uid"]) != uid)
	return _done(s)


## Reorder the bag (the same things in another order): nothing in the plan depends on it
static func reorder(s0: Dictionary) -> Dictionary:
	var s := s0.duplicate(true)
	var arr: Array = s["weapons"]
	arr.reverse()
	return _done(s)


static func change_faith(s0: Dictionary, faith: String) -> Dictionary:
	var s := s0.duplicate(true)
	s["faith"] = faith if faith in [SUN, HUNT] else String(s0["faith"])
	return _done(s)


## Saved and read back: the intents through their saved form; the rest as it is
static func read_back(s0: Dictionary) -> Dictionary:
	var s := s0.duplicate(true)
	s["intents"] = B.intents_of(JSON.parse_string(JSON.stringify(s0["intents"])))
	return _done(s)


static func reset(s0: Dictionary) -> Dictionary:
	return _done(fresh(String(s0["faith"])))
#endregion
