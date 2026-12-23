## P07-L2-11: the gardener's pouch (百草囊) and eight character cards as pure rules over a practice record (never a
## real run's state). The cards: 06P1 mix, 06P2 keep the seed, 06P3 transplant, 06P4 first taste (passives); 06S1
## soup, 06S2 hand on, 06S3 borrowed soil, 06S4 graft (event cards).
##
## The pouch: at the start of a fight, the distinct crop kinds (item defs with the real `plantable` tag) that count, 3
## temporary shield a kind, four kinds at most (12). A carried piece counts when it was found this chapter at a search
## point that drew from the natural pool (a grove pick of a resource node; see [constant SRC_NATURAL]). Self-brought,
## gifts, ordinary buys, made items and older chapters' finds do not count; the cards add the reasons of their own.
##
## A piece is one crop in the practice, named by its own practice uid (never an item instance): {uid, id, src, ch
## (the chapter it came in), at (the point), held, gone ("" while held; eaten / cooked / soup / sold / entrusted /
## dropped / given / left), ground (the point it was put down at)}. The record keeps per-chapter histories (06P2 /
## 06P3 / 06P4), the event card targets (06S2 / 06S3 / 06S4) and the open event; see [P07GardenerSeedPractice].
class_name P07GardenerSeed
extends RefCounted

const NUMBERS := {
	"per_kind": 3, "max_kinds": 4,
	"p1": [[4, 12], [3, 8], [2, 4]],     # [kinds at least, extra heal], the highest only
	"p2_keep": 2, "p3_keep": 2, "p4_xp": 3, "p4_max": 4,
	"s1_heal": 24, "s1_pct": 50,
}

const PLANT_TAG := &"plantable"

#region where a piece came from
const SRC_NATURAL := "natural"   # a search point drawing from the natural pool (a grove pick)
const SRC_PLAIN := "plain"       # an ordinary search point that is not natural
const SRC_OWN := "own"           # brought along at the start
const SRC_GIFT := "gift"         # given
const SRC_SHOP := "shop"         # an ordinary buy
const SRC_MADE := "made"         # a transformed product
const SOURCES: Array[String] = [SRC_NATURAL, SRC_PLAIN, SRC_OWN, SRC_GIFT, SRC_SHOP, SRC_MADE]
## Searched by your own hand (06P3 / 06P4 "亲搜 / 亲采")
const OWN_HAND: Array[String] = [SRC_NATURAL, SRC_PLAIN]
#endregion

#region why a kind counts
const R_NATURAL := "natural"   # carried, found this chapter at a natural point
const R_P2 := "p2"             # 06P2: eaten / cooked this chapter, one of the first two kinds
const R_P3 := "p3"             # 06P3: carried, found this chapter at an ordinary point, one of the first two kinds
const R_S2 := "s2"             # 06S2: handed on from the last chapter and still carried
const R_S3 := "s3"             # 06S3: borrowed soil on this chapter's last deal, still carried
const R_S4 := "s4"             # 06S4: grafted this chapter, still carried
const REASON_ORDER: Array[String] = [R_NATURAL, R_P2, R_P3, R_S2, R_S3, R_S4]
#endregion

#region why a piece does not count (by itself)
const W_OK := ""
const W_NOT_PLANT := "not_plant"   # no plantable tag
const W_SOURCE := "source"         # self-brought / gift / bought / made
const W_PLAIN := "plain"           # an ordinary point (only 06P3 counts those)
const W_OLD := "old"               # an older chapter's find
const W_GONE := "gone"             # not in hand
#endregion

#region refusals of an action
const X_OK := ""
const X_NOT_HELD := "not_held"        # the card is not held
const X_NO_EVENT := "no_event"        # no matching event is open
const X_USED := "used"                # the card was used on this event already
const X_NOT_HERE := "not_here"        # not one of the pieces this asks for
const X_SAME := "same"                # 06S1: two of one kind / 06S4: the same kind
const X_NOT_COUNTED := "not_counted"  # 06S1: a piece that does not count now
const X_NOT_PLANT := "not_plant"      # not a crop
const X_NOT_THIS := "not_this"        # 06S2: not found this chapter at a natural point
const X_AGAIN := "again"              # 06S2: the piece handed on last time
const X_COUNTED := "counted"          # 06S4: that kind counts already
const X_GONE := "gone"                # not in hand
const X_NOT_EDIBLE := "not_edible"    # cannot be eaten raw (the real food rule)
const X_NOT_FOOD := "not_food"        # not an ingredient (cannot go in a dish)
#endregion

static var _items: ItemDatabase = null


static func items() -> ItemDatabase:
	if _items == null:
		_items = ItemDatabase.new()
		_items.load_dir()
	return _items


