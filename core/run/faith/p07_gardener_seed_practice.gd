## P07-L2-11: a "eat it or keep it" practice for the gardener over the sample points ([P07GardenerSeedPoints]); the
## rules are [P07GardenerSeed], the cards [P07GardenerSeedCards], the fights [P07GardenerSeedFight].
##
## The practice owns its chapter, the pieces in hand (each with its own practice uid, source and chapter), the ground
## where pieces were put down, a gold purse and a record next to them: 06P2 / 06P3 / 06P4 histories per chapter, the
## 06S2 / 06S3 / 06S4 targets, each card use, each fight's pouch and a log. Nothing here touches a run, the account,
## files, the global random stream or the item counter (fights hand the counter back).
##
## Events: a natural search opens a harvest (06S4 can be used once on it), a buy opens a deal (06S3 once on it); any
## other action closes the open event. 06S1 is used before a fight ([method fight]), 06S2 at the chapter's end
## ([method end_chapter]). Every card use has a preview ([method soup_look], [method soil_look], [method graft_look],
## [method hand_on_look]) that changes nothing: not confirming is the cancel. A refused action changes nothing.
class_name P07GardenerSeedPractice
extends RefCounted

const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const K := preload("res://core/run/faith/p07_gardener_seed_cards.gd")
const PT := preload("res://core/run/faith/p07_gardener_seed_points.gd")

const START_AT := "start"
## A piece whose kind is past the four kinds
const OVER := "over"

#region refusals of an action besides the rules'
const X_OTHER_CHAPTER := "other_chapter"   # not a point of this chapter
const X_SEARCHED := "searched"             # searched already this chapter
const X_NOT_SEARCH := "not_search"         # not a search point
const X_NOT_SHOP := "not_shop"             # not a shop
const X_NO_GOLD := "no_gold"               # not enough gold
const X_NOT_ON_GROUND := "not_on_ground"   # not on the ground here
const X_LAST := "last_chapter"             # the practice has no chapter after this
#endregion

## Sample routes: steps {do, at / ref / give / keep / ids, card}. A ref is ["find", n] (the n-th piece found on the
## route, 1 based) or ["start", n] (the n-th starting piece). A step with a card is a card use: it is left out unless
## the variant is "use"
const ROUTES := {
	# 06P2 / 06P4: the only honeydew of the chapter is eaten
	"eat_last": [{"do": "search", "at": "n3"}, {"do": "eat", "ref": ["find", 3]}],
	# 06P2 / 06P4 cannot act: the honeydew stays, the fruit brought along is eaten
	"eat_own": [{"do": "search", "at": "n3"}, {"do": "eat", "ref": ["start", 2]}],
	# 06P3: a turnip from an ordinary point
	"plain": [{"do": "search", "at": "o1"}],
	# 06P3 cannot act: only natural finds
	"natural": [{"do": "search", "at": "n2"}],
	# 06S2: the honeydew handed on at the chapter's end
	"hand_on": [{"do": "search", "at": "n3"}, {"do": "end", "ref": ["find", 3], "card": "06S2"}],
	# 06S3: a black bean bought, the borrowed soil on it
	"soil": [{"do": "buy", "at": "m1", "ids": ["black_bean"]}, {"do": "soil", "ref": ["find", 1], "card": "06S3"}],
	# 06S4: one of three fresh black beans given up for the pear that was a gift
	"graft": [{"do": "search", "at": "n2"}, {"do": "graft", "give": ["find", 2], "keep": ["start", 3], "card": "06S4"}],
}
const ROUTE_KEYS: Array[String] = ["eat_last", "eat_own", "plain", "natural", "hand_on", "soil", "graft"]
const NONE := "none"
const HOLD := "hold"
const USE := "use"
const VARIANTS: Array[String] = [NONE, HOLD, USE]

var record: Dictionary = {}
## The five qual slots: [{slot, card}] ([P07GardenerSeedCards])
var picks: Array = []
var faithless := true
## What was done, to replay (undo, read back): [verb, args]
var acts: Array = []


static func open(cards: Array = [], opts: Dictionary = {}) -> P07GardenerSeedPractice:
	var p := P07GardenerSeedPractice.new()
	p.faithless = bool(opts.get("faithless", true))
	p.record = new_record(int(opts.get("gold", PT.GOLD)))
	for c in cards:
		p.take(String(c))
	p._log({"act": "open", "held": p.held(), "pieces": p.record["pieces"].size()})
	return p


