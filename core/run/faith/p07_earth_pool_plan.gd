## P07-1Q: the pre-run plan "keep one earth normal card away this trip", in a practice sandbox only.
## Nothing here writes the account, a real save, the pantheon, the card table or another god.
##
## Layers, kept apart:
## - preference ([member prefs]): per god, the draft for the next departure. Only the earth god has one;
##   [method sanitize] checks it against the card table (unknown, duplicate, over the limit, not an earth
##   normal card, a prerequisite of another earth card: dropped with a note, never moved to another card).
## - trip snapshot ([Trip]): copied from the preference of the god the run starts with ([method Trip.begin]);
##   changing the preference later only reaches the next departure, a restored trip never re-reads it.
##   The run's own removals ([member LevelModule.removed], removal / reroll counts) are never used for it.
## - per batch ([method verdict]): the real eligibility first ([P07EarthPoolPreview.survey], the same
##   protection the 1H preview gives), then the trip's card. Picks that keep their own rules (qual slot,
##   generic fallback, earth select, seed choice, faith-change repicks) are not touched; a batch the card
##   would leave short, without its last earth card or without a guaranteed kind is drawn as it is, with
##   the reason (this batch only, never a redraw). A batch already on display stays as it is. Once the run
##   leaves the trip's god the plan stops for the rest of the trip.
## - drawing ([method deal], [method reroll], [method pick]): the real [LevelModule] (eligibility, weights,
##   guarantees, draw counter, rerolls). While one draw of an applied batch runs, the card sits in the
##   module's removed list and is taken out right after, so the saved state holds no trace of the plan
##   (the brief names the minimal hook a real entry would use instead).
##
## [P07EarthPoolPlan] itself is one practice session: a sample run (read only), the preference and the
## trip on a copy of the sample. Made by tools/p07/earth_pool_plan.gd, tests and the practice window.
class_name P07EarthPoolPlan
extends RefCounted

## Cards one trip may keep away (a candidate parameter, not a decided rule; same as the 1H draft)
const LIMIT := 1
const GOD := &"earth"
## Item uids the copies take while being made or loaded (the global counter is handed back)
const UID_BASE := 1_740_000_000

#region departure list
const OPTION := "option"
const PROTECTED := "protected"
## another earth card needs this one first (it unlocks it)
const S_PREREQ := "prereq"
#endregion

#region notes on a preference or a restored trip (the bad part is dropped, the rest kept)
const N_UNKNOWN := "unknown"                # not in the card table (an old or mistyped id)
const N_DUPLICATE := "duplicate"
const N_OVER := "over_limit"                # more cards than [constant LIMIT]
const N_NOT_EARTH_CARD := "not_earth_card"  # a generic card or another god's card
const N_NOT_NORMAL := "not_normal"          # qual card, qual upgrade or hidden card
const N_PROTECTED := "protected"            # another earth card needs it first
const N_NOT_EARTH := "not_earth"            # the run does not start with the earth god: no plan
const N_BAD := "bad_data"                   # unreadable saved trip
#endregion

#region batch verdicts
const V_DEFAULT := "default"    # no plan this trip: the original flow
const V_APPLIED := "applied"    # the card is kept out of this batch
const V_MISS := "miss"          # the card is not drawable in this batch anyway (reason = EarthPool.why_not)
const V_KIND := "kind"          # this pick keeps its own rules (reason = K_*)
const V_PAUSED := "paused"      # this batch only (reason = the 1H protection P_*)
const V_LEFT := "left_god"      # the run left the trip's god: stopped for the rest of the trip
const V_DEALT := "dealt"        # the batch was on display before: it stays as it is
const V_NO_PICK := "no_pick"
#endregion

#region pick kinds
const K_NORMAL := "normal"
const K_QUAL := "qual"
const K_GENERIC := "generic"
const K_SELECT := "select"
const K_SEED := "seed"
const K_REPICK := "repick"
#endregion

