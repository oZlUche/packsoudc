## P07-L2-07: a star-change practice on one sample map ([P07StarRerollMaps]); the rules are [P07StarReroll].
##
## The practice owns its world (a sample graph, travel and node events with the real data) and a record kept next to
## it: uses a chapter, changed nodes (locked), the result waiting for a choice, a log. Nothing here touches a run, the
## account, files, the global random stream or the item counter (enemies built for the sample take temporary uids).
##
## The flow, as the base plan has it: the skill lights only legal targets; a target shows its node, what it may
## become and the chances; only a confirm spends one use and reveals at once. Cancelling before that is free.
## A revealed result that waits for a choice (04S1 two results, 04S3 keep-the-old) stays the same after leaving and
## coming back, or after a save and load. Nothing to become (a battle-only pool), nothing legal (special points
## only) and a failed build spend nothing; a failed build leaves the node as it was.
class_name P07StarRerollPractice
extends RefCounted

const R := preload("res://core/run/faith/p07_star_reroll.gd")
const M := preload("res://core/run/faith/p07_star_reroll_maps.gd")
const K := preload("res://core/run/faith/p07_star_reroll_cards.gd")

const SEED := 20261216
## Item uids enemies built for the sample take (the global counter is handed back)
const UID_BASE := 1_920_000_000

#region the four event cards
const S_TWO := "04S1"       # two results, pick one
const S_FAR := "04S2"       # also exactly three edges away
const S_REGRET := "04S3"    # keep the old type after a single result
const S_AVOID := "04S4"     # strike one type before the draw
#endregion

## Node types a first arrival fights at
const FIGHTS: Array[StringName] = [&"battle", &"elite", &"core"]

#region refusals of an action besides P07StarReroll.W_* / N_*
const X_NOT_HELD := "not_held"          # a card asked for is not held
const X_TWO_SHORT := "two_short"        # fewer than two types to show
const X_AVOID_BAD := "avoid_bad"        # the type to strike is not among the chances
const X_AVOID_EMPTY := "avoid_empty"    # striking it leaves nothing (or one, with two results)
const X_NO_PENDING := "no_pending"
const X_BAD_CHOICE := "bad_choice"
const X_TWO_ONLY := "two_only"          # keeping the old type is for a single result only
const X_BUILD := "build_failed"         # the new content could not be built: nothing spent, node as it was
const X_NO_ROAD := "no_road"
#endregion

var map_key := M.FULL
var seed_base := SEED
var world: Dictionary = {}
var record: Dictionary = {}
## The five qual slots: [{slot, card}] ([P07StarRerollCards]); the held cards come from here
var picks: Array = []
## The trip is explicitly faithless (only then do the slots offer character cards)
var faithless := true
## Constructed: a card pick is open (the real pick screen is not part of the practice)
var picking := false
var no_enemies := false


static func open(key: String = M.FULL, cards: Array = [], opts: Dictionary = {}) -> P07StarRerollPractice:
	var p := P07StarRerollPractice.new()
	p.map_key = key
	p.seed_base = int(opts.get("seed", SEED))
	p.no_enemies = bool(opts.get("no_enemies", false))
	p.faithless = bool(opts.get("faithless", true))
	p.world = M.world(key, p.no_enemies)
	p.record = R.new_record()
	_add_ledger(p.record)
	for c in cards:
		K.take(p.picks, String(c), p.faithless)
	p._log({"act": "open", "map": key, "source": String(M.SOURCE.get(key, "")), "left": p.left(), "held": p.held()})
	return p


static func _add_ledger(r: Dictionary) -> void:
	for k in ["arrived", "exp", "exp_seen"]:
		if not r.has(k):
			r[k] = {}
	for k in ["markers", "battles"]:
		if not r.has(k):
			r[k] = []
	if not r.has("p2"):
		r["p2"] = {"got": 0, "used": 0, "full": 0, "lapsed": 0, "saved": 0}