static func new_record(purse: int) -> Dictionary:
	var rec := {
		"chapter": 1, "here": START_AT, "next_uid": 1, "pieces": [], "searched": [], "grounds": {},
		"p2": {}, "p3": {}, "p4": {}, "xp": 0, "s2": {}, "s3": {}, "s4": {}, "event": {},
		"gold": purse, "gold0": purse, "uses": [], "fights": [], "log": [],
	}
	for row in PT.START:
		_add_piece(rec, String(row[0]), String(row[1]), START_AT)
	return rec


static func _add_piece(rec: Dictionary, id: String, src: String, at: String) -> int:
	var uid := int(rec["next_uid"])
	rec["next_uid"] = uid + 1
	(rec["pieces"] as Array).append({"uid": uid, "id": id, "src": src, "ch": int(rec["chapter"]), "at": at,
		"held": true, "gone": "", "ground": ""})
	return uid


#region reading
func chapter() -> int:
	return int(record["chapter"])


func here() -> String:
	return String(record["here"])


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
		acts.append(["take", card])
		_log({"act": "take", "slot": at, "card": card})
	return why


func piece(uid: int) -> Dictionary:
	return R.piece(record, uid)


func pieces() -> Array:
	return record["pieces"]


func held_pieces() -> Array:
	return R.held_pieces(record)


## The pouch now (as a fight starting now would take it)
func pouch() -> Dictionary:
	return R.pouch(record, held())


func shield_now() -> int:
	return int(pouch()["shield"])


## Each piece with its standing: {uid, id, src, ch, held, gone, ground, counts (this piece counts), why (the pouch
## reason, or why it does not: a base refusal or "over" = its kind is past the four), kind (its kind counts by another
## piece or reason)}
func piece_rows() -> Array:
	var now := pouch()
	var over := {}
	for o in now["over"]:
		over[String(o["id"])] = true
	var out: Array = []
	for p in pieces():
		var reason := R.reason_of(now, int(p["uid"]))
		var row: Dictionary = (p as Dictionary).duplicate()
		row["counts"] = reason != ""
		row["kind"] = R.kind_counts(now, String(p["id"]))
		row["why"] = reason
		if reason == "":
			var base := R.base_why(p, chapter())
			row["why"] = OVER if over.has(String(p["id"])) and bool(p["held"]) and base == R.W_OK else base
		out.append(row)
	return out


func event() -> Dictionary:
	return record["event"]


func ground(at: String = "") -> Array:
	return (record["grounds"] as Dictionary).get(at if at != "" else here(), [])
#endregion


#region finding and buying
func search(key: String) -> String:
	var pt := PT.point(key)
	if pt.is_empty() or int(pt["ch"]) != chapter():
		return X_OTHER_CHAPTER
	if String(pt["kind"]) == PT.KIND_SHOP:
		return X_NOT_SEARCH
	if (record["searched"] as Array).has(key):
		return X_SEARCHED
	_close_event()
	(record["searched"] as Array).append(key)
	record["here"] = key
	var src := PT.source_of(key)
	var got: Array = []
	var first: Array = []
	for f in pt["finds"]:
		var id := String(f)
		got.append(_add_piece(record, id, src, key))
		if src == R.SRC_PLAIN and R.note_plain(record, id):
			first.append(id)
	if src == R.SRC_NATURAL:
		record["event"] = {"kind": "harvest", "at": key, "uids": got.duplicate(), "used": false}
	acts.append(["search", key])
	_log({"act": "search", "at": key, "src": src, "uids": got, "first": first, "shield": shield_now()})
	return R.X_OK


func go(key: String) -> String:
	var pt := PT.point(key)
	if key != START_AT and (pt.is_empty() or int(pt["ch"]) != chapter()):
		return X_OTHER_CHAPTER
	_close_event()
	record["here"] = key
	acts.append(["go", key])
	_log({"act": "go", "at": key})
	return R.X_OK