#region refusals of the practice session
const X_CLOSED := "closed"
const X_NO_TRIP := "no_trip"
const X_PICK_FIRST := "pick_first"     # a batch is on display: pick (or reroll) first
const X_NO_CARDS := "no_cards"
const X_NO_REROLLS := "no_rerolls"
const X_OWN_RULES := "own_rules"       # earth select / seed choice: no reroll
const X_BAD_INDEX := "bad_index"
const X_BAD_SAVE := "bad_save"
#endregion


#region departure page (no run, nothing drawn)
## The earth cards a normal pick can show, one row each: {id, state (OPTION / PROTECTED), reason, needed_by}.
## Qual cards, upgrades and hidden cards are not listed (they have their own supply).
static func prep_rows(r: LevelRules) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cid in EarthPool.ids(r):
		var g := EarthPool.group_of(r, cid)
		if g != "base" and g != "once":
			continue
		var need: Array[StringName] = []
		for other in EarthPool.ids(r):
			var row := r.card(other)
			if String(row.get("after", "")) == String(cid) or String(row.get("upgrade_of", "")) == String(cid):
				need.append(other)
		out.append({"id": cid, "state": PROTECTED if not need.is_empty() else OPTION, "reason": S_PREREQ if not need.is_empty() else "",
			"needed_by": need})
	return out


## The cards a departure may keep away (table order)
static func options(r: LevelRules) -> Array[StringName]:
	var out: Array[StringName] = []
	for row in prep_rows(r):
		if String(row["state"]) == OPTION:
			out.append(row["id"])
	return out


## Check a preference for [param god]. {god, ban: Array[StringName] (at most [constant LIMIT]), notes: [{id, why}]}.
## Anything wrong is dropped with a note; nothing valid = the default (empty ban).
static func sanitize(god: StringName, ids: Array, r: LevelRules) -> Dictionary:
	var out := {"god": god, "ban": [] as Array[StringName], "notes": [] as Array[Dictionary]}
	var notes: Array[Dictionary] = out["notes"]
	var ban: Array[StringName] = out["ban"]
	if god != GOD:
		for x in ids:
			notes.append({"id": String(x), "why": N_NOT_EARTH})
		return out
	var rows := {}
	for row in prep_rows(r):
		rows[row["id"]] = row
	var seen := {}
	for x in ids:
		var cid := StringName(String(x))
		var why := _why_bad(cid, r, rows)
		if why == "" and seen.has(cid):
			why = N_DUPLICATE
		if why == "" and ban.size() >= LIMIT:
			why = N_OVER
		seen[cid] = true
		if why != "":
			notes.append({"id": String(cid), "why": why})
		else:
			ban.append(cid)
	return out


## Why [param cid] cannot be a plan card at all ("" = it can; protection is not checked when [param rows] is empty)
static func _why_bad(cid: StringName, r: LevelRules, rows: Dictionary) -> String:
	if cid == &"" or r.card(cid).is_empty():
		return N_UNKNOWN
	if r.god_of(cid) != GOD:
		return N_NOT_EARTH_CARD
	var g := EarthPool.group_of(r, cid)
	if g != "base" and g != "once":
		return N_NOT_NORMAL
	if not rows.is_empty() and rows.has(cid) and String(rows[cid]["state"]) == PROTECTED:
		return N_PROTECTED
	return ""
#endregion


#region batches (the real level module of a practice copy)
## What the pick on show now is: K_* ("" = no pick owed)
static func kind_of(lv: LevelModule) -> String:
	var cp := lv.current_pick()
	if cp.is_empty():
		return ""
	if bool(cp.get("earth_select", false)):
		return K_SELECT
	if bool(cp.get("seed", false)):
		return K_SEED
	if bool(cp.get("convert", false)):
		return K_REPICK
	if bool(cp.get("qual", false)):
		return K_GENERIC if bool(cp.get("generic", false)) else K_QUAL
	return K_NORMAL


