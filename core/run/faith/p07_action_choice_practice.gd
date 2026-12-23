## P07-L2-13 A2 the practice of one fixed battle point (nothing is saved outside, no real run is touched). A sample
## map A - E - B: the hero has walked from A into E, where one enemy stands with three real items (silver nugget 1 cell,
## gravestone shard 1 cell, oil lamp 2 cells; which one a theft lands on is drawn from the practice's own seed). Every
## choice goes through [P07ActionChoice] on a read-only snapshot ([method snapshot]); the practice only applies what a
## confirmed choice says:
## - one confirm sends one hand: a request carries its own id and the page version it was made on; the same id again
##   returns the first result (no second roll, no second payment), an older version is refused, nothing changes;
## - a theft that lands shows one item, which is taken, then tidied (dropping it is allowed and gives nothing back),
##   then the page again: stolen 1, Wits 2/3, the enemy's next hand, slip away 100 % for 1, fight;
## - a caught theft leaves only fight or feint; a failed escape roll is the fight at once;
## - an escape leaves the hero on E ("got away, the enemy is still there"), takes no step and no time; walking to A or
##   B costs one countdown each, coming back or challenging again opens a new encounter: the free escape is back, the
##   enemy keeps what was taken and its hand count;
## - the observation (01S3) shows its cost, the countdown, the enemy's first move and the known way out before it is
##   paid; looking costs nothing, paying is one countdown per layer, once per enemy, before anything is done to it.
## Saving copies the whole state; reading it back gives the same page and the same answers to old requests.
class_name P07ActionChoicePractice
extends RefCounted

const R := preload("res://core/run/faith/p07_action_choice.gd")

const SEED := 20261216
## The enemy's items: key, item id
const ITEMS: Array = [["a", "silver_nugget"], ["b", "gravestone_shard"], ["c", "oil_lamp"]]
## What the hero already carries before any theft (a sample) and the sample map
const CARRY := 52
const COUNTDOWN := 9
const WAY_OUT := 6
const FIRST_MOVE := 1.2
const LAYER_DELAY := 0.4
const INSIGHT_MAX := 5
const PROBE_CARD := "01S3"
const PLACES: Array[String] = ["A", "E", "B"]

const X_STALE := "stale"
const X_NOT_HERE := "not_here"
const X_NO_STAGE := "no_stage"
const X_NO_ITEM := "no_item"
const X_NO_CARD := "no_card"
const X_PROBED := "probed"
const X_ACTED := "acted"
const X_TIME := "time"
const X_BAD := "bad"

var st: Dictionary = {}


## A practice: [param opts] role, kind, cards, tread, left, cap, seed, empty (no item on the enemy), fight_why,
## foe_shown, foe_hp, carry, countdown
static func open(opts: Dictionary = {}) -> P07ActionChoicePractice:
	var p := P07ActionChoicePractice.new()
	var role := String(opts.get("role", R.ANDREUS))
	p.st = {"v": 1, "seed": int(opts.get("seed", SEED)), "role": role, "kind": String(opts.get("kind", R.K_BATTLE)),
		"cards": (opts.get("cards", []) as Array).duplicate(), "tread": int(opts.get("tread", 0)),
		"left": int(opts.get("left", 3)), "cap": int(opts.get("cap", 3)), "fight_why": String(opts.get("fight_why", "")),
		"foe_shown": bool(opts.get("foe_shown", true)), "foe_hp": int(opts.get("foe_hp", 200)),
		"carry": int(opts.get("carry", CARRY)), "countdown": int(opts.get("countdown", COUNTDOWN)),
		"capacity": capacity_of(role), "pos": "E", "came": "A", "stay": false, "ver": 0, "steps": 0,
		"enemy": _enemy(1, bool(opts.get("empty", false))), "enc": _enc(1), "carried": [], "dropped": [], "done": {},
		"log": []}
	return p


static func _enemy(inst: int, empty: bool) -> Dictionary:
	var pool: Array = []
	if not empty:
		for it in ITEMS:
			pool.append(String(it[0]))
	return {"inst": inst, "pool": pool, "hands": 0, "probed": 0, "insight": 0, "acted": false, "known_empty": false}


static func _enc(no: int) -> Dictionary:
	return {"no": no, "stage": R.ST_ARRIVE, "hits": 0, "cells": 0, "got": "", "outcome": "", "tried": []}


