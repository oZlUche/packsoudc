## P07-L2-03: Andreus's four opener cards, the pure rules (no battle, no save, no UI).
##
##   01P1 first strike (prep) - in a fight, before you first really lose Health, your first three autonomous weapon hits
##        deal +3 / +6 / +9 more direct damage (in battle: [P07AndreusOpenerEffect]).
##   01P4 marks - after the card, the first walking arrival at each different non-fight ordinary point marks every
##        adjacent, known, unvisited ordinary battle point (at most two directions a point); each mark cuts 5% more of
##        the foe's max Health on a real ambush there (one rounding for the whole cut, the ambush's own).
##   01S1 rush - on a legal ambush: the base cut goes 30% -> 20%, one enabled timed weapon's first autonomous fire comes
##        1.5 s earlier (not before the start). Marks stay; the use is paid as usual.
##   01S4 feint - before an ordinary battle: give up the ambush, hold one timed weapon's first autonomous fire until the
##        foe's first direct attack has settled (or 3 s). That fire hits +12 more (+20 when that attack took no Health).
##        Works with no ambush use left; not with 01S1 in the same fight.
##
## The ambush itself is the character's real skill (data/authoring/characters/andreus.json, [AssaultSkill]); its
## rounding is used unchanged, once, on the summed percentage ([method cut]).
class_name P07AndreusOpener
extends RefCounted

const KEY := "p07_andreus_opener"
const CHAR := &"andreus"
const AMBUSH := &"ambush"

#region cards
const PREP := "01P1"
const MARKS := "01P4"
const RUSH := "01S1"
const FEINT := "01S4"
const IDS: Array[String] = [PREP, MARKS, RUSH, FEINT]
const PASSIVES: Array[String] = [PREP, MARKS]
const SPECIALS: Array[String] = [RUSH, FEINT]

## 01P1: bonus of the 1st / 2nd / 3rd qualifying hit (Health points)
const PREP_BONUS: Array[int] = [3, 6, 9]
## 01S1: the base cut while rushing (percent) and how much earlier the first fire comes (seconds)
const RUSH_PCT := 20
const RUSH_SEC := 1.5
## 01P4: percent per mark and directions a point takes at most
const MARK_PCT := 5
const MARK_DIRS := 2
## 01S4: the longest hold (seconds), the bonus, the bonus when the foe's attack took no Health
const FEINT_WAIT := 3.0
const FEINT_HIT := 12
const FEINT_SAFE := 20
## When the character data cannot be read (never in the game)
const AMBUSH_FALLBACK := 0.3
#endregion

#region reasons
## A weapon that cannot be picked for 01S1 / 01S4
const W_OK := &""
const W_NONE := &"no_item"            # not on the board
const W_NOT_WEAPON := &"not_weapon"
const W_CALLED := &"called"           # a called (left-side) item: it does not fire on its own
const W_PASSIVE := &"passive"         # never fires on its own
const W_NOT_TIMED := &"not_timed"     # fires on its own but not on a cooldown

## A pre-fight choice that cannot be made
const X_OK := ""
const X_NOT_HELD := "not_held"        # the card is not taken
const X_NO_FIGHT := "no_fight"
const X_NO_AMBUSH := "no_ambush"      # this fight cannot be ambushed
const X_NO_USE := "no_use"            # no ambush use left (01S1 and a plain ambush need one)
const X_NOT_NORMAL := "not_normal"    # 01S4: only an ordinary battle
const X_WEAPON := "weapon"            # the picked weapon cannot (reason in "weapon")
const X_LOCKED := "locked"            # the other special is already locked for this fight
const X_BAD := "bad_choice"

## The kinds of fight a choice is made for
const F_NORMAL := "normal"            # an ordinary battle point's own fight
const F_ELITE := "elite"
const F_CORE := "core"
const F_SEARCH := "search"            # a search encounter
const F_HUNTER := "hunter"
const F_NONE := ""