static func def_of(id: String) -> ItemDef:
	return items().get_def(StringName(id)) if id != "" else null


static func is_plant(id: String) -> bool:
	var d := def_of(id)
	return d != null and d.has_tag(PLANT_TAG)


## Raw eating as a run allows it (fruits of the canteen table, food with eat steps)
static func is_edible(id: String) -> bool:
	return FoodModule.is_edible(def_of(id))


## Can go in a dish (an ingredient)
static func is_ingredient(id: String) -> bool:
	var d := def_of(id)
	return d != null and Canteen.is_ingredient(d)


static func name_of(id: String) -> String:
	var d := def_of(id)
	return Names.of(d) if d != null else id


#region pieces
static func piece(rec: Dictionary, uid: int) -> Dictionary:
	for p in rec.get("pieces", []):
		if int((p as Dictionary)["uid"]) == uid:
			return p
	return {}


static func held_pieces(rec: Dictionary) -> Array:
	var out: Array = []
	for p in rec.get("pieces", []):
		if bool((p as Dictionary)["held"]):
			out.append(p)
	return out


## Why [param p] does not count by itself in chapter [param ch] (W_OK = it does)
static func base_why(p: Dictionary, ch: int) -> String:
	if not is_plant(String(p["id"])):
		return W_NOT_PLANT
	if not bool(p["held"]):
		return W_GONE
	var src := String(p["src"])
	if src == SRC_PLAIN:
		return W_PLAIN
	if src != SRC_NATURAL:
		return W_SOURCE
	if int(p["ch"]) != ch:
		return W_OLD
	return W_OK
#endregion


#region the pouch
## The kinds that count now: {rows [{id, why, uids}] (four at most, in [constant REASON_ORDER] then first piece),
## over [{id, why}] (counted beyond four), kinds, shield, p1 (06P1's extra heal when held, else 0)}.
## [param held] the character cards held
static func pouch(rec: Dictionary, held: Array) -> Dictionary:
	var ch := int(rec.get("chapter", 1))
	var by_kind := {}   # id → {id, why, uids}
	var order: Array[String] = []
	for why in REASON_ORDER:
		for row in _reason_rows(rec, held, ch, why):
			var id := String(row["id"])
			if by_kind.has(id):
				for u in row["uids"]:
					if not (by_kind[id]["uids"] as Array).has(u):
						(by_kind[id]["uids"] as Array).append(u)
				continue
			by_kind[id] = {"id": id, "why": why, "uids": (row["uids"] as Array).duplicate()}
			order.append(id)
	var rows: Array = []
	var over: Array = []
	var top := int(NUMBERS["max_kinds"])
	for id in order:
		if rows.size() < top:
			rows.append(by_kind[id])
		else:
			over.append({"id": id, "why": String(by_kind[id]["why"])})
	var kinds := rows.size()
	return {"rows": rows, "over": over, "kinds": kinds, "shield": kinds * int(NUMBERS["per_kind"]),
		"p1": mix_extra(kinds) if held.has("06P1") else 0}


## Rows [{id, uids}] one reason gives (in first-piece order)
static func _reason_rows(rec: Dictionary, held: Array, ch: int, why: String) -> Array:
	var out: Array = []
	var seen := {}
	match why:
		R_NATURAL:
			for p in rec.get("pieces", []):
				if base_why(p, ch) == W_OK:
					_add(out, seen, String(p["id"]), int(p["uid"]))
		R_P2:
			if held.has("06P2"):
				for id in kept(rec, ch):
					_add(out, seen, String(id), 0)
		R_P3:
			if held.has("06P3"):
				var first := plain_first(rec, ch)
				for p in held_pieces(rec):
					if String(p["src"]) == SRC_PLAIN and int(p["ch"]) == ch and first.has(String(p["id"])):
						_add(out, seen, String(p["id"]), int(p["uid"]))
		R_S2:
			var s2: Dictionary = rec.get("s2", {})
			if held.has("06S2") and int(s2.get("uid", 0)) > 0 and int(s2.get("from", 0)) == ch - 1:
				_target_row(rec, out, seen, int(s2["uid"]))
		R_S3:
			var s3: Dictionary = rec.get("s3", {})
			if held.has("06S3") and int(s3.get("uid", 0)) > 0 and int(s3.get("ch", 0)) == ch:
				_target_row(rec, out, seen, int(s3["uid"]))
		R_S4:
			var s4: Dictionary = rec.get("s4", {})
			if held.has("06S4") and int(s4.get("uid", 0)) > 0 and int(s4.get("ch", 0)) == ch:
				_target_row(rec, out, seen, int(s4["uid"]))
	return out


