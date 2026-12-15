## P07-1L: paired trial draw for the 1H "exclude one earth card" draft. From ONE sample run it makes two
## independent copies (save round trip, never the sample itself) and lets each draw its next normal
## batch through the real [LevelModule] (current_pick / eligible / offer / reroll):
## - "default": the copy as it is;
## - "banned": the same copy with the draft's card added to its run-removed list. The exclusion is kept
##   apart as the draft's ([member ban_source]), the run's removal count is not used.
## Both copies keep the sample's seed, level, taken cards, removed list, draw counter and reroll counts, so
## the default side is what the sample itself would draw; with no draft card the two sides are identical.
## "Reroll" rerolls both sides at once, or neither (and says why). Changing the draft, the sample or
## starting over drops both copies; the next draw starts again from the sample. Only an earth normal batch
## that is not dealt yet is drawn here; qual slots, faith-change repicks, the earth select / seed choice,
## the generic fallback, the faithless and a batch already on display keep their own rules and get a
## read-only reason ([method why_not]). The 1H preview ([P07EarthPoolPreview]) decides what may be excluded.
## Samples are made by tools/p07/earth_pool_draw.gd only.
class_name P07EarthPoolDraw
extends RefCounted

## Item uids the copies may take while being made (the global counter is handed back)
const UID_BASE := 1_720_000_000
const DEFAULT := "default"
const BANNED := "banned"
const SIDES: Array[String] = [DEFAULT, BANNED]

#region why a sample cannot be drawn here (read-only)
const R_NOT_EARTH := "not_earth"     # the run does not follow the earth god (faithless included)
const R_NO_PICK := "no_pick"         # no pick owed
const R_DEALT := "dealt"             # a batch is already on display: it stays as it is
const R_SPECIAL := "special"         # earth select / seed choice comes first
const R_REPICK := "repick"           # faith-change repicks come first
const R_QUAL := "qual"               # the next pick is a qual slot
const R_GENERIC := "generic"         # the next pick is a qual slot that falls back to generic cards
const R_BAN := "ban"                 # the draft card cannot be excluded here (why = the 1H answer)
const R_CLOSED := "closed"
#endregion

#region why the paired reroll is refused (nothing changes on either side)
const X_NOT_DRAWN := "not_drawn"     # no trial draw yet
const X_NONE_LEFT := "no_rerolls"    # that side has no reroll left
const X_NO_CARDS := "no_cards"       # that side shows no card
#endregion

var key: StringName = &""
## The draft's card (&"" = none: both sides draw the same)
var ban: StringName = &""
## Where the exclusion comes from (never the run's own removals)
var ban_source := "draft"
## Per side after [method draw]: {first, pool, now, before, rerolled, rerolls_left, left_before, rerolls_used}.
## before / left_before = the batch and the rerolls left just before the last reroll
var sides: Dictionary = {}
var _src: RunState = null
var _runs: Dictionary = {}
var _closed := false


## [param sample] = {key, run}; the run is only read. [param p_ban] = the draft's card (checked on draw)
func _init(sample: Dictionary, p_ban: StringName = &"") -> void:
	key = StringName(String(sample.get("key", "")))
	_src = sample.get("run", null) as RunState
	ban = p_ban


#region reading
func source() -> RunState:
	return _src


func source_level() -> LevelModule:
	return LevelModule.of(_src) if _src != null else null


func is_closed() -> bool:
	return _closed


func drawn() -> bool:
	return not sides.is_empty()


## The copy of [param side] (null before a draw)
func run_of(side: String) -> RunState:
	return _runs.get(side, null) as RunState


func level_of(side: String) -> LevelModule:
	var r := run_of(side)
	return LevelModule.of(r) if r != null else null