## The ids the pick on show may draw by the real eligibility (normal pool, or the qual slot's pool; [] for
## picks that deal their own cards)
static func legal_of(lv: LevelModule, kind: String) -> Array[StringName]:
	var pools := P07EarthPoolPreview.pools_of(lv)
	match kind:
		K_NORMAL:
			return pools["normal"]
		K_QUAL, K_GENERIC:
			return pools["qual"]
		K_REPICK:     # base repicks draw the god's base cards only ([method LevelModule._draw_god_bases])
			if lv._repick_mode() == LevelModule.REPICK_QUAL:
				return pools["qual"]
			var r := lv.rules()
			var bases: Array[StringName] = []
			for cid in pools["normal"]:
				if r.god_of(cid) != &"":
					bases.append(cid)
			return bases if not bases.is_empty() else pools["normal"]
	return [] as Array[StringName]


## The trip's card for this batch: {state (V_*), reason, ban, kind, legal}. [param for_reroll] = judging a
## reroll of the batch on show (otherwise a batch on display is V_DEALT). Read only.
static func verdict(tp: Trip, lv: LevelModule, for_reroll: bool = false) -> Dictionary:
	var kind := kind_of(lv)
	var out := {"state": V_DEFAULT, "reason": "", "ban": &"", "kind": kind, "legal": legal_of(lv, kind)}
	if tp == null or tp.ban == &"":
		return out
	out["ban"] = tp.ban
	if tp.left or lv.god() != tp.god:
		out["state"] = V_LEFT
		return out
	if kind == "":
		out["state"] = V_NO_PICK
		return out
	if not for_reroll and not lv.offer_ids.is_empty():
		out["state"] = V_DEALT
		return out
	if kind != K_NORMAL:
		out["state"] = V_KIND
		out["reason"] = kind
		return out
	if not lv.eligible(tp.ban):
		out["state"] = V_MISS
		out["reason"] = EarthPool.why_not(lv, tp.ban)
		return out
	for row in P07EarthPoolPreview.survey(lv)["rows"]:
		if StringName(row["id"]) == tp.ban and String(row["state"]) == P07EarthPoolPreview.PROTECTED:
			out["state"] = V_PAUSED
			out["reason"] = String(row["reason"])
			return out
	out["state"] = V_APPLIED
	return out


## Deal the next batch through the real module, the trip's card kept out when the verdict says so. One
## log row is added to the trip. {verdict, ids, draws: [before, after]}
static func deal(tp: Trip, lv: LevelModule) -> Dictionary:
	if tp != null and tp.ban != &"" and lv.god() != tp.god:
		tp.left = true
	var v := verdict(tp, lv)
	var d0 := lv.draws
	var left0 := lv.rerolls_left()
	var ids: Array = _with_plan(lv, v, func(): return lv.offer())
	var row := {"n": tp.batches.size() + 1 if tp != null else 0, "level": lv.level(), "kind": v["kind"], "god": String(lv.god()),
		"state": v["state"], "reason": v["reason"], "legal": _strs(v["legal"]), "excluded": [String(v["ban"])] if v["state"] == V_APPLIED else [],
		"dealt": _strs(ids), "draws": [d0, lv.draws], "rerolls_left": left0, "rerolls": [], "picked": ""}
	if tp != null:
		tp.batches.append(row)
	return {"verdict": v, "ids": ids, "draws": [d0, lv.draws]}