## What the player asked for before a fight
const C_FIGHT := "fight"              # just fight
const C_AMBUSH := "ambush"            # the plain ambush
const C_RUSH := "rush"                # 01S1 (an ambush with the rush)
const C_FEINT := "feint"              # 01S4 (no ambush)

## Why a point does not count as a mark's arrival / a mark's target
const M_OK := &""
const M_NOT_WALK := &"not_walk"       # not a walking arrival
const M_FIGHT := &"fight_point"       # a fight point (battle, elite, core)
const M_STRUCTURE := &"structure"     # spawn, junction, extract
const M_SEEN := &"seen"               # arrived at after the card already
const M_NOT_HELD := &"not_held"
const M_NOT_BATTLE := &"not_battle"   # target: not an ordinary battle point
const M_NO_ENEMY := &"no_enemy"
const M_UNKNOWN := &"unknown"         # target: who is there is not known
const M_VISITED := &"visited"
const M_FULL := &"full"               # target already has two directions
const M_SAME := &"same_dir"           # target already marked from here

## Why a mark went away
const CLR_ENTERED := "entered"        # the point was entered (with or without an ambush)
const CLR_TYPE := "type_changed"
const CLR_ENEMY := "enemy_changed"
const CLR_VISITED := "visited"
const CLR_GONE := "gone"
const CLR_CHAPTER := "chapter"
#endregion

const FIGHT_TYPES: Array[StringName] = [&"battle", &"elite", &"core"]

static var _skill: AssaultSkill = null
static var _char: CharacterDef = null


#region the ambush
## Andreus as the data has him (null = not found)
static func character() -> CharacterDef:
	if _char == null:
		for c in ContentPaths.load_typed(ContentPaths.CHARACTERS, CharacterDef):
			if c != null and (c as CharacterDef).id == CHAR:
				_char = c as CharacterDef
				break
	return _char


## The real ambush skill (null = not found)
static func ambush_skill() -> AssaultSkill:
	if _skill == null:
		var c := character()
		if c != null:
			for s in c.skills:
				if s is AssaultSkill and (s as AssaultSkill).id == AMBUSH:
					_skill = s as AssaultSkill
					break
	return _skill


## The base cut of a plain ambush (percent)
static func ambush_pct() -> int:
	var s := ambush_skill()
	return roundi((s.hp_fraction if s != null else AMBUSH_FALLBACK) * 100.0)


## The whole cut (percent) of an ambush: the base (01S1 lowers it) plus 5 for each mark (at most two count)
static func pct_of(rush: bool, marks: int) -> int:
	return (RUSH_PCT if rush else ambush_pct()) + MARK_PCT * clampi(marks, 0, MARK_DIRS)


## The foe's max Health (fixed point) after an ambush cutting [param pct] percent: the real skill's own rounding, once,
## on the whole percentage
static func cut(max_hp: int, pct: int) -> int:
	var s := ambush_skill()
	var k: AssaultSkill = (s.duplicate() as AssaultSkill) if s != null else AssaultSkill.new()
	k.hp_fraction = clampf(pct / 100.0, 0.0, 1.0)
	var foe := CombatantSpec.new()
	foe.max_hp = max_hp
	k.prepare_battle(null, foe)
	return foe.max_hp
#endregion


#region weapons for 01S1 / 01S4
## The self-driven rule of [param uid] that fires it on its own (the first one, as a call would take it; null = none)
static func own_rule(who: CombatantRuntime, uid: int) -> RuleRuntime:
	if who == null or uid == 0:
		return null
	for r in who.rules:
		var rt := r as RuleRuntime
		if rt.source_uid == uid and rt.buff == null and rt.rule != null and rt.rule.trigger != null and rt.rule.trigger.is_self_driven():
			return rt
	return null