## The hero's real load capacity (from the character file)
static func capacity_of(role: String) -> int:
	var def := load("res://data/characters/%s.tres" % role) as CharacterDef
	return def.weight_capacity if def != null else 48


static func item_def(key: String) -> ItemDef:
	for it in ITEMS:
		if String(it[0]) == key:
			return load("res://data/items/%s.tres" % String(it[1])) as ItemDef
	return null


static func cells_of(key: String) -> int:
	var d := item_def(key)
	return d.shape.cell_count() if d != null and d.shape != null else 1


static func weight_of(key: String) -> int:
	var d := item_def(key)
	return d.weight if d != null else 0


func andreus() -> bool:
	return String(st["role"]) == R.ANDREUS


func stage() -> String:
	return String(st["enc"]["stage"])


func ver() -> int:
	return int(st["ver"])


func weight() -> int:
	var w := int(st["carry"])
	for k in st["carried"]:
		w += weight_of(String(k))
	return w


func enemy() -> Dictionary:
	return (st["enemy"] as Dictionary).duplicate(true)


func encounter() -> Dictionary:
	return (st["enc"] as Dictionary).duplicate(true)


## The read-only snapshot the rules see (a copy each time)
func snapshot() -> Dictionary:
	var e: Dictionary = st["enemy"]
	var c: Dictionary = st["enc"]
	var stage_now := String(c["stage"])
	if bool(st["stay"]):
		stage_now = R.ST_DONE
	return R.snap({"on": true, "role": st["role"], "kind": st["kind"], "stage": stage_now, "fight_why": st["fight_why"],
		"has_skill": andreus(), "left": st["left"], "cap": st["cap"], "flee_base": R.chapter_flee("standard"),
		"enemy_hands": e["hands"], "stolen": c["hits"], "cells": c["cells"], "known_empty": e["known_empty"],
		"weight": weight(), "capacity": st["capacity"], "cards": st["cards"], "tread": st["tread"],
		"insight": e["insight"], "probe": int(e["probed"]) > 0, "foe_shown": st["foe_shown"], "foe_hp": st["foe_hp"]})


func view() -> Dictionary:
	return R.view(snapshot())


func row(act: String) -> Dictionary:
	return R.action(snapshot(), act)


func _bump() -> void:
	st["ver"] = int(st["ver"]) + 1


func _roll(tag: String) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("l213:%d:%d:%d:%s" % [int(st["seed"]), int(st["enemy"]["inst"]), int(st["enc"]["no"]), tag])
	return rng.randi_range(0, 99)


func _note(line: Array) -> void:
	(st["log"] as Array).append(line)


## A request id already answered: the first answer again, marked as a replay, within the same encounter only. An
## answer from an earlier encounter does not carry over: refused as stale, nothing changes
func _again(first: Dictionary, refused: Dictionary) -> Dictionary:
	if int(first.get("enc", 0)) != int(st["enc"]["no"]):
		refused["why"] = X_STALE
		return refused
	var again := first.duplicate(true)
	again["replay"] = true
	return again