## Reroll the batch on show through the real module (the plan judged again on the same state). {ok, reason
## (X_*), verdict}. The trip's last log row gets {before, after, left: [before, after], draws, state}
static func reroll(tp: Trip, lv: LevelModule) -> Dictionary:
	if lv.offer_ids.is_empty():
		return {"ok": false, "reason": X_NO_CARDS}
	if lv.seed_offer() or EarthHeavenPerk.select_offer(lv):
		return {"ok": false, "reason": X_OWN_RULES}
	if lv.rerolls_left() <= 0:
		return {"ok": false, "reason": X_NO_REROLLS}
	if tp != null and tp.ban != &"" and lv.god() != tp.god:
		tp.left = true
	var v := verdict(tp, lv, true)
	var before := _strs(lv.offer())
	var left0 := lv.rerolls_left()
	var d0 := lv.draws
	var ok: bool = _with_plan(lv, v, func(): return lv.reroll())
	if ok and tp != null and not tp.batches.is_empty():
		(tp.batches[-1]["rerolls"] as Array).append({"before": before, "after": _strs(lv.offer()), "left": [left0, lv.rerolls_left()],
			"draws": [d0, lv.draws], "state": v["state"], "reason": v["reason"]})
	return {"ok": ok, "reason": "" if ok else X_NO_REROLLS, "verdict": v}


## Pick card [param i] of the batch on show (the real module; the plan is not involved). Returns the id (&"" = refused)
static func pick(tp: Trip, lv: LevelModule, i: int) -> StringName:
	var got := lv.pick(i)
	if got != &"" and tp != null and not tp.batches.is_empty() and String(tp.batches[-1]["picked"]) == "":
		tp.batches[-1]["picked"] = String(got)
	return got


## Run [param draw] with the trip's card out of the module's eligibility when [param v] applies; the
## removed list is the same before and after
static func _with_plan(lv: LevelModule, v: Dictionary, draw: Callable) -> Variant:
	if v["state"] != V_APPLIED:
		return draw.call()
	var cid := String(v["ban"])
	lv.removed.append(cid)
	var got: Variant = draw.call()
	if not lv.removed.is_empty() and lv.removed[-1] == cid:
		lv.removed.remove_at(lv.removed.size() - 1)
	else:
		lv.removed.erase(cid)
	return got


static func _strs(ids: Array) -> Array[String]:
	var out: Array[String] = []
	for x in ids:
		out.append(String(x))
	return out
#endregion


## One trip's snapshot: copied at departure, saved with the practice run, never re-read from the preference
class Trip:
	extends RefCounted
	const VERSION := 1
	## The god the trip started with (the plan only works for it)
	var god: StringName = &""
	## The card kept away (&"" = default)
	var ban: StringName = &""
	## What was dropped when it was copied or restored: [{id, why}]
	var notes: Array[Dictionary] = []
	## The run left [member god] at some point: the plan is off for the rest of the trip
	var left := false
	## One row per batch dealt ([method P07EarthPoolPlan.deal])
	var batches: Array[Dictionary] = []

	## Departure: the preference of [param p_god] only, checked ([method P07EarthPoolPlan.sanitize])
	static func begin(prefs: Dictionary, p_god: StringName, r: LevelRules) -> Trip:
		var t := Trip.new()
		t.god = p_god
		var key := String(p_god)
		var ids: Array = prefs.get(key, []) if prefs.get(key, []) is Array else []
		var s := P07EarthPoolPlan.sanitize(p_god, ids, r)
		var kept: Array[StringName] = s["ban"]
		t.ban = kept[0] if not kept.is_empty() else &""
		t.notes = s["notes"]
		var earth: Variant = prefs.get(String(P07EarthPoolPlan.GOD), [])
		if p_god != P07EarthPoolPlan.GOD and earth is Array:
			for x in earth:     # the earth draft is not carried into another god's trip
				t.notes.append({"id": String(x), "why": P07EarthPoolPlan.N_NOT_EARTH})
		return t

	func to_dict() -> Dictionary:
		return {"v": VERSION, "god": String(god), "ban": String(ban), "notes": notes.duplicate(true), "left": left, "batches": batches.duplicate(true)}

	## A saved trip back. The card is checked against the table again (unknown / not an earth normal card:
	## dropped with a note, the trip goes on as default); protection is judged batch by batch, not here
	static func restore(d: Variant, r: LevelRules) -> Trip:
		var t := Trip.new()
		if not (d is Dictionary) or int((d as Dictionary).get("v", 0)) != VERSION:
			t.notes = [{"id": "", "why": P07EarthPoolPlan.N_BAD}] as Array[Dictionary]
			return t
		var dd := d as Dictionary
		t.god = StringName(String(dd.get("god", "")))
		t.left = bool(dd.get("left", false))
		for n in dd.get("notes", []):
			if n is Dictionary:
				t.notes.append({"id": String(n.get("id", "")), "why": String(n.get("why", ""))})
		var cid := StringName(String(dd.get("ban", "")))
		if cid != &"":
			var why := P07EarthPoolPlan._why_bad(cid, r, {}) if t.god == P07EarthPoolPlan.GOD else P07EarthPoolPlan.N_NOT_EARTH
			if why == "":
				t.ban = cid
			else:
				t.notes.append({"id": String(cid), "why": why})
		for row in dd.get("batches", []):
			if row is Dictionary:
				t.batches.append(_row(row))
		return t

	## A log row read back from JSON (numbers as ints, lists as strings)
	static func _row(row: Dictionary) -> Dictionary:
		var out := {}
		for k in row:
			var v: Variant = row[k]
			if v is float:
				v = int(v)
			elif v is Array:
				var a: Array = []
				for x in v:
					a.append(_row(x) if x is Dictionary else (int(x) if x is float else x))
				v = a
			out[k] = v
		return out