static func _target_row(rec: Dictionary, out: Array, seen: Dictionary, uid: int) -> void:
	var p := piece(rec, uid)
	if not p.is_empty() and bool(p["held"]) and is_plant(String(p["id"])):
		_add(out, seen, String(p["id"]), uid)


static func _add(out: Array, seen: Dictionary, id: String, uid: int) -> void:
	if seen.has(id):
		if uid > 0 and not (out[int(seen[id])]["uids"] as Array).has(uid):
			(out[int(seen[id])]["uids"] as Array).append(uid)
		return
	seen[id] = out.size()
	out.append({"id": id, "uids": [uid] if uid > 0 else []})


## Does [param uid] count now (one of the pouch rows' pieces)
static func counts(pouch_now: Dictionary, uid: int) -> bool:
	for row in pouch_now["rows"]:
		if (row["uids"] as Array).has(uid):
			return true
	return false


## Does the kind [param id] count now
static func kind_counts(pouch_now: Dictionary, id: String) -> bool:
	for row in pouch_now["rows"]:
		if String(row["id"]) == id:
			return true
	return false


## The reason a counted piece counts ("" = it does not)
static func reason_of(pouch_now: Dictionary, uid: int) -> String:
	for row in pouch_now["rows"]:
		if (row["uids"] as Array).has(uid):
			return String(row["why"])
	return ""
#endregion


#region the passives
## 06P1: the extra heal for [param kinds] (the highest tier only)
static func mix_extra(kinds: int) -> int:
	for tier in NUMBERS["p1"]:
		if kinds >= int(tier[0]):
			return int(tier[1])
	return 0


## 06P2: the kinds kept in chapter [param ch] (the first two eaten or cooked while counting)
static func kept(rec: Dictionary, ch: int) -> Array:
	return (rec.get("p2", {}) as Dictionary).get(str(ch), [])


## 06P3: the first two crop kinds found by hand at ordinary points in chapter [param ch]
static func plain_first(rec: Dictionary, ch: int) -> Array:
	return (rec.get("p3", {}) as Dictionary).get(str(ch), [])


## 06P4: the kinds tasted for experience in chapter [param ch]
static func tasted(rec: Dictionary, ch: int) -> Array:
	return (rec.get("p4", {}) as Dictionary).get(str(ch), [])


## After [param p] is eaten or cooked while it counted: the 06P2 history gains its kind when it is one of the first
## two of the chapter. Returns true when it was added
static func note_kept(rec: Dictionary, p: Dictionary, counted: bool) -> bool:
	if not counted:
		return false
	var ch := int(rec.get("chapter", 1))
	var list: Array = kept(rec, ch).duplicate()
	var id := String(p["id"])
	if list.has(id) or list.size() >= int(NUMBERS["p2_keep"]):
		return false
	list.append(id)
	(rec["p2"] as Dictionary)[str(ch)] = list
	return true


## A crop found by hand at an ordinary point: the 06P3 history gains its kind when it is one of the first two
static func note_plain(rec: Dictionary, id: String) -> bool:
	if not is_plant(id):
		return false
	var ch := int(rec.get("chapter", 1))
	var list: Array = plain_first(rec, ch).duplicate()
	if list.has(id) or list.size() >= int(NUMBERS["p3_keep"]):
		return false
	list.append(id)
	(rec["p3"] as Dictionary)[str(ch)] = list
	return true


## 06P4 (Codex garden-a2 6): does [param p] keep its own-hand pick standing in chapter [param ch], apart from the pouch?
## Natural: found this chapter, or the 06S2 piece carried from the chapter before. Ordinary: 06P3 held, found this chapter
## and one of its first two kinds. Borrowed soil (06S3) and grafting (06S4) never give it. Not read: whether it is still
## in hand (eating takes it out first; [param counted] was read before)
static func own_pick(rec: Dictionary, held: Array, p: Dictionary, ch: int) -> bool:
	var at := int(p.get("ch", 0))
	match String(p["src"]):
		SRC_NATURAL:
			if at == ch:
				return true
			var s2: Dictionary = rec.get("s2", {})
			return held.has("06S2") and at == ch - 1 and int(s2.get("uid", 0)) == int(p.get("uid", -1)) and int(s2.get("from", 0)) == at
		SRC_PLAIN:
			return held.has("06P3") and at == ch and plain_first(rec, ch).has(String(p["id"]))
	return false


