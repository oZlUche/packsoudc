## P07-L2-12: the appraiser's prechecks (A1) and the one appraisal of a trip (A2), as pure rules on practice records.
## Practice only: no real run, item, price or processing count is read for writing or changed.
##
## The affix rules are the game's own ([ItemAffixes], data/authoring/balance/affix_rules.json): four candidates in two
## categories (numeric: flat, pct; space: edge, room), each at most once on a piece, edge and room exclude each other,
## a cap on complex (space) affixes by rarity, slots by rarity. Space affixes are conditional: edge needs a cell on the
## board's rim (or next to a gap), room needs the whole piece in one bag with two free cells ([BuildLayers]).
##
## A piece: {uid (practice), key, id (item def), rolls [{id, value}], src ("search" = found this trip / "warehouse" =
## brought along / "process" = a processing sample), ch (chapter found), fixed [slot indexes] (a sample fixed slot),
## proc (affix processing done since it was taken), on (in the equipment area), at [x, y, rot]}.
##
## A slot's legal replacements leave out the original affix, the ones on the other slots, the one an other slot
## excludes, and a complex one past the cap ([method options]). A precheck shows the categories and how many of each,
## never a result. The record: {chapter, checks [{uid, ch, slots, s4}], spent {chapter: n}, p1_cat}.
class_name P07AppraiserCheck
extends RefCounted

#region cards and numbers
const P1 := "08P1"
const P2 := "08P2"
const P3 := "08P3"
const P4 := "08P4"
const S1 := "08S1"
const S2 := "08S2"
const S3 := "08S3"
const S4 := "08S4"

const NUMBERS := {
	"checks": 3,        # prechecks a chapter
	"p1_shield": 3,     # 08P1: opening shield a counted piece
	"p1_max": 4,
	"p2_slots": 2,      # 08P2: slots of one piece in one precheck
	"p3_pct": 2,        # 08P3: weapon direct damage % a counted piece
	"p3_max": 4,
	"p4_step": 1,       # 08P4: percentage points off the encounter chance a different piece
	"p4_max": 3,
	"s1_mult": 2,       # 08S1: the named category's weight times
	"s2_draws": 2,      # 08S2: options drawn side by side
}
#endregion

#region sources
const SRC_SEARCH := "search"
const SRC_WAREHOUSE := "warehouse"
const SRC_PROCESS := "process"
#endregion

#region why a candidate is not a legal replacement of a slot
const O_RULE := "rule"          # the affix rules leave it out for this item (e.g. pct on a shield)
const O_ORIG := "orig"          # it is the slot's own affix
const O_PRESENT := "present"    # another slot has it (each at most once)
const O_MUTEX := "mutex"        # another slot excludes it (edge / room)
const O_CAP := "cap"            # complex affixes past the rarity's cap
#endregion

#region refusals
const X_OK := ""
const X_GONE := "gone"            # not carried
const X_NO_SLOT := "no_slot"      # the piece has no random slot (white, a unique, no affixes ...)
const X_SOURCE := "source"        # not found this trip (brought along) / not a natural roll
const X_EMPTY := "empty"          # no slot with a legal replacement
const X_FIXED := "fixed"          # a fixed slot
const X_BAD_SLOT := "bad_slot"    # no such slot, or named twice
const X_SLOT_EMPTY := "slot_empty" # that slot has no legal replacement
const X_TOO_MANY := "too_many"    # more slots than one precheck shows
const X_NO_CHECKS := "no_checks"  # the chapter's three prechecks are spent
const X_NOT_HELD := "not_held"    # the card is not held
const X_S4_SLOT := "s4_slot"      # 08S4: not one of this precheck's slots
const X_S4_CAT := "s4_cat"        # 08S4: no legal option of that category there
const X_S4_AGAIN := "s4_again"    # 08S4: a look again is no new precheck
const X_PROCESSED := "processed"  # A2: processed since it was taken
#endregion

const CATS: Array[String] = ["numeric", "space"]

static var _items: ItemDatabase = null