#region practice session
var prefs: Dictionary = {}
var trip: Trip = null
## The trip's copy of the sample (null before departure)
var run: RunState = null
var _src: RunState = null
var _closed := false
## Next item uid for what taken cards grant (see [method choose_card])
var _uid_at := UID_BASE + 500_000


## [param sample] is only read; [param p_prefs] = {god id as String: [card ids]} (copied)
func _init(sample: RunState, p_prefs: Dictionary = {}) -> void:
	_src = sample
	prefs = p_prefs.duplicate(true)


func source() -> RunState:
	return _src


func practice_level() -> LevelModule:
	return LevelModule.of(run) if run != null else null


func is_closed() -> bool:
	return _closed


func rules() -> LevelRules:
	return LevelModule.of(_src).rules() if _src != null else LevelRules.load_rules()


## The earth draft for the next departure (&"" = default)
func draft() -> StringName:
	var ids: Array = prefs.get(String(GOD), [])
	return StringName(String(ids[0])) if not ids.is_empty() else &""


## Click a card on the departure list: the same one again cancels, another option replaces the draft.
## {reason: "" = taken / cancelled, else N_*}. Never draws, never touches the trip on its way.
func choose(cid: StringName) -> Dictionary:
	if _closed:
		return {"reason": X_CLOSED}
	if cid == draft():
		prefs[String(GOD)] = []
		return {"reason": "", "cancelled": true}
	var s := sanitize(GOD, [cid], rules())
	var ban: Array[StringName] = s["ban"]
	if ban.is_empty():
		return {"reason": String((s["notes"] as Array)[0]["why"]) if not (s["notes"] as Array).is_empty() else N_UNKNOWN}
	prefs[String(GOD)] = [String(cid)]
	return {"reason": "", "cancelled": false}


## Back to the default (nothing kept away) for the next departure
func restore_default() -> void:
	prefs[String(GOD)] = []


## Depart: a fresh copy of the sample and a trip copied from the preference of the god it starts with
func depart() -> Dictionary:
	if _closed:
		return {"reason": X_CLOSED}
	_drop_run()
	run = copy_run(_src)
	trip = Trip.begin(prefs, LevelModule.of(run).god(), rules())
	return {"reason": ""}