func buy(key: String, ids: Array) -> String:
	var pt := PT.point(key)
	if pt.is_empty() or int(pt["ch"]) != chapter():
		return X_OTHER_CHAPTER
	if String(pt["kind"]) != PT.KIND_SHOP:
		return X_NOT_SHOP
	for id in ids:
		if not (pt["goods"] as Array).has(String(id)):
			return R.X_NOT_HERE
	if ids.is_empty():
		return R.X_NOT_HERE
	var cost := PT.PRICE * ids.size()
	if cost > gold():
		return X_NO_GOLD
	_close_event()
	record["here"] = key
	record["gold"] = gold() - cost
	var got: Array = []
	for id in ids:
		got.append(_add_piece(record, String(id), R.SRC_SHOP, key))
	record["event"] = {"kind": "deal", "at": key, "uids": got.duplicate(), "used": false}
	acts.append(["buy", key, ids.duplicate()])
	_log({"act": "buy", "at": key, "uids": got, "cost": cost, "gold": gold()})
	return R.X_OK
#endregion


#region what leaves the hand
## Eat raw (only what a run lets you eat raw: the fruits)
func eat(uid: int) -> String:
	var p := piece(uid)
	var why := _in_hand(p)
	if why != R.X_OK:
		return why
	if not R.is_edible(String(p["id"])):
		return R.X_NOT_EDIBLE
	_close_event()
	var counted := R.counts(pouch(), uid)
	var before := shield_now()
	_leave(p, "eaten")
	var keep := R.note_kept(record, p, counted)
	var xp := R.taste(record, held(), p, counted)
	acts.append(["eat", uid])
	_log({"act": "eat", "uid": uid, "id": String(p["id"]), "counted": counted, "kept": keep and holds("06P2"), "xp": xp,
		"from": before, "to": shield_now()})
	return R.X_OK


## Put in a dish (a sample: a run has no cooking of vegetables on the road)
func cook(uid: int) -> String:
	var p := piece(uid)
	var why := _in_hand(p)
	if why != R.X_OK:
		return why
	if not R.is_ingredient(String(p["id"])):
		return R.X_NOT_FOOD
	_close_event()
	var counted := R.counts(pouch(), uid)
	var before := shield_now()
	_leave(p, "cooked")
	var keep := R.note_kept(record, p, counted)
	acts.append(["cook", uid])
	_log({"act": "cook", "uid": uid, "id": String(p["id"]), "counted": counted, "kept": keep and holds("06P2"), "from": before,
		"to": shield_now()})
	return R.X_OK


func sell(uid: int) -> String:
	return _away(uid, "sold")


func entrust(uid: int) -> String:
	return _away(uid, "entrusted")


func drop(uid: int) -> String:
	var p := piece(uid)
	var why := _in_hand(p)
	if why != R.X_OK:
		return why
	_close_event()
	var before := shield_now()
	_leave(p, "dropped")
	p["ground"] = here()
	var g: Array = ground().duplicate()
	g.append(uid)
	(record["grounds"] as Dictionary)[here()] = g
	acts.append(["drop", uid])
	_log({"act": "drop", "uid": uid, "id": String(p["id"]), "at": here(), "from": before, "to": shield_now()})
	return R.X_OK


## Pick a piece put down here up again (the same piece: it counts once)
func pick(uid: int) -> String:
	var p := piece(uid)
	if p.is_empty() or bool(p["held"]) or not ground().has(uid):
		return X_NOT_ON_GROUND
	_close_event()
	var before := shield_now()
	var g: Array = ground().duplicate()
	g.erase(uid)
	(record["grounds"] as Dictionary)[here()] = g
	p["held"] = true
	p["gone"] = ""
	p["ground"] = ""
	acts.append(["pick", uid])
	_log({"act": "pick", "uid": uid, "id": String(p["id"]), "at": here(), "from": before, "to": shield_now()})
	return R.X_OK


func _away(uid: int, how: String) -> String:
	var p := piece(uid)
	var why := _in_hand(p)
	if why != R.X_OK:
		return why
	_close_event()
	var before := shield_now()
	_leave(p, how)
	if how == "sold":
		record["gold"] = gold() + PT.SELL
	acts.append([how, uid])
	_log({"act": how, "uid": uid, "id": String(p["id"]), "from": before, "to": shield_now()})
	return R.X_OK


