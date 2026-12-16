## P07-L2-16 A2 isolated practice: one sample enemy E1 at an ordinary fixed point, sample steals (always landing, or a
## sample miss), tidying back to the page, dropping, re-entering, the load moved by hand, a probe paid once, and
## 01S5 Vanish in the Fuss tried once an encounter; a sample lost fight opens the ransom scale with Negotiation and
## Haggle. Nothing here touches a real run, the item uid counter or the global random stream; saves stay in memory.
## The sample seed is the first from [constant SEED_FROM] whose first encounter gets away at 60% and second does not at
## 50%, so the route and the screenshots are stable (the route is in tools/p07/p07_escape_odds.gd).
class_name P07EscapeOddsPractice
extends RefCounted

const O := preload("res://core/run/faith/p07_escape_odds.gd")
const T := preload("res://core/run/faith/p07_escape_odds_try.gd")
const M := preload("res://core/run/faith/p07_escape_odds_ransom.gd")

const ENEMY := "E1"
const BATCH := "s1:R1:m1:E1:loot"
const SEED_FROM := 20261216
const CAP := 48
const BASE_WEIGHT := 40
const WEIGHT_STEP := 20
const WITS := 3
const COINS := 30
const PRICE := 100
## A refused Haggle's reason carries this prefix (the ransom module's reasons share names with the try's)
const HAGGLE_WHY := "haggle:"
## The sample loot of E1 (real definitions; cells and weight read from them)
const LOOT: Array = [["salve", 13], ["bandage", 14], ["shortsword", 11], ["shortsword", 12]]
## The sample ransom tray: real definitions with sample values (the real scale uses the in-run sale price)
const TRAY: Array = [["copper_ingot", "t40", 40], ["spyglass", "t70", 70]]

var seed_value := 0
var try_state: Dictionary = {}
var enc_no := 0
var stage := "none"
var taken: Array = []
var bag: Array = []
var candidate: Dictionary = {}
var extra_weight := 0
var load_on := true
var cap_valid := true
var card := true
var probe := 0
var left := WITS
var coins := COINS
var fight_block := false
var last_q: Dictionary = {}
var tray: Array = []
var cards := {"neg": false, "haggle": false}
var haggle_on := false
var ransom: Dictionary = {}
var ransom_no := 0
var saved := ""
var log_lines: Array = []


static func open() -> P07EscapeOddsPractice:
	var p := P07EscapeOddsPractice.new()
	p.seed_value = find_seed()
	p.try_state = T.fresh(ENEMY, p.seed_value)
	return p


## The first seed whose encounter 1 roll is below 60 and encounter 2 roll is 50 or more
static func find_seed() -> int:
	var sd := SEED_FROM
	while not fits(sd):
		sd += 1
	return sd


static func fits(sd: int) -> bool:
	var s := T.fresh(ENEMY, sd)
	return T.roll_of(s, 1) < 60 and T.roll_of(s, 2) >= 50


static func item_def(id: String) -> ItemDef:
	return load("res://data/items/%s.tres" % id) as ItemDef


static func loot_row(key: String) -> Dictionary:
	for row in LOOT:
		var k := "%s#%d" % [BATCH, int(row[1])]
		if k == key:
			var d := item_def(String(row[0]))
			return {"key": k, "id": String(row[0]), "uid": int(row[1]), "cells": d.cell_count(), "weight": ItemWeight.of(d)}
	return {}


static func loot_keys() -> Array:
	return LOOT.map(func(row): return "%s#%d" % [BATCH, int(row[1])])


static func tray_row(key: String) -> Dictionary:
	for row in TRAY:
		if String(row[1]) == key:
			return {"key": key, "id": String(row[0]), "value": int(row[2]), "ordinary": true}
	return {}


#region state
func weight() -> int:
	var w := BASE_WEIGHT + extra_weight
	for k in bag:
		w += int(loot_row(String(k))["weight"])
	return w


func rules() -> EncumbranceRules:
	return EncumbranceRules.standard() if load_on else null


func cells_now() -> int:
	return O.stolen_cells(taken, enc_no)


func ctx() -> Dictionary:
	return {"card": card, "picking": stage == "picking", "forced": stage == "forced", "fight_why": "sample" if fight_block else "",
		"cells": cells_now(), "enc": enc_no, "weight": weight(), "capacity": CAP if cap_valid else 0, "rules": rules(), "probe": probe}