## Confirm action [param act] made on page version [param at] under request id [param req]. The result: ok, why,
## act, cost, pct, roll (-1 = none), outcome (battle / stay / pick / forced / refused), got, replay
func request(act: String, req: String, at: int) -> Dictionary:
	var done: Dictionary = st["done"]
	var res := {"ok": false, "why": R.X_OK, "act": act, "cost": 0, "pct": -1, "roll": -1, "outcome": "refused",
		"got": "", "replay": false, "enc": int(st["enc"]["no"])}
	if done.has(req):
		return _again(done[req], res)
	if at != ver():
		res["why"] = X_STALE
		return res
	var r := row(act)
	if r.is_empty():
		res["why"] = X_NOT_HERE
		return res
	if String(r["why"]) != R.X_OK:
		res["why"] = String(r["why"])
		return res
	var e: Dictionary = st["enemy"]
	var c: Dictionary = st["enc"]
	res["pct"] = int(r["pct"])
	if act == R.A_STEAL and (e["pool"] as Array).is_empty():
		e["known_empty"] = true     # nothing to take: no chance spent, no roll, nothing else told
		res["why"] = R.X_EMPTY
		_bump()
		_note(["empty", int(c["no"])])
		return res
	var cost := int(r["cost"])
	st["left"] = int(st["left"]) - cost
	res["cost"] = cost
	res["ok"] = true
	match act:
		R.A_FIGHT, R.A_FEINT, R.A_AMBUSH:
			_end(act, "battle")
			res["outcome"] = "battle"
		R.A_FREE, R.A_SLIP:
			_end(act, "stay")
			res["outcome"] = "stay"
		R.A_FLEE, R.A_CHAOS:
			var roll := _roll(act)
			res["roll"] = roll
			var out := "stay" if R.passes(int(r["pct"]), roll) else "battle"
			(c["tried"] as Array).append(act)
			_end(act, out)
			res["outcome"] = out
		R.A_STEAL:
			e["hands"] = int(e["hands"]) + 1
			e["acted"] = true
			var roll := _roll("steal:%d" % int(e["hands"]))
			res["roll"] = roll
			if R.passes(int(r["pct"]), roll):
				var pool: Array = e["pool"]
				var got := String(pool[_roll("pick:%d" % int(e["hands"])) % pool.size()])
				c["hits"] = int(c["hits"]) + 1
				c["got"] = got
				c["stage"] = R.ST_PICK
				res["outcome"] = "pick"
				res["got"] = got
			else:
				c["stage"] = R.ST_FORCED
				res["outcome"] = "forced"
	_note([act, int(c["no"]), cost, int(res["pct"]), int(res["roll"]), String(res["outcome"])])
	_bump()
	done[req] = res.duplicate(true)
	return res


func _end(act: String, out: String) -> void:
	var c: Dictionary = st["enc"]
	c["stage"] = R.ST_DONE
	c["outcome"] = act if out == "stay" or not act in [R.A_FLEE, R.A_CHAOS] else act + ":battle"
	if out == "battle":
		(st["enemy"] as Dictionary)["acted"] = true
	else:
		st["stay"] = true


## Take the item a theft landed on: it leaves the enemy, the hero carries it, its raw cells count for this encounter
func take() -> String:
	var c: Dictionary = st["enc"]
	if String(c["stage"]) != R.ST_PICK:
		return X_NO_STAGE
	var got := String(c["got"])
	var e: Dictionary = st["enemy"]
	(e["pool"] as Array).erase(got)
	if (e["pool"] as Array).is_empty():
		e["known_empty"] = true
	(st["carried"] as Array).append(got)
	c["cells"] = int(c["cells"]) + cells_of(got)
	c["got"] = ""
	c["stage"] = R.ST_TIDY
	_note(["take", got, cells_of(got)])
	_bump()
	return R.X_OK


## Drop a carried item while tidying, back on the page or forced to fight: nothing comes back, the cells stay counted
func drop(key: String) -> String:
	if not stage() in [R.ST_TIDY, R.ST_BACK, R.ST_FORCED] or bool(st["stay"]):
		return X_NO_STAGE
	if not (st["carried"] as Array).has(key):
		return X_NO_ITEM
	(st["carried"] as Array).erase(key)
	(st["dropped"] as Array).append(key)
	_note(["drop", key])
	_bump()
	return R.X_OK


## Tidying done: back to the same page
func tidy_done() -> String:
	if stage() != R.ST_TIDY:
		return X_NO_STAGE
	(st["enc"] as Dictionary)["stage"] = R.ST_BACK
	_note(["back"])
	_bump()
	return R.X_OK


## After an escape: challenge the enemy again from where the hero stands
func rechallenge() -> String:
	if not bool(st["stay"]) or String(st["pos"]) != "E":
		return X_NO_STAGE
	_new_encounter()
	_note(["again", int(st["enc"]["no"])])
	return R.X_OK


## After an escape: walk one step (A or B from E, back to E from there). Each step takes one countdown; walking
## into E opens a new encounter with the same enemy
func walk(to: String) -> String:
	if not to in PLACES or to == String(st["pos"]):
		return X_BAD
	var here := String(st["pos"])
	if here == "E" and not bool(st["stay"]):
		return X_NO_STAGE
	if here != "E" and to != "E":
		return X_BAD
	if int(st["countdown"]) <= 0:
		return X_TIME
	st["countdown"] = int(st["countdown"]) - 1
	st["steps"] = int(st["steps"]) + 1
	st["came"] = here
	st["pos"] = to
	_note(["walk", here, to])
	if to == "E":
		_new_encounter()
	else:
		_bump()
	return R.X_OK