## 06P4: experience for eating [param p] (it counted and came by your own hand), 0 = none. Adds to the history
static func taste(rec: Dictionary, held: Array, p: Dictionary, counted: bool) -> int:
	if not held.has("06P4") or not counted or not OWN_HAND.has(String(p["src"])):
		return 0
	var ch := int(rec.get("chapter", 1))
	if not own_pick(rec, held, p, ch):
		return 0     # QA-Gardener-Eligibility (Codex garden-a2 6): borrowed soil and grafting only put it in the pouch
	var list: Array = tasted(rec, ch).duplicate()
	var id := String(p["id"])
	if list.has(id) or list.size() >= int(NUMBERS["p4_max"]):
		return 0
	list.append(id)
	(rec["p4"] as Dictionary)[str(ch)] = list
	var xp := int(NUMBERS["p4_xp"])
	rec["xp"] = int(rec.get("xp", 0)) + xp
	return xp
#endregion


#region the event cards
## 06S1: why the soup of [param a] and [param b] cannot be made (X_OK = it can)
static func soup_why(rec: Dictionary, held: Array, a: int, b: int) -> String:
	if not held.has("06S1"):
		return X_NOT_HELD
	var pa := piece(rec, a)
	var pb := piece(rec, b)
	if pa.is_empty() or pb.is_empty() or a == b:
		return X_NOT_HERE
	if not bool(pa["held"]) or not bool(pb["held"]):
		return X_GONE
	if String(pa["id"]) == String(pb["id"]):
		return X_SAME
	var now := pouch(rec, held)
	if not counts(now, a) or not counts(now, b):
		return X_NOT_COUNTED
	return X_OK


## 06S2: why [param uid] cannot be handed on at this chapter's end
static func hand_on_why(rec: Dictionary, held: Array, uid: int) -> String:
	if not held.has("06S2"):
		return X_NOT_HELD
	var p := piece(rec, uid)
	if p.is_empty():
		return X_NOT_HERE
	if not bool(p["held"]):
		return X_GONE
	if not is_plant(String(p["id"])):
		return X_NOT_PLANT
	var s2: Dictionary = rec.get("s2", {})
	if int(s2.get("uid", 0)) == uid:
		return X_AGAIN
	if String(p["src"]) != SRC_NATURAL or int(p["ch"]) != int(rec.get("chapter", 1)):
		return X_NOT_THIS
	return X_OK


## 06S3: why [param uid] of the deal [param bought] cannot get the borrowed soil
static func soil_why(rec: Dictionary, held: Array, uid: int, bought: Array) -> String:
	if not held.has("06S3"):
		return X_NOT_HELD
	if not bought.has(uid):
		return X_NOT_HERE
	var p := piece(rec, uid)
	if p.is_empty():
		return X_NOT_HERE
	if not bool(p["held"]):
		return X_GONE
	if not is_plant(String(p["id"])):
		return X_NOT_PLANT
	return X_OK


## 06S4: why [param give] (one of the fresh finds [param fresh]) cannot be given up for [param uid]
static func graft_why(rec: Dictionary, held: Array, give: int, uid: int, fresh: Array) -> String:
	if not held.has("06S4"):
		return X_NOT_HELD
	if not fresh.has(give):
		return X_NOT_HERE
	var g := piece(rec, give)
	var p := piece(rec, uid)
	if g.is_empty() or p.is_empty() or fresh.has(uid):
		return X_NOT_HERE
	if not bool(g["held"]) or not bool(p["held"]):
		return X_GONE
	if not is_plant(String(g["id"])) or not is_plant(String(p["id"])):
		return X_NOT_PLANT
	if String(g["id"]) == String(p["id"]):
		return X_SAME
	var s4: Dictionary = rec.get("s4", {})
	if int(s4.get("uid", 0)) == uid and int(s4.get("ch", 0)) == int(rec.get("chapter", 1)):
		return X_COUNTED
	var rest := rec.duplicate(true)
	(piece(rest, give) as Dictionary)["held"] = false
	rest["s4"] = {}
	if kind_counts(pouch(rest, held), String(p["id"])):
		return X_COUNTED
	return X_OK
#endregion


#region previews
## What changes in the pouch between [param before] and [param after]: {gain [ids], lose [ids], kinds_from, kinds_to,
## shield_from, shield_to}
static func diff(before: Dictionary, after: Dictionary) -> Dictionary:
	var a := _ids(before)
	var b := _ids(after)
	var gain: Array = []
	var lose: Array = []
	for id in b:
		if not a.has(id):
			gain.append(id)
	for id in a:
		if not b.has(id):
			lose.append(id)
	return {"gain": gain, "lose": lose, "kinds_from": int(before["kinds"]), "kinds_to": int(after["kinds"]),
		"shield_from": int(before["shield"]), "shield_to": int(after["shield"])}


static func _ids(p: Dictionary) -> Array:
	var out: Array = []
	for row in p["rows"]:
		out.append(String(row["id"]))
	return out
#endregion