## The rate the page shows now: an estimate while picking, the real one after tidying
func odds_now() -> Dictionary:
	var q := {"cells": cells_now(), "weight": weight(), "capacity": CAP if cap_valid else 0, "rules": rules(), "probe": probe}
	if stage == "picking" and not candidate.is_empty():
		return O.estimate(q, candidate)
	return O.after_tidy(q)


func taken_keys() -> Array:
	return taken.map(func(row): return String(row["key"]))


## A probe is bought before the first action on this enemy (no buying later, none after a steal); one paid probe counts
## for this enemy until a fight ends (re-entry and loading keep it)
func can_probe() -> String:
	if probe > 0:
		return "paid"
	if stage != "page" or not taken.is_empty():
		return "acted"
	return ""
#endregion


#region acts
func face() -> Dictionary:
	if stage in ["page", "picking", "forced", "fight", "ransom"]:
		return _no("unfinished")
	if stage == "won":
		return _no("won")
	enc_no += 1
	stage = "page"
	candidate = {}
	_note(["face", enc_no])
	return _ok({})


func steal(key: String) -> Dictionary:
	if stage != "page":
		return _no("not_page")
	if key in taken_keys():
		return _no("taken")
	if left < 1:
		return _no("left")
	left -= 1
	candidate = loot_row(key)
	stage = "picking"
	_note(["steal", enc_no, key, left])
	return _ok({"key": key})


func take() -> Dictionary:
	if stage != "picking" or candidate.is_empty():
		return _no("not_picking")
	var key := String(candidate["key"])
	taken.append({"key": key, "enc": enc_no, "cells": int(candidate["cells"]), "weight": int(candidate["weight"])})
	bag.append(key)
	candidate = {}
	stage = "page"
	_note(["take", enc_no, key])
	return _ok({"key": key})


func drop(key: String) -> Dictionary:
	if not key in bag or not stage in ["page", "forced"]:
		return _no("not_in_bag")
	bag.erase(key)
	_note(["drop", key])
	return _ok({"key": key})


func miss() -> Dictionary:
	if stage != "page":
		return _no("not_page")
	if left < 1:
		return _no("left")
	left -= 1
	stage = "forced"
	_note(["miss", enc_no, left])
	return _ok({})


func chaos() -> Dictionary:
	if stage == "none":
		return _no("no_foe")
	var tries := (try_state["tries"] as Dictionary).size()
	return _send({"req": "c%d:%d" % [enc_no, tries], "enc": enc_no})


func resend_same() -> Dictionary:
	if last_q.is_empty():
		return _no("nothing_sent")
	return _send(last_q)


func _send(q: Dictionary) -> Dictionary:
	last_q = q.duplicate()
	var r := T.request(try_state, ctx(), q)
	try_state = r["state"]
	if bool(r["ok"]) and not bool(r["res"].get("replay", false)):
		stage = "escaped" if bool(r["res"]["ok"]) else "fight"
		_note(["chaos", enc_no, int(r["res"]["pct"]), int(r["res"]["roll"]), bool(r["res"]["ok"])])
	return r


func lose() -> Dictionary:
	if not stage in ["fight", "forced"]:
		return _no("no_fight")
	stage = "ransom"
	probe = 0     # the fight ended: its scouting goes with it
	ransom_no += 1
	ransom = M.fresh(left, coins)
	tray = []
	haggle_on = false
	_note(["lose", enc_no, PRICE])
	return _ok({"price": PRICE})


func win() -> Dictionary:
	if not stage in ["fight", "forced"]:
		return _no("no_fight")
	stage = "won"
	probe = 0
	_note(["won", enc_no])
	return _ok({})


func put(key: String) -> Dictionary:
	if stage != "ransom":
		return _no("no_ransom")
	if key in tray:
		tray.erase(key)
		_note(["off", key])
	else:
		tray.append(key)
		_note(["on", key])
	_keep_haggle()
	return _ok({})


func tray_rows() -> Array:
	return tray.map(func(k): return tray_row(String(k)))


func plan_now() -> Dictionary:
	return M.plan(PRICE, tray_rows(), cards, haggle_on, left, coins)


## A tray change that makes Haggle useless switches it off (it is not switched back on by itself)
func _keep_haggle() -> void:
	if haggle_on and String(M.plan(PRICE, tray_rows(), cards, true, left, coins)["haggle_why"]) != M.H_OK:
		haggle_on = false


func toggle_haggle_on() -> Dictionary:
	if stage != "ransom":
		return _no("no_ransom")
	if not haggle_on and String(plan_now()["haggle_why"]) != M.H_OK:
		return _no(HAGGLE_WHY + String(plan_now()["haggle_why"]))
	haggle_on = not haggle_on
	return _ok({})


