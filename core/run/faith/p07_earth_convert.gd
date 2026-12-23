## P07-1J change-of-faith practice. A copy of a sample run (save round trip, never the sample itself) where the
## player picks another opened temple, sees what goes before confirming, converts through [AltarModule]
## (convert_targets / convert_refusal / convert_faith; it tells [LevelModule]), then redraws batch by batch
## through current_pick / offer / pick. The preview converts a second throwaway copy, never draws a card.
## Items made by new cards take uids from [constant UID_BASE] (the global counter is handed back after every
## step), so the sample, the item uid counter and the global random stream stay as they were.
## Samples are made by tools/p07/earth_convert.gd only.
class_name P07EarthConvert
extends RefCounted

## Items a new card gives inside the practice are numbered from here
const UID_BASE := 1_700_000_000
## Batch kinds (what [method batch] says the current pick is)
const QUAL := &"qual"
const GENERIC := &"generic"
const NORMAL := &"normal"
const REPICK_QUAL := &"repick_qual"
const REPICK_BASE := &"repick_base"
const SPECIAL := &"special"
const NONE := &"none"
## Refusals of the practice itself (the altar's own refusals come back as its text, unchanged)
const R_SAME := "convert.same"
const R_NOT_TARGET := "convert.not_target"
const R_BEFORE := "convert.before"
const R_STALE := "convert.stale"
const R_NO_PICK := "convert.no_pick"
const R_CLOSED := "convert.closed"

var key: StringName = &""
## The god whose preview is shown (&"" = none)
var shown: StringName = &""
## What converting to [member shown] does (see [method summary])
var preview_info: Dictionary = {}
## The god converted to in this practice (&"" = not yet)
var converted_to: StringName = &""
## The practice at the moment of converting ([method state_of]) and what the conversion did
var before: Dictionary = {}
var convert_info: Dictionary = {}
## Cards picked after converting, in order, and the batch each was taken from
var picks: Array[StringName] = []
var offered: Array = []
var _src: RunState = null
var _run: RunState = null
var _uid_next := UID_BASE
var _closed := false


## [param sample] = {key, run}; the run is only read
func _init(sample: Dictionary) -> void:
	key = StringName(String(sample.get("key", "")))
	_src = sample.get("run", null) as RunState
	_run = _clone(_src)


#region copies
## An independent copy through the save format, with the holder-given tables put back. Never null for a sample run
func _clone(from: RunState) -> RunState:
	var saved := _borrow()
	var copy := clone_run(from)
	_give_back(saved)
	return copy


## Same, without uid borrowing (callers keep the counter themselves)
static func clone_run(from: RunState) -> RunState:
	if from == null:
		return null
	var copy := RunState.from_dict(from.to_dict(), from.chapter, from.items, from.enemies, from.sets)
	if copy == null:
		return null
	copy.faith_defs = from.faith_defs
	copy.buff_defs = from.buff_defs
	copy.character = from.character
	copy.player_baseline = from.player_baseline
	return copy


## What a player who never opened a preview ends with: the sample copied once, converted straight away,
## then [param cards] picked in order (each batch it was offered goes to [param seen]). Item uids made on the way
## come from [param uid_base]
static func control(sample_run: RunState, god: StringName, cards: Array, seen: Array = [], uid_base: int = UID_BASE) -> RunState:
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = uid_base
	var copy := clone_run(sample_run)
	var ok := copy != null and AltarModule.of(copy).convert_faith(god) != ""
	if ok:
		var lv := LevelModule.of(copy)
		for cid in cards:
			var batch_now := lv.offer()
			seen.append(batch_now.duplicate())
			var at := batch_now.find(StringName(cid))
			if at < 0 or lv.pick(at) != StringName(cid):
				ok = false
				break
	ItemInstance._next_uid = saved
	if not ok and copy != null:
		copy.dispose()
		return null
	return copy


func _borrow() -> int:
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = _uid_next
	return saved


func _give_back(saved: int) -> void:
	_uid_next = ItemInstance._next_uid
	ItemInstance._next_uid = saved
#endregion


#region reading
func run() -> RunState:
	return _run


func source() -> RunState:
	return _src


func level() -> LevelModule:
	return LevelModule.of(_run)


func altar() -> AltarModule:
	return AltarModule.of(_run)


func is_closed() -> bool:
	return _closed


## The god followed now (&"" = faithless)
func faith() -> StringName:
	return _run.selected_faith if _run != null else &""


## Opened temples the altar lists (never the faithless, never the god followed now)
func targets() -> Array[StringName]:
	var a := altar()
	return a.convert_targets() if a != null else ([] as Array[StringName])


## The altar's own refusal, as its text ("" = may convert)
func refusal() -> String:
	var a := altar()
	return a.convert_refusal() if a != null else UiText.t("altar.convert_none")