static func _in_hand(p: Dictionary) -> String:
	if p.is_empty():
		return R.X_NOT_HERE
	if not bool(p["held"]):
		return R.X_GONE
	return R.X_OK


static func _leave(p: Dictionary, how: String) -> void:
	p["held"] = false
	p["gone"] = how
#endregion


#region event cards
func _close_event() -> void:
	record["event"] = {}


func _open(kind: String) -> Dictionary:
	var e := event()
	return e if String(e.get("kind", "")) == kind else {}


## What a change would do to the pouch: {why, before, after, diff, lapse (the old target that stops counting, 0 =
## none)}; [param change] edits a copy of the record
func _look(why: String, change: Callable, lapse: int = 0) -> Dictionary:
	var before := pouch()
	if why != R.X_OK:
		return {"why": why, "before": before, "after": before, "diff": R.diff(before, before), "lapse": 0}
	var copy := record.duplicate(true)
	change.call(copy)
	var after := R.pouch(copy, held())
	return {"why": why, "before": before, "after": after, "diff": R.diff(before, after), "lapse": lapse}


## 06S1 before the next fight: the soup of [param a] and [param b]
func soup_look(a: int, b: int) -> Dictionary:
	return _look(R.soup_why(record, held(), a, b), _soup_into.bind(a, b, held()))


## The two pieces go into the soup (a dish: 06P2 keeps their kinds when they counted). Returns the kinds kept
static func _soup_into(rec: Dictionary, a: int, b: int, cards: Array) -> Array:
	var now := R.pouch(rec, cards)
	var kept: Array = []
	for u in [a, b]:
		var p := R.piece(rec, int(u))
		var counted := R.counts(now, int(u))
		_leave(p, "soup")
		if R.note_kept(rec, p, counted):
			kept.append(String(p["id"]))
	return kept


## 06S3 on the open deal: borrowed soil for [param uid]
func soil_look(uid: int) -> Dictionary:
	var d := _open("deal")
	var why := R.X_NO_EVENT if d.is_empty() else (R.X_USED if bool(d["used"]) else R.soil_why(record, held(), uid,
		d["uids"]))
	return _look(why, _soil_into.bind(uid), _lapse_of("s3", uid))


static func _soil_into(rec: Dictionary, uid: int) -> void:
	rec["s3"] = {"uid": uid, "ch": int(rec["chapter"])}


func soil(uid: int) -> String:
	var look := soil_look(uid)
	if String(look["why"]) != R.X_OK:
		return String(look["why"])
	_soil_into(record, uid)
	(record["event"] as Dictionary)["used"] = true
	_use("06S3", {"uid": uid, "lapse": int(look["lapse"])})
	acts.append(["soil", uid])
	_log({"act": "soil", "uid": uid, "id": String(piece(uid)["id"]), "lapse": int(look["lapse"]),
		"from": int(look["before"]["shield"]), "to": shield_now()})
	return R.X_OK


## 06S4 on the open harvest: give up the fresh [param give] so that the carried [param uid] counts
func graft_look(give: int, uid: int) -> Dictionary:
	var h := _open("harvest")
	var why := R.X_NO_EVENT if h.is_empty() else (R.X_USED if bool(h["used"]) else R.graft_why(record, held(), give,
		uid, h["uids"]))
	return _look(why, _graft_into.bind(give, uid), _lapse_of("s4", uid))


static func _graft_into(rec: Dictionary, give: int, uid: int) -> void:
	var g := R.piece(rec, give)
	_leave(g, "given")
	rec["s4"] = {"uid": uid, "ch": int(rec["chapter"]), "gave": String(g["id"])}


func graft(give: int, uid: int) -> String:
	var look := graft_look(give, uid)
	if String(look["why"]) != R.X_OK:
		return String(look["why"])
	_graft_into(record, give, uid)
	(record["event"] as Dictionary)["used"] = true
	_use("06S4", {"give": give, "uid": uid, "lapse": int(look["lapse"])})
	acts.append(["graft", give, uid])
	_log({"act": "graft", "give": give, "uid": uid, "id": String(piece(uid)["id"]), "lapse": int(look["lapse"]),
		"from": int(look["before"]["shield"]), "to": shield_now()})
	return R.X_OK