func _new_encounter() -> void:
	st["stay"] = false
	st["enc"] = _enc(int(st["enc"]["no"]) + 1)
	_bump()


## Another enemy takes this one's place (a sample): its own items, hands, insight and observation start again
func swap_enemy() -> String:
	if String(st["pos"]) != "E":
		return X_NO_STAGE
	var e := _enemy(int(st["enemy"]["inst"]) + 1, false)
	st["enemy"] = e
	st["stay"] = false
	st["enc"] = _enc(int(st["enc"]["no"]) + 1)
	_note(["swap", int(e["inst"])])
	_bump()
	return R.X_OK


## What an observation of [param n] layers would show and cost (nothing is paid by looking)
func probe_look(n: int) -> Dictionary:
	var e: Dictionary = st["enemy"]
	var why := R.X_OK
	if not (st["cards"] as Array).has(PROBE_CARD) or not andreus():
		why = X_NO_CARD
	elif int(e["probed"]) > 0:
		why = X_PROBED
	elif bool(e["acted"]) or stage() != R.ST_ARRIVE or bool(st["stay"]):
		why = X_ACTED
	elif n < 1 or n > 3:
		why = X_BAD
	elif int(st["countdown"]) < n:
		why = X_TIME
	var have := int(e["insight"])
	var after := mini(INSIGHT_MAX, have + n)
	var left := int(st["countdown"]) - n
	return {"why": why, "n": n, "countdown": int(st["countdown"]), "after": left, "insight": have, "insight_after": after,
		"first": FIRST_MOVE + LAYER_DELAY * have, "first_after": FIRST_MOVE + LAYER_DELAY * after, "way_out": WAY_OUT,
		"short": left < WAY_OUT}


## Pay the observation: one countdown a layer, once per enemy, before anything is done to it
func probe(n: int, req: String, at: int) -> Dictionary:
	var done: Dictionary = st["done"]
	var look := probe_look(n)
	var res := {"ok": false, "why": String(look["why"]), "act": "probe", "n": n, "replay": false,
		"enc": int(st["enc"]["no"])}
	if done.has(req):
		return _again(done[req], res)
	if at != ver():
		res["why"] = X_STALE
		return res
	if String(look["why"]) != R.X_OK:
		return res
	var e: Dictionary = st["enemy"]
	st["countdown"] = int(look["after"])
	e["probed"] = n
	e["insight"] = int(look["insight_after"])
	res["ok"] = true
	_note(["probe", n])
	_bump()
	done[req] = res.duplicate(true)
	return res


## Sample switch: the fight cannot be started (no weapon, say) or can again
func set_fight_why(why: String) -> void:
	st["fight_why"] = why
	_bump()


func to_dict() -> Dictionary:
	return st.duplicate(true)


static func from_dict(d: Dictionary) -> P07ActionChoicePractice:
	var p := P07ActionChoicePractice.new()
	p.st = d.duplicate(true)
	return p


## A save written as text and read back (as a slot would): same page, same answers to old requests
func round_trip() -> P07ActionChoicePractice:
	var back: Variant = JSON.parse_string(JSON.stringify(st))
	return from_dict(_ints(back) as Dictionary)


## JSON gives floats back: whole numbers return to ints (the snapshot and the page compare equal again)
static func _ints(v: Variant) -> Variant:
	if v is float and is_equal_approx(float(v), roundf(float(v))):
		return int(v)
	if v is Array:
		var out: Array = []
		for x in v:
			out.append(_ints(x))
		return out
	if v is Dictionary:
		var out := {}
		for k in v:
			out[k] = _ints(v[k])
		return out
	return v


## The lines the page shows above the choices (keys and numbers; the window turns them into text)
func page() -> Dictionary:
	var c: Dictionary = st["enc"]
	return {"stage": stage(), "stay": bool(st["stay"]), "pos": String(st["pos"]), "stolen": int(c["hits"]),
		"cells": int(c["cells"]), "left": int(st["left"]), "cap": int(st["cap"]), "weight": weight(),
		"capacity": int(st["capacity"]), "countdown": int(st["countdown"]), "carried": (st["carried"] as Array).duplicate(),
		"got": String(c["got"]), "no": int(c["no"]), "inst": int(st["enemy"]["inst"]), "outcome": String(c["outcome"])}