## Why converting to [param god] is refused ("" = allowed). Practice codes, else the altar's text
func why_not(god: StringName) -> String:
	if _closed:
		return R_CLOSED
	var r := refusal()
	if r != "":
		return r
	if god == faith():
		return R_SAME
	if not targets().has(god):
		return R_NOT_TARGET
	return ""


## True while a conversion is possible and not made: batches stay hidden (no peeking at the next draw)
func waiting() -> bool:
	return converted_to == &"" and refusal() == ""


## Who a card belongs to: a god id, &"" = generic (select slots belong to earth)
func owner(cid: StringName) -> StringName:
	var lv := level()
	if lv == null:
		return &""
	if EarthHeavenPerk.SELECT_SLOTS.has(cid):
		return &"earth"
	return lv.rules().god_of(cid)


## The current pick: {kind, level, cards: Array[StringName], left: {repick_qual, repick_base, quals, regular, pending}}.
## Before converting (when converting is possible) the cards already on display are shown as they are and nothing is drawn
func batch() -> Dictionary:
	var lv := level()
	var out := {"kind": NONE, "level": lv.level() if lv != null else 0, "cards": [] as Array[StringName], "left": left()}
	if lv == null or _closed:
		return out
	if waiting():
		var shown_cards: Array[StringName] = []
		for s in lv.offer_ids:
			shown_cards.append(StringName(s))
		out["cards"] = shown_cards
		out["kind"] = NONE
		return out
	var cur := lv.current_pick()
	if cur.is_empty():
		return out
	var kind := NORMAL
	if bool(cur.get("seed", false)):
		kind = SPECIAL
	elif bool(cur.get("convert", false)):
		kind = REPICK_QUAL if bool(cur.get("qual", false)) else REPICK_BASE
	elif bool(cur.get("generic", false)):
		kind = GENERIC
	elif bool(cur.get("qual", false)):
		kind = QUAL
	out["kind"] = kind
	out["level"] = int(cur.get("level", lv.level()))
	var saved := _borrow()
	var cards: Array[StringName] = lv.offer()
	_give_back(saved)
	out["cards"] = cards
	out["left"] = left()
	return out


## What is still owed: {repick_qual, repick_base, quals (slots + sacrifice), regular, pending}
func left() -> Dictionary:
	var lv := level()
	if lv == null:
		return {"repick_qual": 0, "repick_base": 0, "quals": 0, "regular": 0, "pending": 0}
	var slots := maxi(0, lv.rules().qual_slots_at(lv.level()) - lv.qual_done - (1 if lv.opening_skipped() else 0))
	return {"repick_qual": int(lv.god_state.get(LevelModule.REPICK_QUAL, 0)), "repick_base": int(lv.god_state.get(LevelModule.REPICK_BASE, 0)),
		"quals": slots + lv.sacrifice_due(), "regular": maxi(0, lv.level() - 1 - lv.picks_done), "pending": lv.pending()}


## Everything a run holds that converting may touch: {faith, converted, level, xp, taken, state_keys, offer,
## items: uid -> {def, temp}, altar_used, draws, gold}
static func state_of(of_run: RunState) -> Dictionary:
	var lv := LevelModule.of(of_run)
	var items := {}
	for inst: ItemInstance in of_run._owned_now():
		items[inst.uid] = {"def": inst.def.id, "temp": StringName(String(TempLayers.of(inst).get("kind", "")))}
	var used: Array = AltarModule.of(of_run).used.keys() if AltarModule.of(of_run) != null else []
	used.sort()
	return {"faith": of_run.selected_faith, "converted": of_run.faith_converted, "level": lv.level(), "xp": lv.xp,
		"taken": lv.taken.duplicate(), "state_keys": lv.god_state.keys(), "offer": lv.offer_ids.duplicate(),
		"items": items, "altar_used": used, "draws": lv.draws, "gold": of_run.wallet.balance if of_run.wallet != null else 0}