#region the world
func graph() -> MapGraph:
	return world["graph"]


func travel() -> MapTravel:
	return world["travel"]


func events() -> NodeEvents:
	return world["events"]


func origins() -> Dictionary:
	return world["origins"]


func here() -> int:
	return travel().current_id


func chapter() -> int:
	return int(record.get("chapter", 1))


func left() -> int:
	return R.left(record, chapter())


func weights() -> Dictionary:
	return events().rules.random_weights if events().rules != null else {}


func held() -> Array[String]:
	return K.held_of(picks)


func holds(card: String) -> bool:
	return held().has(card)


## Take a card (or the generic fallback) at the next qual slot; "" = taken
func take(card: String) -> String:
	var why := K.take(picks, card, faithless)
	_log({"act": "take" if why == "" else "refuse_take", "card": card, "why": why, "slot": int((picks.back() as Dictionary)["slot"]) if why == "" else -1})
	return why


func pending() -> Dictionary:
	return record.get("pending", {})
#endregion


#region what may be picked
## Why the skill cannot be used now ("" = it can)
func skill_why() -> String:
	var ev := events()
	if not ev.pending_battle.is_empty():
		return R.W_BATTLE
	if travel().is_holding():
		return R.W_MOVING
	if not ev.pending.is_empty() or not ev.pending_ransom.is_empty() or not ev.held_option.is_empty():
		return R.W_EVENT
	if picking:
		return R.W_PICKING
	if not pending().is_empty():
		return R.W_PENDING
	if left() <= 0:
		return R.W_NO_USES
	for row in rows(holds(S_FAR)):
		if String(row["why"]) == R.N_OK:
			return R.W_OK
	return R.W_NO_TARGET


## Every node: {id, type, origin, dist (-1 unreachable), why}, by id
func rows(far: bool = false) -> Array:
	var g := graph()
	var dist := R.reach_from(g, here())
	var unresolved: Array = []
	if not events().pending.is_empty():
		unresolved.append(int(events().pending.get("node", -1)))
	var out: Array = []
	var ids := g.node_ids()
	ids.sort()
	for id in ids:
		var n := g.get_node(id)
		out.append({"id": id, "type": NodeEvents.effective_type(n), "origin": R.origin_of(origins(), id),
			"dist": int(dist.get(id, -1)),
			"why": R.node_why(g, id, here(), dist, origins(), record, far, weights(), unresolved)})
	return out


func row_of(id: int, far: bool = false) -> Dictionary:
	for row in rows(far):
		if int(row["id"]) == id:
			return row
	return {}


## Look at one target before confirming (free, changes nothing): {why, id, from, dist, chances, left, avoid}
## [param opts]: far (04S2), two (04S1), avoid (04S4, a type)
func preview(id: int, opts: Dictionary = {}) -> Dictionary:
	var why := _why_for(id, opts)
	var n := graph().get_node(id)
	var out := {"why": why, "id": id, "left": left(), "from": NodeEvents.effective_type(n) if n != null else &"",
		"dist": int(row_of(id, bool(opts.get("far", false))).get("dist", -1)), "chances": [], "base": []}
	if n != null:
		out["base"] = R.chances(R.table(graph(), n, weights()))
		out["chances"] = R.chances(R.table(graph(), n, weights(), StringName(String(opts.get("avoid", "")))))
	return out


func _why_for(id: int, opts: Dictionary) -> String:
	var w := skill_why()
	if w != R.W_OK and w != R.W_NO_TARGET:
		return w
	var far := bool(opts.get("far", false))
	var two := bool(opts.get("two", false))
	var avoid := StringName(String(opts.get("avoid", "")))
	if (far and not holds(S_FAR)) or (two and not holds(S_TWO)) or (avoid != &"" and not holds(S_AVOID)):
		return X_NOT_HELD
	var row := row_of(id, far)
	if row.is_empty():
		return R.N_UNREACHABLE
	if String(row["why"]) != R.N_OK:
		return String(row["why"])
	var n := graph().get_node(id)
	var base := R.table(graph(), n, weights())
	if avoid != &"":
		if not base.has(avoid):
			return X_AVOID_BAD
		var rest := R.table(graph(), n, weights(), avoid)
		if rest.is_empty() or (two and rest.size() < 2):
			return X_AVOID_EMPTY
	elif two and base.size() < 2:
		return X_TWO_SHORT
	return R.W_OK