static func _why(tags: Array, stopped: bool, rule: AbilityRule) -> StringName:
	if not tags.has(&"weapon"):
		return W_NOT_WEAPON
	if stopped:
		return W_CALLED
	if rule == null:
		return W_PASSIVE
	if not (rule.cadence is CooldownCadence):
		return W_NOT_TIMED
	return W_OK


## Why [param uid] cannot be the held / rushed weapon in a fight ([constant W_OK] = it can)
static func weapon_why(who: CombatantRuntime, uid: int) -> StringName:
	if who == null or uid == 0 or not who.item_base.has(uid):
		return W_NONE
	var rt := own_rule(who, uid)
	return _why(who.tags_of(uid), who.stopped_uids.has(uid), rt.rule if rt != null else null)


## The same before the fight, from the compiled side
static func spec_why(spec: CombatantSpec, uid: int) -> StringName:
	var it := spec.item_of(uid) if spec != null and uid != 0 else null
	if it == null:
		return W_NONE
	var rule: AbilityRule = null
	for r in it.rules:
		if r != null and r.trigger != null and r.trigger.is_self_driven():
			rule = r
			break
	return _why(it.tags, it.stopped, rule)


## Every item of [param spec] and why it can / cannot be picked: [{uid, def, why}] in board order
static func picks(spec: CombatantSpec) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if spec == null:
		return out
	for it in spec.items:
		out.append({"uid": it.source_uid, "def": String(it.def_id), "why": String(spec_why(spec, it.source_uid))})
	return out
#endregion


#region before a fight (01S1 / 01S4)
## The kind of fight a pending battle is ([member NodeEvents.pending_battle]); [param hunter] = a hunter's fight
static func fight_kind(pending: Dictionary, hunter: bool = false) -> String:
	if pending.is_empty():
		return F_NONE
	if hunter:
		return F_HUNTER
	if String(pending.get("kind", "")) == "search":
		return F_SEARCH
	match String(pending.get("type", "")):
		"battle":
			return F_NORMAL
		"elite":
			return F_ELITE
		"core":
			return F_CORE
	return F_NORMAL


## Decide a fight's opening. [param held] = card ids taken; [param fight] = F_*; [param ambush_ok] = the fight can be
## ambushed at all; [param uses] = ambush uses left; [param want] = C_*; [param uid] = the picked weapon (01S1 / 01S4);
## [param why_of] = {uid: weapon reason} (from [method picks]); [param marks] = marks on this point; [param locked] =
## the special already locked for this fight ("" = none). Returns {why, want, ambush, pct, use, rush, feint, marks}:
## "use" = ambush uses this spends, "marks" = marks the cut counts. A refusal changes nothing
static func plan(held: Array, fight: String, ambush_ok: bool, uses: int, want: String, uid: int = 0, why_of: Dictionary = {},
		marks: int = 0, locked: String = "") -> Dictionary:
	var out := {"why": X_OK, "want": want, "ambush": false, "pct": 0, "use": 0, "rush": 0, "feint": 0, "marks": 0, "weapon": ""}
	if fight == F_NONE:
		out["why"] = X_NO_FIGHT
		return out
	match want:
		C_FIGHT:
			pass
		C_AMBUSH, C_RUSH:
			if want == C_RUSH and not held.has(RUSH):
				out["why"] = X_NOT_HELD
			elif want == C_RUSH and locked == C_FEINT:
				out["why"] = X_LOCKED
			elif not ambush_ok:
				out["why"] = X_NO_AMBUSH
			elif uses <= 0:
				out["why"] = X_NO_USE
			elif want == C_RUSH and String(why_of.get(uid, W_NONE)) != String(W_OK):
				out["why"] = X_WEAPON
				out["weapon"] = String(why_of.get(uid, W_NONE))
		C_FEINT:
			if not held.has(FEINT):
				out["why"] = X_NOT_HELD
			elif locked == C_RUSH:
				out["why"] = X_LOCKED
			elif fight != F_NORMAL:
				out["why"] = X_NOT_NORMAL
			elif String(why_of.get(uid, W_NONE)) != String(W_OK):
				out["why"] = X_WEAPON
				out["weapon"] = String(why_of.get(uid, W_NONE))
		_:
			out["why"] = X_BAD
	if String(out["why"]) != X_OK:
		return out
	if want == C_AMBUSH or want == C_RUSH:
		var n := clampi(marks, 0, MARK_DIRS) if (fight == F_NORMAL and held.has(MARKS)) else 0
		out["ambush"] = true
		out["use"] = 1
		out["marks"] = n
		out["pct"] = pct_of(want == C_RUSH, n)
		if want == C_RUSH:
			out["rush"] = uid
	elif want == C_FEINT:
		out["feint"] = uid
	return out