## What changed between two states of one run: {old, new, lost: {cid: n}, kept: {cid: n}, gained: {cid: n},
## repick_qual, repick_base, regular, old_offer, old_state, items_kept (uids), items_new, items_gone, temp_stopped,
## level_same, xp_same, altar_same}
static func compare(a: Dictionary, b: Dictionary, after: RunState) -> Dictionary:
	var lost := {}
	var kept := {}
	var gained := {}
	var ta: Dictionary = a["taken"]
	var tb: Dictionary = b["taken"]
	for k in ta:
		var n := int(tb.get(k, 0))
		if n < int(ta[k]):
			lost[StringName(String(k))] = int(ta[k]) - n
		if n > 0:
			kept[StringName(String(k))] = mini(n, int(ta[k]))
	for k in tb:
		var more := int(tb[k]) - int(ta.get(k, 0))
		if more > 0:
			gained[StringName(String(k))] = more
	var ia: Dictionary = a["items"]
	var ib: Dictionary = b["items"]
	var items_kept: Array[int] = []
	var items_new: Array[int] = []
	var items_gone: Array[int] = []
	var temp_stopped: Array[int] = []
	for uid in ia:
		if ib.has(uid) and ib[uid]["def"] == ia[uid]["def"]:
			items_kept.append(uid)
			if ia[uid]["temp"] != &"" and ib[uid]["temp"] == &"":
				temp_stopped.append(uid)
		else:
			items_gone.append(uid)
	for uid in ib:
		if not ia.has(uid):
			items_new.append(uid)
	var lv := LevelModule.of(after)
	return {"old": a["faith"], "new": b["faith"], "lost": lost, "kept": kept, "gained": gained,
		"repick_qual": int(lv.god_state.get(LevelModule.REPICK_QUAL, 0)), "repick_base": int(lv.god_state.get(LevelModule.REPICK_BASE, 0)),
		"regular": maxi(0, lv.level() - 1 - lv.picks_done), "old_offer": (a["offer"] as Array).duplicate(),
		"old_state": not (a["state_keys"] as Array).is_empty(), "items_kept": items_kept, "items_new": items_new,
		"items_gone": items_gone, "temp_stopped": temp_stopped, "level_same": a["level"] == b["level"],
		"xp_same": is_equal_approx(float(a["xp"]), float(b["xp"])), "altar_same": a["altar_used"] == b["altar_used"]}
#endregion


#region actions
## Preview converting to [param god] on a throwaway copy (nothing drawn, the practice untouched). A second call
## with the shown god hides it. Returns {reason, info}; reason "" = shown, "hidden" = hidden again
func look(god: StringName) -> Dictionary:
	if shown == god and shown != &"" and not _closed:
		cancel()
		return {"reason": "hidden", "info": {}}
	var why := why_not(god)
	if why != "":
		return {"reason": why, "info": {}}
	var saved := _borrow()
	var copy := clone_run(_run)
	var a := state_of(copy)
	var line := AltarModule.of(copy).convert_faith(god)
	var info := compare(a, state_of(copy), copy) if line != "" else {}
	copy.dispose()
	_give_back(saved)
	if info.is_empty():
		return {"reason": R_NOT_TARGET, "info": {}}
	shown = god
	preview_info = info
	return {"reason": "", "info": info}


## Hide the preview (nothing else changes)
func cancel() -> void:
	shown = &""
	preview_info = {}


## Convert this practice to [param god] through the altar. Returns {reason, line}; reason "" = converted
func confirm(god: StringName) -> Dictionary:
	var why := why_not(god)
	if why != "":
		return {"reason": why, "line": ""}
	var a := state_of(_run)
	var saved := _borrow()
	var line := altar().convert_faith(god)
	_give_back(saved)
	if line == "":
		return {"reason": R_NOT_TARGET, "line": ""}
	before = a
	convert_info = compare(a, state_of(_run), _run)
	converted_to = god
	picks.clear()
	offered.clear()
	cancel()
	return {"reason": "", "line": line}


## Pick [param cid] from the current batch. Returns {reason, card}; reason "" = picked
func pick(cid: StringName) -> Dictionary:
	if _closed:
		return {"reason": R_CLOSED, "card": &""}
	if waiting():
		return {"reason": R_BEFORE, "card": &""}
	var b := batch()
	var cards: Array[StringName] = b["cards"]
	if cards.is_empty():
		return {"reason": R_NO_PICK, "card": &""}
	var at := cards.find(cid)
	if at < 0:
		return {"reason": R_STALE, "card": &""}
	var saved := _borrow()
	var got := level().pick(at)
	_give_back(saved)
	if got != cid:
		return {"reason": R_STALE, "card": &""}
	picks.append(cid)
	offered.append(cards.duplicate())
	return {"reason": "", "card": cid}


## Done converting and redrawing: converted, nothing owed
func finished() -> bool:
	return converted_to != &"" and level() != null and level().pending() == 0


## Before vs. now, once [method finished] (empty before that)
func final_report() -> Dictionary:
	if not finished() or before.is_empty():
		return {}
	var out := compare(before, state_of(_run), _run)
	out["refusal"] = refusal()
	return out


## Start again from the sample (fresh copy, nothing chosen)
func retry() -> void:
	if _closed:
		return
	if _run != null:
		_run.dispose()
	_uid_next = UID_BASE
	_run = _clone(_src)
	converted_to = &""
	before = {}
	convert_info = {}
	picks.clear()
	offered.clear()
	cancel()


## Drop the practice: nothing is kept anywhere
func close() -> void:
	if _closed:
		return
	_closed = true
	cancel()
	if _run != null:
		_run.dispose()
	_run = null
#endregion