#endregion


#region a change
## Confirm a change: spend one use and reveal at once. {why, id, types, applied}. A single result without 04S3 is
## applied at once; with 04S3 held, or with two results, it waits ([method choose] / [method adopt] / [method keep]).
func confirm(id: int, opts: Dictionary = {}) -> Dictionary:
	var why := _why_for(id, opts)
	if why != R.W_OK:
		_log({"act": "refuse", "id": id, "why": why})
		return {"why": why, "id": id, "types": [], "applied": false}
	var n := graph().get_node(id)
	var far := bool(opts.get("far", false))
	var two := bool(opts.get("two", false))
	var avoid := StringName(String(opts.get("avoid", "")))
	var t := R.table(graph(), n, weights(), avoid)
	var rng := R.stream(seed_base, chapter(), id)
	var types: Array[StringName] = []
	if two:
		types = R.pick_two(t, rng)
	else:
		types.append(R.pick_one(t, rng))
	var dist := int(row_of(id, far).get("dist", -1))
	_spend(1)
	var built := {}
	for ty in types:
		var c := _build(id, ty)
		if c.is_empty():
			_spend(-1)
			_log({"act": "fail", "id": id, "type": String(ty), "left": left()})
			return {"why": X_BUILD, "id": id, "types": types, "applied": false}
		built[String(ty)] = c
	var cards: Array = []
	if far and dist == R.FAR_REACH:
		cards.append(S_FAR)
	if two:
		cards.append(S_TWO)
	if avoid != &"":
		cards.append(S_AVOID)
	var names: Array = []
	for ty in types:
		names.append(String(ty))
	_log({"act": "reveal", "id": id, "from": String(NodeEvents.effective_type(n)), "types": names, "dist": dist,
		"cards": cards, "left": left(), "chances": _plain(t)})
	var wait := {"node": id, "types": names, "from": String(NodeEvents.effective_type(n)), "dist": dist,
		"cards": cards, "built": built, "two": two}
	if two or holds(S_REGRET):
		record["pending"] = wait
		return {"why": R.W_OK, "id": id, "types": types, "applied": false}
	_apply(wait, names[0], false)
	return {"why": R.W_OK, "id": id, "types": types, "applied": true}


## Two results: take one ([param i] 0 or 1). No way back to the old type
func choose(i: int) -> Dictionary:
	var w := pending()
	if w.is_empty():
		return {"why": X_NO_PENDING}
	if not bool(w.get("two", false)) or i < 0 or i >= (w["types"] as Array).size():
		return {"why": X_BAD_CHOICE}
	_apply(w, String(w["types"][i]), false)
	return {"why": R.W_OK, "type": String(w["types"][i])}


## A single result waiting (04S3 held): take it
func adopt() -> Dictionary:
	var w := pending()
	if w.is_empty():
		return {"why": X_NO_PENDING}
	if bool(w.get("two", false)):
		return {"why": X_BAD_CHOICE}
	_apply(w, String(w["types"][0]), false)
	return {"why": R.W_OK, "type": String(w["types"][0])}


## A single result waiting (04S3 held): keep the old type. The use stays spent and the node is locked
func keep() -> Dictionary:
	var w := pending()
	if w.is_empty():
		return {"why": X_NO_PENDING}
	if bool(w.get("two", false)):
		return {"why": X_TWO_ONLY}
	_apply(w, String(w["from"]), true)
	return {"why": R.W_OK, "type": String(w["from"])}