static func items() -> ItemDatabase:
	if _items == null:
		_items = ItemDatabase.new()
		_items.load_dir()
	return _items


static func def_of(id: String) -> ItemDef:
	return items().get_def(StringName(id)) if id != "" else null


static func name_of(id: String) -> String:
	var d := def_of(id)
	return d.display_name if d != null else id


## 这套练习只摆最早的四种词条（AFFIX-01 的八条不进来）
static func table() -> Dictionary:
	var all: Dictionary = ItemAffixes.rules().get("candidates", {})
	var out := {}
	for id in all:
		if not AffixKinds.ALL.has(StringName(String(id))):
			out[id] = all[id]
	return out


static func cat_of(aid: String) -> String:
	return String((table().get(aid, {}) as Dictionary).get("category", ""))


static func complex(aid: String) -> bool:
	return bool((table().get(aid, {}) as Dictionary).get("complex", false))


static func excludes(aid: String) -> Array:
	return (table().get(aid, {}) as Dictionary).get("excludes", [])


## The game's own check of a list of rolls on [param id]: [] = legal
static func roll_problems(id: String, rolls: Array) -> Array[String]:
	return ItemAffixes.problems(def_of(id), {"v": ItemAffixes.RULES_VERSION, "rolls": rolls}, items())


## The affix data an instance of [param p] carries (what the battle compiler reads)
static func affix_data(p: Dictionary) -> Dictionary:
	var rolls: Array = p.get("rolls", [])
	if rolls.is_empty():
		return {}
	return {"v": ItemAffixes.RULES_VERSION, "src": String(p.get("src", SRC_SEARCH)), "slots": rolls.size(),
		"rolls": rolls.duplicate(true)}


#region slots
## The legal replacements of slot [param i] on [param id] with [param rolls]: {ok [ids, rule-table order], out {id: why}}
static func options(id: String, rolls: Array, i: int) -> Dictionary:
	var ok: Array[String] = []
	var out := {}
	var def := def_of(id)
	if def == null or i < 0 or i >= rolls.size():
		return {"ok": ok, "out": out}
	var base := ItemAffixes.candidates(def, items())
	var others: Array[String] = []
	for j in rolls.size():
		if j != i:
			others.append(String((rolls[j] as Dictionary).get("id", "")))
	var orig := String((rolls[i] as Dictionary).get("id", ""))
	var used_complex := 0
	for o in others:
		if complex(o):
			used_complex += 1
	var cap := ItemAffixes.complex_cap(def.rarity)
	for raw in table():
		var aid := String(raw)
		if not (base["ok"] as Array).has(StringName(aid)):
			out[aid] = O_RULE
		elif aid == orig:
			out[aid] = O_ORIG
		elif others.has(aid):
			out[aid] = O_PRESENT
		elif _mutex(aid, others):
			out[aid] = O_MUTEX
		elif complex(aid) and used_complex >= cap:
			out[aid] = O_CAP
		else:
			ok.append(aid)
	return {"ok": ok, "out": out}


static func _mutex(aid: String, others: Array[String]) -> bool:
	for o in others:
		if excludes(o).has(aid) or excludes(aid).has(o):
			return true
	return false


## What a precheck of slot [param i] shows: how many legal replacements of each category ({numeric: n, space: m})
static func view(id: String, rolls: Array, i: int) -> Dictionary:
	var out := {}
	for c in CATS:
		out[c] = 0
	for aid in options(id, rolls, i)["ok"]:
		var c := cat_of(String(aid))
		out[c] = int(out.get(c, 0)) + 1
	return out


## The categories with a legal replacement at slot [param i]
static func cats_at(id: String, rolls: Array, i: int) -> Array[String]:
	var out: Array[String] = []
	var v := view(id, rolls, i)
	for c in CATS:
		if int(v[c]) > 0:
			out.append(c)
	return out


## The piece's base value of its main stat (whole number; 0 = none)
static func base_value(id: String) -> float:
	var def := def_of(id)
	if def == null or def.combat == null:
		return 0.0
	return float(def.combat.base_stats.get(String(ItemAffixes.stat_of(def)), 0.0))