## The battle rule for a decided [param p] (from [method plan]) with 01P1 on when [param held] has it (null = nothing
## to do in the fight)
static func rule_of(held: Array, p: Dictionary) -> AbilityRule:
	var prep := held.has(PREP)
	var rush := int(p.get("rush", 0))
	var feint := int(p.get("feint", 0))
	if not prep and rush == 0 and feint == 0:
		return null
	return P07AndreusOpenerEffect.rule_for(prep, rush, feint)
#endregion


#region marks (01P4)
## A fresh marks record for [param chapter]
static func marks_new(chapter: String) -> Dictionary:
	return {"v": 1, "chapter": chapter, "seen": [], "marks": {}, "log": []}


## The point's type as the game sees it now (a resolved random point included)
static func type_of(n: MapNode) -> StringName:
	return NodeEvents.effective_type(n) if n != null else &""


## Why arriving at [param n] (by [param reason]) does not mark ([constant M_OK] = it does, when not seen yet)
static func arrival_why(n: MapNode, reason: StringName) -> StringName:
	if reason != &"step":
		return M_NOT_WALK
	var t := type_of(n)
	if FIGHT_TYPES.has(t):
		return M_FIGHT
	if MapNodeTypes.STRUCTURAL.has(t):
		return M_STRUCTURE
	return M_OK


## Why [param n] cannot take a mark: [param known] (id -> bool) tells whether who is there is known to the player
static func target_why(n: MapNode, known: Callable) -> StringName:
	if n == null:
		return M_NOT_BATTLE
	if type_of(n) != &"battle":
		return M_NOT_BATTLE
	if not EnemyKit.has_enemy(n.content):
		return M_NO_ENEMY
	if n.is_visited():
		return M_VISITED
	if not bool(known.call(n.id)):
		return M_UNKNOWN
	return M_OK


static func _enemy(n: MapNode) -> String:
	return String(n.content.get("enemy", "")) if n != null else ""


## A walking arrival at [param at_id] on [param graph] (the card held). Marks every target next to it (each target
## takes at most two different directions). Returns {why, at, added [[target, from]], skipped [[target, why]]};
## why = M_* (M_SEEN: this point marked already, nothing changes)
static func on_arrive(st: Dictionary, graph: MapGraph, at_id: int, reason: StringName, known: Callable) -> Dictionary:
	var out := {"why": M_OK, "at": at_id, "added": [], "skipped": []}
	var n := graph.get_node(at_id) if graph != null and graph.has_node(at_id) else null
	if n == null:
		out["why"] = M_NOT_BATTLE
		return out
	var why := arrival_why(n, reason)
	if why == M_OK and (st["seen"] as Array).has(at_id):
		why = M_SEEN
	out["why"] = why
	if why != M_OK:
		return out
	(st["seen"] as Array).append(at_id)
	refresh(st, graph)
	var marks: Dictionary = st["marks"]
	var ids: Array = graph.neighbors(at_id)
	ids.sort()
	for b in ids:
		var bn := graph.get_node(int(b))
		var tw := target_why(bn, known)
		var key := str(b)
		var row: Dictionary = marks.get(key, {})
		if tw == M_OK and not row.is_empty() and (row["from"] as Array).has(at_id):
			tw = M_SAME
		elif tw == M_OK and not row.is_empty() and (row["from"] as Array).size() >= MARK_DIRS:
			tw = M_FULL
		if tw != M_OK:
			(out["skipped"] as Array).append([int(b), String(tw)])
			continue
		if row.is_empty():
			row = {"from": [], "type": String(type_of(bn)), "enemy": _enemy(bn)}
			marks[key] = row
		(row["from"] as Array).append(at_id)
		(out["added"] as Array).append([int(b), at_id])
	return out