func _apply(w: Dictionary, to: String, kept: bool) -> void:
	var id := int(w["node"])
	var n := graph().get_node(id)
	var cards: Array = (w.get("cards", []) as Array).duplicate()
	if kept:
		cards.append(S_REGRET)
	else:
		n.content = ((w["built"] as Dictionary)[to] as Dictionary).duplicate(true)
		n.state = MapNode.State.UNVISITED
	(record["changed"] as Dictionary)[R.change_key(chapter(), id)] = {"id": id, "from": String(w["from"]), "to": to, "kept": kept,
		"chapter": chapter(), "dist": int(w.get("dist", -1)), "cards": cards}
	record["pending"] = {}
	_log({"act": "keep" if kept else "apply", "id": id, "from": String(w["from"]), "to": to, "left": left()})
	var d := int(w.get("dist", -1))
	if not kept and holds(K.P2) and (K.NUMBERS["p2_dist"] as Array).has(d):
		var p2: Dictionary = record["p2"]
		if markers().size() >= int(K.NUMBERS["p2_max"]):
			p2["full"] = int(p2["full"]) + 1
			_log({"act": "marker_full", "id": id})
		else:
			(record["markers"] as Array).append({"target": id, "chapter": chapter(), "dist": d})
			p2["got"] = int(p2["got"]) + 1
			_log({"act": "marker", "id": id, "dist": d})


## The node's new content, built by the type's own rule on a copy; {} when it cannot be built
func _build(id: int, type: StringName) -> Dictionary:
	var scratch := MapNode.from_dict(graph().get_node(id).to_dict())
	for k in R.STALE_KEYS:
		scratch.content.erase(k)
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = UID_BASE + id * 1000
	events().retype(scratch, type)
	if type == &"chest":
		ChestPlacer.roll_one(scratch, events().chest_rules(), events().chest_skin)
	ItemInstance._next_uid = saved
	if type == &"battle" and not EnemyKit.has_enemy(scratch.content):
		return {}
	if type == &"chest" and ChestPlacer.chest_of(scratch).is_empty():
		return {}
	return scratch.content


func _spend(n: int) -> void:
	var uses: Dictionary = record["uses"]
	uses[str(chapter())] = maxi(0, R.used(record, chapter()) + n)
#endregion


#region moving
## Markers of 04P2 waiting this chapter: [{target, chapter, dist}]
func markers() -> Array:
	return record.get("markers", [])


## Shortest edges from [param a] to [param b] along walkable roads; -1 when b cannot be reached
func dist_between(a: int, b: int) -> int:
	return int(R.reach_from(graph(), a).get(b, -1))


## The marker this step would use: the first one whose target the step brings closer
func marker_for(to: int) -> int:
	if not holds(K.P2):
		return -1
	var from := here()
	var list := markers()
	for i in list.size():
		var target := int(list[i]["target"])
		var d0 := dist_between(from, target)
		var d1 := dist_between(to, target)
		if d0 >= 0 and d1 >= 0 and d1 < d0:
			return i
	return -1


## One real step along a road. The practice does not play the node: a first arrival settles it as visited (a
## question mark is revealed by the real rule), and a first arrival at a fight records what the cards would give
## there. 04P2: the first plain step that brings a marked target closer uses its marker and costs 1 less time.
func step_to(id: int) -> Dictionary:
	var before := here()
	var intent := MapNavigator.resolve_step(graph(), before, id)
	if intent == null or not travel().accepts(intent):
		_log({"act": "refuse_step", "from": before, "to": id})
		return {"why": X_NO_ROAD, "id": id}
	var mi := marker_for(id) if intent.kind == MoveIntent.STEP else -1
	var full := intent.action_cost
	if mi >= 0:
		intent.action_cost = maxi(0, intent.action_cost - int(K.NUMBERS["p2_time"]))
	var n := graph().get_node(id)
	var first := not n.is_visited()
	var t0 := travel().clock.total
	if not travel().apply(intent):
		return {"why": X_NO_ROAD, "id": id}
	var spent := travel().clock.total - t0
	var out := {"why": "", "id": id, "first": false, "time": spent, "marker": -1}
	if mi >= 0:
		var m: Dictionary = (record["markers"] as Array)[mi]
		(record["markers"] as Array).remove_at(mi)
		var p2: Dictionary = record["p2"]
		p2["used"] = int(p2["used"]) + 1
		p2["saved"] = int(p2["saved"]) + maxi(0, full - intent.action_cost)
		out["marker"] = int(m["target"])
		_log({"act": "marker_used", "target": int(m["target"]), "from": before, "to": id, "time": spent})
	out["first"] = first
	_log({"act": "step", "from": before, "to": id, "first": first, "time": spent, "total": travel().clock.total})
	if first:
		_arrive(n)
	return out