## Deal the next batch; when nothing is owed the practice run goes up one level first (the level is set
## directly, nothing else of the run moves). {reason, verdict, ids}
func next_batch() -> Dictionary:
	if _closed:
		return {"reason": X_CLOSED}
	if run == null:
		return {"reason": X_NO_TRIP}
	var lv := practice_level()
	if not lv.offer_ids.is_empty():
		return {"reason": X_PICK_FIRST}
	if lv.pending() <= 0:
		level_up(lv)
	var got := deal(trip, lv)
	got["reason"] = ""
	return got


## Take card [param i]. What the card grants gets item uids from this session's own range, so the
## game's uid counter does not move
func choose_card(i: int) -> StringName:
	if _closed or run == null or i < 0 or i >= practice_level().offer_ids.size():
		return &""
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = _uid_at
	var got := pick(trip, practice_level(), i)
	_uid_at = ItemInstance._next_uid
	ItemInstance._next_uid = saved
	return got


func reroll_batch() -> Dictionary:
	if _closed or run == null:
		return {"ok": false, "reason": X_NO_TRIP}
	return reroll(trip, practice_level())


## The practice save: the run as the real save writes it, and the trip next to it (both text)
func save() -> Dictionary:
	if run == null:
		return {}
	return {"run": RunSave.to_text(run), "trip": JSON.stringify(trip.to_dict())}


## Load a practice save: the run through the real save reader, the trip restored as saved (the
## preference is not read). {reason ("" or X_BAD_SAVE), notes}
func load_save(d: Dictionary) -> Dictionary:
	if _closed:
		return {"reason": X_CLOSED}
	var got := read_run(String(d.get("run", "")), _src)
	if got == null:
		return {"reason": X_BAD_SAVE}
	_drop_run()
	run = got
	trip = Trip.restore(_json(String(d.get("trip", ""))), rules())
	return {"reason": "", "notes": trip.notes}


## Change the practice run's god the way the altar does (select, mark converted, the level module's
## convert_faith); the altar's own conditions are not part of this practice
func convert_to(god: StringName) -> bool:
	if _closed or run == null:
		return false
	var old := run.selected_faith
	run.selected_faith = god
	run.faith_converted = true
	practice_level().convert_faith(old, god)
	return true


## Drop the trip and its copy (the preference and the sample stay)
func end_trip() -> void:
	_drop_run()
	trip = null


func close() -> void:
	end_trip()
	_closed = true


func _drop_run() -> void:
	if run != null:
		run.dispose()
	run = null


## One level up for the practice run: xp set to the next level, nothing else
static func level_up(lv: LevelModule) -> void:
	var to := lv.level() + 1
	lv.xp = float(lv.rules().total_for(to))
	lv.level_seen = maxi(lv.level_seen, to)


## An independent copy through the save format ([P07EarthPoolDraw.clone_run], item uids from [constant UID_BASE])
static func copy_run(from: RunState) -> RunState:
	if from == null:
		return null
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = UID_BASE
	var copy := RunState.from_dict(from.to_dict(), from.chapter, from.items, from.enemies, from.sets)
	ItemInstance._next_uid = saved
	if copy != null:
		_hold(copy, from)
	return copy


## A run back from save text through [method RunSave.from_text]; tables the save does not hold come from [param like]
static func read_run(text: String, like: RunState) -> RunState:
	if text == "" or like == null or not (_json(text) is Dictionary):
		return null
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = UID_BASE
	var got := RunSave.from_text(text, like.items, like.enemies, like.sets)
	ItemInstance._next_uid = saved
	if got != null:
		_hold(got, like)
	return got


## Parsed JSON, or null for text that is not JSON (quietly: a bad practice save is an answer, not an engine error)
static func _json(text: String) -> Variant:
	var j := JSON.new()
	return j.data if j.parse(text) == OK else null


static func _hold(copy: RunState, from: RunState) -> void:
	copy.faith_defs = from.faith_defs
	copy.buff_defs = from.buff_defs
	copy.character = from.character
	copy.player_baseline = from.player_baseline
#endregion