## How much [param aid] would add to [param id]'s main stat, fixed point (pct: the base value times the percent)
static func worth(id: String, aid: String) -> int:
	var def := def_of(id)
	if def == null:
		return 0
	var v := ItemAffixes.value_of(StringName(aid), def)
	if aid == String(ItemAffixes.PCT):
		return StatMath.from_float(base_value(id) * float(v) / 100.0)
	return StatMath.from_float(float(v))


## 08S4: the lowest and highest legal value of [param cat] at slot [param i] (fixed point): {min, max, ids}; {} = none
static func range_of(id: String, rolls: Array, i: int, cat: String) -> Dictionary:
	var lo := 0
	var hi := 0
	var ids: Array[String] = []
	for raw in options(id, rolls, i)["ok"]:
		var aid := String(raw)
		if cat_of(aid) != cat:
			continue
		var w := worth(id, aid)
		lo = w if ids.is_empty() else mini(lo, w)
		hi = w if ids.is_empty() else maxi(hi, w)
		ids.append(aid)
	if ids.is_empty():
		return {}
	return {"min": lo, "max": hi, "ids": ids}
#endregion


#region pieces
static func piece(pieces: Array, uid: int) -> Dictionary:
	for p in pieces:
		if int((p as Dictionary).get("uid", 0)) == uid:
			return p
	return {}


## Why slot [param i] of [param p] cannot be prechecked ("" = it can)
static func slot_why(p: Dictionary, i: int) -> String:
	var rolls: Array = p.get("rolls", [])
	if i < 0 or i >= rolls.size():
		return X_BAD_SLOT
	if (p.get("fixed", []) as Array).has(i):
		return X_FIXED
	if (options(String(p["id"]), rolls, i)["ok"] as Array).is_empty():
		return X_SLOT_EMPTY
	return X_OK