func _arrive(n: MapNode) -> void:
	if NodeEvents.effective_type(n) == &"random":
		var saved := ItemInstance._next_uid
		ItemInstance._next_uid = UID_BASE + 500_000 + n.id * 1000
		events().reveal(n)
		ItemInstance._next_uid = saved
		_log({"act": "reveal_mark", "id": n.id, "type": String(NodeEvents.effective_type(n))})
	n.state = MapNode.State.VISITED
	var key := "%d:%d" % [chapter(), n.id]
	var c := R.change_of(record, n.id)
	if not c.is_empty() and not bool(c.get("kept", false)):
		(record["arrived"] as Dictionary)[key] = {"chapter": chapter(), "id": n.id, "to": String(c["to"])}
		_log({"act": "arrive_changed", "id": n.id, "to": String(c["to"]), "points": p1_points()})
		if holds(K.P4) and not (record["exp_seen"] as Dictionary).has(key):
			var got := exp_of(chapter())
			var add := mini(int(K.NUMBERS["p4_exp"]), int(K.NUMBERS["p4_max"]) - got)
			(record["exp_seen"] as Dictionary)[key] = true
			if add > 0:
				(record["exp"] as Dictionary)[str(chapter())] = got + add
			_log({"act": "exp", "id": n.id, "add": maxi(0, add), "chapter_total": exp_of(chapter())})
	if FIGHTS.has(NodeEvents.effective_type(n)):
		var first_fight := fights_in(chapter()) == 0
		var row := {"chapter": chapter(), "id": n.id, "first": first_fight, "left": left(),
			"shield": shield_now(first_fight), "bonus": hit_bonus()}
		(record["battles"] as Array).append(row)
		_log({"act": "fight", "id": n.id, "first": first_fight, "left": left(), "shield": int(row["shield"]), "bonus": int(row["bonus"])})


## 04P1 layers: changed nodes reached (the trip's history counts, held or not when it happened), up to four
func p1_points() -> int:
	return mini(int(K.NUMBERS["p1_max"]), (record.get("arrived", {}) as Dictionary).size()) if holds(K.P1) else 0


## 04P1: what each fight's first own weapon hit gets now
func hit_bonus() -> int:
	return int(K.NUMBERS["p1_hit"]) * p1_points()


## 04P3: the shield a fight would start with now
func shield_now(first_fight: bool) -> int:
	if not holds(K.P3):
		return 0
	return left() * int(K.NUMBERS["p3_first"] if first_fight else K.NUMBERS["p3_later"])


func fights_in(c: int) -> int:
	var n := 0
	for b in record.get("battles", []):
		if int(b["chapter"]) == c:
			n += 1
	return n


func exp_of(c: int) -> int:
	return int((record.get("exp", {}) as Dictionary).get(str(c), 0))