## Why [param lv]'s next pick is not a trial draw here ("" = it is: an earth normal batch not dealt yet)
static func why_not(lv: LevelModule) -> String:
	if lv == null:
		return R_NO_PICK
	if lv.god() != EarthPool.GOD:
		return R_NOT_EARTH
	var cp := lv.current_pick()
	if cp.is_empty():
		return R_NO_PICK
	if not lv.offer_ids.is_empty():
		return R_DEALT
	if bool(cp.get("seed", false)):
		return R_SPECIAL
	if bool(cp.get("convert", false)):
		return R_REPICK
	if bool(cp.get("qual", false)):
		return R_GENERIC if bool(cp.get("generic", false)) else R_QUAL
	return ""


## Can this practice draw now? {reason ("" = yes, else R_*), why (the 1H answer for R_BAN)}
func check() -> Dictionary:
	if _closed:
		return {"reason": R_CLOSED, "why": ""}
	var why := why_not(source_level())
	if why != "":
		return {"reason": why, "why": ""}
	if ban != &"":
		var lv := source_level()
		var got := P07EarthPoolPreview.validate(P07EarthPoolPreview.survey(lv), lv.rules(), ban)
		if String(got["reason"]) != P07EarthPoolPreview.R_PREVIEW:
			return {"reason": R_BAN, "why": got["reason"], "detail": got["why"]}
	return {"reason": "", "why": ""}


## Cards in the default batch that the banned side does not show, and the other way round; same = both equal
func diff() -> Dictionary:
	if not drawn():
		return {}
	var a: Array = sides[DEFAULT]["now"]
	var b: Array = sides[BANNED]["now"]
	return {"gone": a.filter(func(c): return not b.has(c)), "came": b.filter(func(c): return not a.has(c)), "same": a == b}
#endregion


#region actions
## Both sides draw their next normal batch from fresh copies of the sample (old copies are dropped).
## {reason, why}: "" = drawn, else why not (nothing is made)
func draw() -> Dictionary:
	var ok := check()
	if String(ok["reason"]) != "":
		return ok
	discard()
	for side in SIDES:
		var copy := clone_run(_src)
		var lv := LevelModule.of(copy)
		if side == BANNED and ban != &"":
			lv.removed.append(String(ban))     # this copy only; ban_source says it is the draft's
		var pool: Array[StringName] = P07EarthPoolPreview.pools_of(lv)["normal"]
		var first := lv.offer()
		_runs[side] = copy
		sides[side] = {"first": first.duplicate(), "pool": pool, "now": first.duplicate(), "before": [] as Array[StringName],
			"rerolled": false, "rerolls_left": lv.rerolls_left(), "left_before": lv.rerolls_left(), "rerolls_used": lv.rerolls_used}
	return {"reason": "", "why": ""}


## Why [param side] cannot reroll now ("" = it can)
func reroll_why(side: String) -> String:
	if not drawn():
		return X_NOT_DRAWN
	var lv := level_of(side)
	if lv == null:
		return X_NOT_DRAWN
	if lv.offer_ids.is_empty():
		return X_NO_CARDS
	if lv.rerolls_left() <= 0:
		return X_NONE_LEFT
	return ""


## "Reroll" on both sides together. {reason, side}: "" = both rerolled (one reroll each); otherwise the
## first side that cannot and why, and neither side changed
func reroll() -> Dictionary:
	if _closed:
		return {"reason": R_CLOSED, "side": ""}
	for side in SIDES:
		var why := reroll_why(side)
		if why != "":
			return {"reason": why, "side": side}
	for side in SIDES:
		var lv := level_of(side)
		var row: Dictionary = sides[side]
		row["before"] = (row["now"] as Array).duplicate()
		row["left_before"] = lv.rerolls_left()
		lv.reroll()
		row["now"] = lv.offer()
		row["rerolled"] = true
		row["rerolls_left"] = lv.rerolls_left()
		row["rerolls_used"] = lv.rerolls_used
	return {"reason": "", "side": ""}


## Another draft card (or &"" for none): both copies go, nothing is drawn until [method draw]
func set_ban(cid: StringName) -> void:
	ban = cid
	discard()