static func legal_slots(p: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for i in (p.get("rolls", []) as Array).size():
		if slot_why(p, i) == X_OK:
			out.append(i)
	return out


## Why [param p] is no piece to precheck ("" = it is): random slots, found this trip by search, a slot to look at
static func piece_why(p: Dictionary) -> String:
	if p.is_empty() or not bool(p.get("held", true)):
		return X_GONE
	var def := def_of(String(p.get("id", "")))
	if def == null or not ItemAffixes.exclusion(def).is_empty() or (p.get("rolls", []) as Array).is_empty():
		return X_NO_SLOT
	if String(p.get("src", "")) != SRC_SEARCH:
		return X_SOURCE
	if legal_slots(p).is_empty():
		return X_EMPTY
	return X_OK
#endregion


#region prechecks
static func spent(rec: Dictionary, ch: int) -> int:
	return int((rec.get("spent", {}) as Dictionary).get(str(ch), 0))


static func left(rec: Dictionary) -> int:
	var ch := int(rec.get("chapter", 1))
	return maxi(0, int(NUMBERS["checks"]) - spent(rec, ch))


## The slots of [param uid] prechecked so far (any chapter)
static func seen_slots(rec: Dictionary, uid: int) -> Array[int]:
	var out: Array[int] = []
	for c in rec.get("checks", []):
		if int((c as Dictionary)["uid"]) == uid:
			for s in (c as Dictionary)["slots"]:
				if not out.has(int(s)):
					out.append(int(s))
	return out


static func checked(rec: Dictionary, uid: int) -> bool:
	return not seen_slots(rec, uid).is_empty()


## A look at slots all seen before is no new precheck: it costs nothing and is no new event
static func is_again(rec: Dictionary, uid: int, slots: Array) -> bool:
	var seen := seen_slots(rec, uid)
	for s in slots:
		if not seen.has(int(s)):
			return false
	return not slots.is_empty()


## Why a precheck of [param slots] on [param uid] (and 08S4 [param s4] {slot, cat}) cannot go ("" = it can)
static func check_why(rec: Dictionary, pieces: Array, held: Array, uid: int, slots: Array, s4: Dictionary = {}) -> String:
	var p := piece(pieces, uid)
	var why := piece_why(p)
	if why != X_OK:
		return why
	if slots.is_empty():
		return X_BAD_SLOT
	var top := int(NUMBERS["p2_slots"]) if held.has(P2) else 1
	if slots.size() > top:
		return X_TOO_MANY
	var seen := {}
	for s in slots:
		if seen.has(int(s)):
			return X_BAD_SLOT
		seen[int(s)] = true
		var sw := slot_why(p, int(s))
		if sw != X_OK:
			return sw
	var again := is_again(rec, uid, slots)
	if not again and left(rec) <= 0:
		return X_NO_CHECKS
	if not s4.is_empty():
		if not held.has(S4):
			return X_NOT_HELD
		if again:
			return X_S4_AGAIN
		var at := int(s4.get("slot", -1))
		if not slots.has(at):
			return X_S4_SLOT
		if not cats_at(String(p["id"]), p["rolls"], at).has(String(s4.get("cat", ""))):
			return X_S4_CAT
	return X_OK


## What the precheck would show (nothing is spent): {why, again, cost, rows [{slot, aff, view}], s4 {slot, cat, min,
## max, ids} or {}, p4 {from, to}}
static func check_look(rec: Dictionary, pieces: Array, held: Array, uid: int, slots: Array, s4: Dictionary = {}) -> Dictionary:
	var why := check_why(rec, pieces, held, uid, slots, s4)
	var out := {"why": why, "again": false, "cost": 0, "rows": [], "s4": {}, "p4": {}}
	if why != X_OK:
		return out
	var p := piece(pieces, uid)
	out["again"] = is_again(rec, uid, slots)
	out["cost"] = 0 if bool(out["again"]) else 1
	for s in slots:
		var i := int(s)
		(out["rows"] as Array).append({"slot": i, "aff": String((p["rolls"][i] as Dictionary)["id"]),
			"view": view(String(p["id"]), p["rolls"], i)})
	if not s4.is_empty():
		var r := range_of(String(p["id"]), p["rolls"], int(s4["slot"]), String(s4["cat"]))
		r["slot"] = int(s4["slot"])
		r["cat"] = String(s4["cat"])
		out["s4"] = r
	var after := rec.duplicate(true)
	note_check(after, uid, slots, {})
	out["p4"] = {"from": p4_cut(rec, held), "to": p4_cut(after, held)}
	return out


## Write a precheck into [param rec] (check_why must have said "")
static func note_check(rec: Dictionary, uid: int, slots: Array, s4: Dictionary) -> void:
	var ch := int(rec.get("chapter", 1))
	var again := is_again(rec, uid, slots)
	if not rec.has("checks"):
		rec["checks"] = []
	if not rec.has("spent"):
		rec["spent"] = {}
	var at: Array = []
	for s in slots:
		at.append(int(s))
	(rec["checks"] as Array).append({"uid": uid, "ch": ch, "slots": at, "s4": s4.duplicate(true), "again": again})
	if not again:
		rec["spent"][str(ch)] = spent(rec, ch) + 1
#endregion


#region 08P4
## 08P4: percentage points off the chapter's later ordinary searches: different pieces prechecked this chapter, three
## at most (looks again do not count)
static func p4_cut(rec: Dictionary, held: Array) -> int:
	if not held.has(P4):
		return 0
	var ch := int(rec.get("chapter", 1))
	var seen := {}
	for c in rec.get("checks", []):
		var row: Dictionary = c
		if int(row["ch"]) == ch and not bool(row.get("again", false)):
			seen[int(row["uid"])] = true
	return mini(int(NUMBERS["p4_max"]), seen.size() * int(NUMBERS["p4_step"]))


## The real ordinary search's encounter curve (standard node rules), in percent
static func curve() -> Array[float]:
	var rules := load("res://data/node_rules/standard.tres")
	var out: Array[float] = []
	var sr: SearchRules = rules.get("search") if rules != null and "search" in rules else null
	if sr == null:
		sr = SearchRules.new()
	for k in sr.encounter_curve.size():
		out.append(sr.encounter_chance(k) * 100.0)
	return out


## The k-th search's encounter chance with [param cut] points off, in percent, never below 0
static func chance(k: int, cut: int) -> float:
	var c := curve()
	if c.is_empty():
		return 0.0
	return maxf(0.0, c[clampi(k, 0, c.size() - 1)] - float(cut))
#endregion


#region 08P1 / 08P3 (on the board)
## 08P1: the categories a map can offer: those with a legal candidate on any of [param ids] (the map's equipment)
static func p1_cats(ids: Array) -> Array[String]:
	var out: Array[String] = []
	for raw in ids:
		var def := def_of(String(raw))
		if def == null or ItemAffixes.slot_range(def.rarity).y <= 0:
			continue     # a white piece rolls no slot
		for aid in ItemAffixes.candidates(def, items())["ok"]:
			var c := cat_of(String(aid))
			if c != "" and not out.has(c):
				out.append(c)
	var sorted: Array[String] = []
	for c in CATS:
		if out.has(c):
			sorted.append(c)
	return sorted


## The affixes of [param inst] in force on [param board] now (space ones only when their condition holds)
static func active_of(board: GridInventory, inst: ItemInstance, deep: Dictionary = {}) -> Array[String]:
	var out: Array[String] = []
	var data := ItemAffixes.of(inst)
	if data.is_empty():
		return out
	var d := deep if not deep.is_empty() else EarthHeaven.depths(board)
	var need := int((table().get(String(ItemAffixes.ROOM), {}) as Dictionary).get("min_free", 2))
	for raw in data.get("rolls", []):
		var aid := String((raw as Dictionary).get("id", ""))
		match aid:
			"edge":
				if BuildLayers.touches_edge(inst, d):
					out.append(aid)
			"room":
				if BuildLayers.room_ok(board, inst.uid, need):
					out.append(aid)
			_:
				out.append(aid)
	return out


## 08P1 on a built board ([param uids] practice uid → instance uid of the pieces in the equipment area): the prechecked
## pieces with a random affix of [param cat] in force, four at most: {rows [uid], over [uid], shield}
static func p1_of(rec: Dictionary, board: GridInventory, uids: Dictionary, cat: String) -> Dictionary:
	var rows: Array = []
	var over: Array = []
	if board != null and cat != "":
		var deep := EarthHeaven.depths(board)
		var keys := uids.keys()
		keys.sort()
		for u in keys:
			var inst := board.get_item(int(uids[u]))
			if inst == null or not checked(rec, int(u)):
				continue
			var hit := false
			for aid in active_of(board, inst, deep):
				if cat_of(aid) == cat:
					hit = true
			if not hit:
				continue
			if rows.size() < int(NUMBERS["p1_max"]):
				rows.append(int(u))
			else:
				over.append(int(u))
	return {"rows": rows, "over": over, "shield": rows.size() * int(NUMBERS["p1_shield"])}


## 08P3 on a built board: the prechecked pieces of this trip in the equipment area with no affix processing since they
## were taken, four at most: {rows [uid], over [uid], pct}
static func p3_of(rec: Dictionary, pieces: Array, uids: Dictionary) -> Dictionary:
	var rows: Array = []
	var over: Array = []
	var keys := uids.keys()
	keys.sort()
	for u in keys:
		var p := piece(pieces, int(u))
		if p.is_empty() or not checked(rec, int(u)) or int(p.get("proc", 0)) > 0:
			continue
		if rows.size() < int(NUMBERS["p3_max"]):
			rows.append(int(u))
		else:
			over.append(int(u))
	return {"rows": rows, "over": over, "pct": rows.size() * int(NUMBERS["p3_pct"])}
#endregion


## JSON gives numbers back as floats: make the record's whole numbers ints again
static func ints(v: Variant) -> Variant:
	if v is float and is_equal_approx(float(v), round(float(v))):
		return int(v)
	if v is Array:
		var out: Array = []
		for x in v:
			out.append(ints(x))
		return out
	if v is Dictionary:
		var out := {}
		for k in v:
			out[k] = ints(v[k])
		return out
	return v