## The next chapter: a fresh map of the same sample, two new uses; 04P2 markers of the old map lapse
func next_chapter() -> Dictionary:
	if not pending().is_empty():
		return {"why": R.W_PENDING}
	var lapsed := markers().size()
	var p2: Dictionary = record["p2"]
	p2["lapsed"] = int(p2["lapsed"]) + lapsed
	record["markers"] = []
	record["chapter"] = chapter() + 1
	world = M.world(map_key, no_enemies)
	_log({"act": "chapter", "chapter": chapter(), "left": left(), "lapsed": lapsed})
	return {"why": "", "chapter": chapter()}
#endregion


#region save
func to_dict() -> Dictionary:
	return {"v": 1, "key": map_key, "seed": seed_base, "picks": picks.duplicate(true), "faithless": faithless, "picking": picking,
		"no_enemies": no_enemies, "graph": graph().to_dict(), "travel": travel().to_dict(),
		"record": record.duplicate(true)}


## Load a practice save (also after a JSON round trip)
static func restore(d: Dictionary) -> P07StarRerollPractice:
	var p := P07StarRerollPractice.new()
	p.map_key = String(d.get("key", M.FULL))
	p.seed_base = int(d.get("seed", SEED))
	p.picking = bool(d.get("picking", false))
	p.no_enemies = bool(d.get("no_enemies", false))
	p.faithless = bool(d.get("faithless", true))
	for pk in d.get("picks", []):
		p.picks.append({"slot": int(pk["slot"]), "card": String(pk["card"])})
	p.world = M.world(p.map_key, p.no_enemies, {"graph": d.get("graph", {}), "travel": d.get("travel", {})})
	p.record = _norm_record(d.get("record", R.new_record()))
	return p


static func _norm_record(raw: Variant) -> Dictionary:
	var r: Dictionary = (raw as Dictionary).duplicate(true) if raw is Dictionary else R.new_record()
	r["chapter"] = int(r.get("chapter", 1))
	var uses := {}
	for k in r.get("uses", {}):
		uses[String(k)] = int(r["uses"][k])
	r["uses"] = uses
	var changed := {}
	for k in r.get("changed", {}):
		var c: Dictionary = (r["changed"][k] as Dictionary).duplicate(true)
		c["chapter"] = int(c.get("chapter", 1))
		c["dist"] = int(c.get("dist", -1))
		c["id"] = int(c.get("id", -1))
		changed[String(k)] = c
	r["changed"] = changed
	var w: Dictionary = r.get("pending", {})
	if not w.is_empty():
		w["node"] = int(w["node"])
		w["dist"] = int(w.get("dist", -1))
		var built := {}
		for k in w.get("built", {}):
			built[String(k)] = MapGraph.normalize(w["built"][k])
		w["built"] = built
	r["pending"] = w
	if not r.has("log"):
		r["log"] = []
	_add_ledger(r)
	var marks: Array = []
	for m in r["markers"]:
		marks.append({"target": int(m["target"]), "chapter": int(m["chapter"]), "dist": int(m.get("dist", -1))})
	r["markers"] = marks
	var battles: Array = []
	for b in r["battles"]:
		battles.append({"chapter": int(b["chapter"]), "id": int(b["id"]), "first": bool(b["first"]), "left": int(b["left"]),
			"shield": int(b["shield"]), "bonus": int(b["bonus"])})
	r["battles"] = battles
	var gained := {}
	for k in r["exp"]:
		gained[String(k)] = int(r["exp"][k])
	r["exp"] = gained
	var arrived := {}
	for k in r["arrived"]:
		var a: Dictionary = r["arrived"][k]
		arrived[String(k)] = {"chapter": int(a["chapter"]), "id": int(a["id"]), "to": String(a["to"])}
	r["arrived"] = arrived
	var p2 := {}
	for k in r["p2"]:
		p2[String(k)] = int(r["p2"][k])
	r["p2"] = p2
	return r
#endregion


func _log(line: Dictionary) -> void:
	(record["log"] as Array).append(line)


static func _plain(t: Dictionary) -> Dictionary:
	var out := {}
	for k in t:
		out[String(k)] = float(t[k])
	return out