func deal() -> Dictionary:
	if stage != "ransom":
		return _no("no_ransom")
	var r := M.deal(ransom, {"req": "d%d" % ransom_no, "price": PRICE, "tray": tray_rows(), "cards": cards, "haggle_on": haggle_on})
	ransom = r["state"]
	if bool(r["ok"]) and not bool(r["res"].get("replay", false)):
		left = int(ransom["left"])
		coins = int(ransom["coins"])
		stage = "paid"
		_note(["deal", int(r["res"]["coins"]), int(r["res"]["use"])])
	return r


func toggle(what: String) -> Dictionary:
	match what:
		"card":
			card = not card
		"block":
			fight_block = not fight_block
		"load":
			load_on = not load_on
		"cap":
			cap_valid = not cap_valid
		"neg":
			cards["neg"] = not bool(cards["neg"])
			_keep_haggle()
		"haggle":
			cards["haggle"] = not bool(cards["haggle"])
			_keep_haggle()
		"heavier":
			extra_weight += WEIGHT_STEP
		"lighter":
			extra_weight = maxi(0, extra_weight - WEIGHT_STEP)
	_note(["toggle", what])
	return _ok({})


func pay_probe(points: int) -> Dictionary:
	var why := can_probe()
	if why != "":
		return _no(why)
	probe = clampi(points, 1, 3)
	_note(["probe", probe])
	return _ok({"probe": probe})


func refill() -> void:
	left = WITS
	_note(["refill", left])


func zero() -> void:
	left = 0
	_note(["zero"])


func save() -> void:
	saved = JSON.stringify(to_dict())


func load_saved() -> Dictionary:
	if saved == "":
		return _no("nothing_saved")
	from_dict(JSON.parse_string(saved) as Dictionary)
	_note(["load"])
	return _ok({})


func to_dict() -> Dictionary:
	return {"seed": seed_value, "try": T.to_text(try_state), "enc_no": enc_no, "stage": stage, "taken": taken.duplicate(true),
		"bag": bag.duplicate(), "candidate": candidate.duplicate(), "extra_weight": extra_weight, "load_on": load_on, "cap_valid": cap_valid,
		"card": card, "probe": probe, "left": left, "coins": coins, "fight_block": fight_block, "last_q": last_q.duplicate(),
		"tray": tray.duplicate(), "cards": cards.duplicate(), "haggle_on": haggle_on, "ransom": JSON.stringify(ransom), "ransom_no": ransom_no}


func from_dict(d: Dictionary) -> void:
	seed_value = int(d["seed"])
	try_state = T.from_text(String(d["try"]))
	enc_no = int(d["enc_no"])
	stage = String(d["stage"])
	taken = []
	for raw in d["taken"]:
		var row := raw as Dictionary
		taken.append({"key": String(row["key"]), "enc": int(row["enc"]), "cells": int(row["cells"]), "weight": int(row["weight"])})
	bag = (d["bag"] as Array).duplicate()
	candidate = {}
	var cand := d["candidate"] as Dictionary
	if not cand.is_empty():
		candidate = loot_row(String(cand["key"]))
	extra_weight = int(d["extra_weight"])
	load_on = bool(d["load_on"])
	cap_valid = bool(d["cap_valid"])
	card = bool(d["card"])
	probe = int(d["probe"])
	left = int(d["left"])
	coins = int(d["coins"])
	fight_block = bool(d["fight_block"])
	last_q = {}
	var lq := d["last_q"] as Dictionary
	if not lq.is_empty():
		last_q = {"req": String(lq["req"]), "enc": int(lq["enc"])}
	tray = (d["tray"] as Array).duplicate()
	cards = {"neg": bool(d["cards"]["neg"]), "haggle": bool(d["cards"]["haggle"])}
	haggle_on = bool(d["haggle_on"])
	ransom = {}
	var rd: Variant = JSON.parse_string(String(d["ransom"]))
	if rd is Dictionary and not (rd as Dictionary).is_empty():
		ransom = rd as Dictionary
		for f in ["v", "left", "coins", "ver"]:
			ransom[f] = int(ransom[f])
		for k in ransom["deals"]:
			var row: Dictionary = ransom["deals"][k]
			for f in row:
				if row[f] is float:
					row[f] = int(row[f])
	ransom_no = int(d["ransom_no"])
#endregion


func _note(line: Array) -> void:
	log_lines.append(line)


func _ok(res: Dictionary) -> Dictionary:
	return {"ok": true, "why": "", "res": res}


func _no(why: String) -> Dictionary:
	return {"ok": false, "why": why, "res": {}}