## The target of [param key] ("s3" / "s4") that a new one would replace (0 = none, or the same piece)
func _lapse_of(key: String, uid: int) -> int:
	var t: Dictionary = record.get(key, {})
	var old := int(t.get("uid", 0))
	if old <= 0 or old == uid or int(t.get("ch", 0)) != chapter():
		return 0
	var p := piece(old)
	return old if not p.is_empty() and bool(p["held"]) else 0


## 06S2 at this chapter's end: hand [param uid] on. {why, piece, next (what counts at the start of the next chapter if
## it is still carried then)}
func hand_on_look(uid: int) -> Dictionary:
	var why := R.hand_on_why(record, held(), uid)
	if chapter() >= PT.CHAPTERS:
		why = X_LAST
	var next := {}
	if why == R.X_OK:
		var copy := record.duplicate(true)
		_turn(copy, uid)
		next = R.pouch(copy, held())
	return {"why": why, "next": next}


func _use(card: String, fields: Dictionary) -> void:
	var row := {"card": card, "ch": chapter()}
	row.merge(fields)
	(record["uses"] as Array).append(row)
#endregion


#region fights and chapters
## A fight now. [param opts]: soup [a, b] (06S1 before it), row (the fight's kit / foe / seconds, default the
## practice's fight). Returns {why, plan, out (the fight read, empty when refused)}
func fight(opts: Dictionary = {}) -> Dictionary:
	var soup: Array = opts.get("soup", [])
	if not soup.is_empty():
		var why := R.soup_why(record, held(), int(soup[0]), int(soup[1]))
		if why != R.X_OK:
			return {"why": why, "plan": {}, "out": {}}
	_close_event()
	var kept: Array = []
	if not soup.is_empty():
		kept = _soup_into(record, int(soup[0]), int(soup[1]), held())
		if not holds("06P2"):
			kept = []
		_use("06S1", {"uids": soup.duplicate()})
	var bag := pouch()
	var plan := {"kinds": int(bag["kinds"]), "shield": int(bag["shield"]), "p1": int(bag["p1"]),
		"soup": int(R.NUMBERS["s1_heal"]) if not soup.is_empty() else 0}
	var row: Dictionary = opts.get("row", {})
	var out := P07GardenerSeedFight.play_plan(plan, row)
	var n := (record["fights"] as Array).size() + 1
	(record["fights"] as Array).append({"n": n, "ch": chapter(), "kinds": plan["kinds"], "shield": plan["shield"],
		"p1": plan["p1"], "soup": plan["soup"], "hp": int(out["my_hp"]), "max": int(out["my_max"]),
		"mix": int((out["mix"] as Dictionary).get("got", 0)), "souped": int((out["soup"] as Dictionary).get("got", 0)),
		"kept": kept})
	acts.append(["fight", soup.duplicate(), row.duplicate(true)])
	_log({"act": "fight", "n": n, "kinds": plan["kinds"], "shield": plan["shield"], "p1": plan["p1"],
		"soup": soup.duplicate(), "kept": kept, "hp": int(out["my_hp"]), "max": int(out["my_max"])})
	return {"why": R.X_OK, "plan": plan, "out": out}


## The chapter ends; 06S2 hands [param uid] on (0 = none). What is on the ground stays behind
func end_chapter(uid: int = 0) -> String:
	if chapter() >= PT.CHAPTERS:
		return X_LAST
	if uid > 0:
		var why := R.hand_on_why(record, held(), uid)
		if why != R.X_OK:
			return why
	_close_event()
	var left := _turn(record, uid)
	if uid > 0:
		_use("06S2", {"uid": uid})
	acts.append(["end", uid])
	_log({"act": "end", "to": chapter(), "uid": uid, "left": left, "shield": shield_now()})
	return R.X_OK


## The next chapter on [param rec]; returns how many pieces stay behind on the ground
static func _turn(rec: Dictionary, uid: int) -> int:
	var left := 0
	for p in rec["pieces"]:
		if String(p["gone"]) == "dropped":
			p["gone"] = "left"
			left += 1
	if uid > 0:
		rec["s2"] = {"uid": uid, "from": int(rec["chapter"])}
	rec["grounds"] = {}
	rec["searched"] = []
	rec["chapter"] = int(rec["chapter"]) + 1
	rec["here"] = START_AT
	rec["event"] = {}
	return left
#endregion