## Another sample ({key, run}): both copies go, the draft card is kept (the caller re-checks it)
func rebind(sample: Dictionary) -> void:
	discard()
	key = StringName(String(sample.get("key", "")))
	_src = sample.get("run", null) as RunState


## Drop both copies and their results (the sample is untouched)
func discard() -> void:
	for side in _runs:
		(_runs[side] as RunState).dispose()
	_runs.clear()
	sides.clear()


func close() -> void:
	discard()
	_closed = true
#endregion


#region checks
## One batch against its side's drawable pool: {count, want, out_of_pool, hidden, dupes, missing_god,
## missing_guaranteed, banned_seen}. want = cards one normal pick shows (choices, or fewer when the pool is short).
## [param avoid] = the batch a reroll replaced: the god / guaranteed floors only count cards outside it (as the draw does)
static func audit(lv: LevelModule, ids: Array, pool: Array, p_ban: StringName = &"", avoid: Array = []) -> Dictionary:
	var r := lv.rules()
	var want := mini(r.choices, pool.size())
	var seen := {}
	var dupes: Array = []
	var out: Array = []
	var hidden: Array = []
	for c in ids:
		var cid := StringName(c)
		if seen.has(cid):
			dupes.append(cid)
		seen[cid] = true
		if not pool.has(cid):
			out.append(cid)
		if r.god_of(cid) == EarthPool.GOD and EarthPool.group_of(r, cid) == "hidden":
			hidden.append(cid)
	var fresh := pool.filter(func(c): return not avoid.has(c))
	var gods := fresh.filter(func(c): return r.god_of(StringName(c)) != &"")
	var missing_god := not gods.is_empty() and not ids.any(func(c): return r.god_of(StringName(c)) != &"")
	var must := fresh.filter(func(c):
		var by := String(r.card(StringName(c)).get("guaranteed_by", ""))
		return by != "" and lv.count_of(StringName(by)) > 0)
	var missing_must := not must.is_empty() and not ids.any(func(c): return must.has(c))
	return {"count": ids.size(), "want": want, "out_of_pool": out, "hidden": hidden, "dupes": dupes, "missing_god": missing_god,
		"missing_guaranteed": missing_must, "banned_seen": p_ban != &"" and ids.has(p_ban)}


## True when [method audit] found nothing wrong
static func clean(a: Dictionary) -> bool:
	return int(a["count"]) == int(a["want"]) and (a["out_of_pool"] as Array).is_empty() and (a["hidden"] as Array).is_empty() \
		and (a["dupes"] as Array).is_empty() and not bool(a["missing_god"]) and not bool(a["missing_guaranteed"]) and not bool(a["banned_seen"])


## What a player who never opened this practice gets: the sample copied once, its next batch drawn, then
## rerolled [param rerolls] times. {first, now, level (to_dict), rng (to_dict)}
static func control(sample_run: RunState, rerolls: int = 0) -> Dictionary:
	var copy := clone_run(sample_run)
	if copy == null:
		return {}
	var lv := LevelModule.of(copy)
	var first := lv.offer()
	for _i in rerolls:
		lv.reroll()
	var out := {"first": first, "now": lv.offer(), "level": lv.to_dict(), "rng": copy.rng.to_dict()}
	copy.dispose()
	return out
#endregion


#region copies
## An independent copy through the save format, with the holder-given tables put back. Item uids it
## takes come from [constant UID_BASE]; the global counter is handed back unchanged
static func clone_run(from: RunState) -> RunState:
	if from == null:
		return null
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = UID_BASE
	var copy := RunState.from_dict(from.to_dict(), from.chapter, from.items, from.enemies, from.sets)
	ItemInstance._next_uid = saved
	if copy == null:
		return null
	copy.faith_defs = from.faith_defs
	copy.buff_defs = from.buff_defs
	copy.character = from.character
	copy.player_baseline = from.player_baseline
	return copy
#endregion