## Drop marks whose point changed type, lost its foe, was visited or is gone. Returns [[target, why]]
static func refresh(st: Dictionary, graph: MapGraph) -> Array:
	var out: Array = []
	var marks: Dictionary = st["marks"]
	for key in marks.keys():
		var row: Dictionary = marks[key]
		var b := int(key)
		var bn := graph.get_node(b) if graph != null and graph.has_node(b) else null
		var why := ""
		if bn == null:
			why = CLR_GONE
		elif String(type_of(bn)) != String(row["type"]):
			why = CLR_TYPE
		elif _enemy(bn) != String(row["enemy"]):
			why = CLR_ENEMY
		elif bn.is_visited():
			why = CLR_VISITED
		if why != "":
			marks.erase(key)
			out.append([b, why])
			(st["log"] as Array).append({"cleared": b, "why": why, "from": (row["from"] as Array).duplicate()})
	return out


## Marks on [param b] right now (0..2)
static func count_on(st: Dictionary, b: int) -> int:
	var row: Dictionary = (st["marks"] as Dictionary).get(str(b), {})
	return (row.get("from", []) as Array).size()


## The directions marked on [param b] (the points the marks came from)
static func from_of(st: Dictionary, b: int) -> Array:
	var row: Dictionary = (st["marks"] as Dictionary).get(str(b), {})
	return (row.get("from", []) as Array).duplicate()


## The point [param b]'s own fight begins ([param fight] = F_*; [param ambushed] = a real ambush). An ordinary battle
## point's own fight uses the marks when ambushed and drops them either way; other fights (search, hunter, core,
## elite) leave them alone. Returns {used, cleared}
static func on_enter(st: Dictionary, b: int, fight: String, ambushed: bool) -> Dictionary:
	if fight != F_NORMAL:
		return {"used": 0, "cleared": 0}
	var n := count_on(st, b)
	if n > 0:
		(st["log"] as Array).append({"cleared": b, "why": CLR_ENTERED, "from": from_of(st, b), "ambushed": ambushed})
		(st["marks"] as Dictionary).erase(str(b))
	return {"used": n if ambushed else 0, "cleared": n}


## A new chapter: every mark and every seen point is dropped
static func on_chapter(st: Dictionary, chapter: String) -> int:
	var n := (st["marks"] as Dictionary).size()
	if n > 0:
		(st["log"] as Array).append({"cleared": -1, "why": CLR_CHAPTER, "count": n})
	st["chapter"] = chapter
	st["seen"] = []
	st["marks"] = {}
	return n


## What the map shows: [{at, from, pct, rush_pct}] for every marked point (pct = a plain ambush there, rush_pct = with
## 01S1); a point whose foe is not known is never listed (marks are only made on known foes, and dropped when the foe
## changes)
static func view(st: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var keys: Array = (st["marks"] as Dictionary).keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))
	for key in keys:
		var n := count_on(st, int(key))
		out.append({"at": int(key), "from": from_of(st, int(key)), "pct": pct_of(false, n), "rush_pct": pct_of(true, n)})
	return out
#endregion


#region the fight's own lines
## The opener lines of a fight log (EFFECT_RESOLVED with "effect" = [constant KEY]): [{t, act, ...}]
static func lines_of(events: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for raw in events:
		var e := raw as BattleEvent
		if e != null and e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) == KEY:
			var row := e.payload.duplicate()
			row["t"] = e.time
			out.append(row)
	return out
#endregion