#region log, undo, save
func _log(row: Dictionary) -> void:
	var r := row.duplicate()
	r["ch"] = chapter()
	(record["log"] as Array).append(r)


## Do one act again ([member acts]' form); returns the reason
func replay(a: Array) -> String:
	match String(a[0]):
		"take":
			return take(String(a[1]))
		"search":
			return search(String(a[1]))
		"go":
			return go(String(a[1]))
		"buy":
			return buy(String(a[1]), a[2])
		"eat":
			return eat(int(a[1]))
		"cook":
			return cook(int(a[1]))
		"sold":
			return sell(int(a[1]))
		"entrusted":
			return entrust(int(a[1]))
		"drop":
			return drop(int(a[1]))
		"pick":
			return pick(int(a[1]))
		"soil":
			return soil(int(a[1]))
		"graft":
			return graft(int(a[1]), int(a[2]))
		"fight":
			return String(fight({"soup": a[1], "row": a[2]})["why"])
		"end":
			return end_chapter(int(a[1]))
	return R.X_NOT_HERE


## A copy with the last act taken back (the same start, every act but the last done again)
func undone() -> P07GardenerSeedPractice:
	var p := P07GardenerSeedPractice.open([], {"faithless": faithless, "gold": int(record["gold0"])})
	for i in maxi(0, acts.size() - 1):
		p.replay(acts[i])
	return p


func to_dict() -> Dictionary:
	return {"v": 1, "record": record.duplicate(true), "picks": picks.duplicate(true), "faithless": faithless,
		"acts": acts.duplicate(true)}


static func from_dict(d: Dictionary) -> P07GardenerSeedPractice:
	var p := P07GardenerSeedPractice.new()
	p.record = ints(d.get("record", {}))
	p.picks = ints(d.get("picks", []))
	p.faithless = bool(d.get("faithless", true))
	p.acts = ints(d.get("acts", []))
	return p


## JSON gives whole numbers back as floats: the record holds no fractions, so they are whole again
static func ints(v: Variant) -> Variant:
	if v is float and is_equal_approx(float(v), roundf(float(v))):
		return int(roundf(float(v)))
	if v is Dictionary:
		var out := {}
		for k in v:
			out[k] = ints(v[k])
		return out
	if v is Array:
		var arr: Array = []
		for x in v:
			arr.append(ints(x))
		return arr
	return v


## The save as text and back: true when the copy read back is the same
static func round_trip(p: P07GardenerSeedPractice) -> P07GardenerSeedPractice:
	var parsed: Variant = JSON.parse_string(JSON.stringify(p.to_dict()))
	return from_dict(parsed if parsed is Dictionary else {})
#endregion


#region routes
## A sample route with [param variant]: none (no card, card uses left out), hold (the cards held, card uses left out),
## use (the cards held and used). [param opts]: cards. Returns the practice after it
static func run_route(key: String, variant: String, opts: Dictionary = {}) -> P07GardenerSeedPractice:
	var cards: Array = [] if variant == NONE else opts.get("cards", [])
	var p := open(cards)
	var start: Array = []
	for q in p.pieces():
		start.append(int(q["uid"]))
	var found: Array = []
	for step in ROUTES.get(key, []):
		var st: Dictionary = step
		if st.has("card") and variant != USE:
			if String(st["do"]) == "end":
				p.end_chapter(0)
			continue
		var n0 := p.pieces().size()
		match String(st["do"]):
			"search":
				p.search(String(st["at"]))
			"buy":
				p.buy(String(st["at"]), st["ids"])
			"eat":
				p.eat(_ref(st["ref"], start, found))
			"cook":
				p.cook(_ref(st["ref"], start, found))
			"soil":
				p.soil(_ref(st["ref"], start, found))
			"graft":
				p.graft(_ref(st["give"], start, found), _ref(st["keep"], start, found))
			"end":
				p.end_chapter(_ref(st["ref"], start, found))
		for i in range(n0, p.pieces().size()):
			found.append(int(p.pieces()[i]["uid"]))
	return p


static func _ref(ref: Array, start: Array, found: Array) -> int:
	var list := found if String(ref[0]) == "find" else start
	var i := int(ref[1]) - 1
	return int(list[i]) if i >= 0 and i < list.size() else 0
#endregion
