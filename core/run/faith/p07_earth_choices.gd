## P07-1I: pick one earth card in a practice copy, then try moving a piece.
##
## One practice = one sample run (a real isolated run handed in by the tool, never saved) copied into a
## practice run ([method copy_run]): real card defs, the same level state, the same board. The batch on
## offer is whatever [method LevelModule.current_pick] / [method LevelModule.offer] give on that copy;
## nothing here fills candidates, draws cards or computes numbers by itself.
##
## - [method look]: picks the card for real on a further independent copy (same layout) and measures
##   what it gives with [method EarthHeavenPerk.effect_for] / [method EarthHeaven.roles]. The practice
##   run, its batch, draw counter and the sample stay as they were.
## - [method confirm]: picks it for real on the practice run (the one choice); repeat or stale picks are
##   refused. After that the layout may be changed (moves from [LayoutTrial], sandbox: never committed)
##   and [method changes] compares every piece with the layout at confirm time. Keeping it is fine.
## - [method retry]: a fresh practice from the same sample (start layout, same batch, same counts).
##   [method close] drops it. No preference is written, nothing is unlocked, no reroll is offered.
class_name P07EarthChoices
extends "res://core/run/layout_trial.gd"

#region batch kinds
const QUAL := "qual"          # an earth card slot
const GENERIC := "generic"    # a card slot with no earth card left: generic cards instead
const NORMAL := "normal"      # a regular level pick (comes first on the same level)
const SPECIAL := "special"    # select / seed batches: not part of this practice
const NONE := "none"          # nothing owed
#endregion

#region refusals (the window turns them into words)
const R_STALE := "choices.stale"      # closed, or the card is not in the batch on offer now
const R_DONE := "choices.done"        # this practice already used its choice
const R_SPECIAL := "choices.special"  # the batch on offer is a select / seed batch
const R_EMPTY := "choices.empty"      # no pick owed
const R_FIRST := "choices.first"      # moving before the choice is made
#endregion

var key := ""
## The card shown in the preview ("" = none)
var shown := &""
## The card confirmed in this practice ("" = not yet)
var chosen := &""
## The layout when the choice was confirmed (null before)
var baseline: GridInventory = null
var _src: RunState


## [param sample] = {key, run}: run is the isolated sample run (only read)
func _init(sample: Dictionary) -> void:
	key = String(sample.get("key", ""))
	_src = sample.get("run")
	super(copy_run(_src), true)


#region copies
## An independent run with the same card defs, level state and layout as [param src] (layout from
## [param layout] when given). No map, wallet, clock or save; item instances are layout copies.
static func copy_run(src: RunState, layout: GridInventory = null) -> RunState:
	var s := RunState.new()
	for k in [&"run_seed", &"run_id", &"items", &"sets", &"chapter", &"difficulty", &"character", &"buff_defs",
			&"meta_buffs", &"selected_faith", &"faith_defs", &"faith_power", &"opening_extra_choice", &"faith_rerolls",
			&"faith_skips", &"faith_still", &"faith_late"]:
		s.set(k, src.get(k))
	s.board = (layout if layout != null else src.board).layout_copy()
	s.storage = ItemStash.new(RunState.STORAGE_ID, 0)
	var from := LevelModule.of(src)
	var lv := LevelModule.new()
	lv._run = s
	lv._when = from._when
	s.modules[LevelModule.ID] = lv
	lv.restore(from.to_dict().duplicate(true))
	return s


## What a player who never opened a preview gets: the sample copied once, the same card picked straight away
static func control(sample_run: RunState, cid: StringName) -> RunState:
	var s := copy_run(sample_run)
	var lv := LevelModule.of(s)
	var at := lv.offer().find(cid)
	if at < 0 or lv.pick(at) != cid:
		return null
	return s


## The level state worth comparing: {taken, removed, offer, draws, rerolls_used, removals_used, skips_used, pending}
static func snapshot(lv: LevelModule) -> Dictionary:
	return {"taken": lv.taken.duplicate(), "removed": lv.removed.duplicate(), "offer": lv.offer_ids.duplicate(),
		"draws": lv.draws, "rerolls_used": lv.rerolls_used, "removals_used": lv.removals_used,
		"skips_used": lv.skips_used, "pending": lv.pending(), "level": lv.level()}
#endregion


func level() -> LevelModule:
	return LevelModule.of(_run)


func source() -> RunState:
	return _src


func is_closed() -> bool:
	return _closed


## The batch on offer in this practice:
## {kind, level, cards: Array[StringName]} (cards empty for SPECIAL / NONE)
func batch() -> Dictionary:
	var lv := level()
	var pick := lv.current_pick() if lv != null else {}
	if pick.is_empty():
		return {"kind": NONE, "level": lv.level() if lv != null else 0, "cards": [] as Array[StringName]}
	var kind := NORMAL
	if bool(pick.get("seed", false)):
		kind = SPECIAL
	elif bool(pick.get("generic", false)):
		kind = GENERIC
	elif bool(pick.get("qual", false)):
		kind = QUAL
	var cards: Array[StringName] = []
	if kind != SPECIAL:
		cards = lv.offer()
	return {"kind": kind, "level": int(pick.get("level", lv.level())), "cards": cards}


## Why a card of the batch cannot be looked at / confirmed now ("" = it can)
func refusal(cid: StringName) -> String:
	if _closed:
		return R_STALE
	if chosen != &"":
		return R_DONE
	var b := batch()
	if b["kind"] == NONE:
		return R_EMPTY
	if b["kind"] == SPECIAL:
		return R_SPECIAL
	if not (b["cards"] as Array).has(cid):
		return R_STALE
	return ""


## Preview [param cid]: the card picked for real on an independent copy, same layout. Returns
## {card, kind, before, after, per: uid -> {role, before: {...}, after: {...}}}; {} when refused
## ([member reason] says why). Shows it ([member shown]); the practice itself does not change.
func look(cid: StringName) -> Dictionary:
	reason = refusal(cid)
	if reason != "":
		return {}
	var b := batch()
	var copy := copy_run(_run, board)
	var clv := LevelModule.of(copy)
	var at := clv.offer().find(cid)
	if at < 0 or clv.pick(at) != cid:
		reason = R_STALE
		return {}
	shown = cid
	var before := effects(level(), board)
	var after := effects(clv, copy.board)
	return {"card": cid, "kind": b["kind"], "before": before, "after": after}


## Hide the preview (nothing spent)
func unlook() -> void:
	shown = &""
	reason = ""


## Take [param cid] for real in this practice (once). Refused: repeat, stale card, special batch
func confirm_card(cid: StringName) -> bool:
	reason = refusal(cid)
	if reason != "":
		return false
	var at := (batch()["cards"] as Array).find(cid)
	if level().pick(at) != cid:
		reason = R_STALE
		return false
	chosen = cid
	shown = &""
	baseline = board.layout_copy()
	_history.clear()
	original = measure()
	return true


## The practice never writes anything back ([LayoutTrial] commit is always refused here)
func confirm() -> bool:
	reason = "trial.demo_refuse"
	return false


func preview(uid: int, at: Vector2i, rot: int, group: Array[int] = [], park := false) -> GridInventory:
	if chosen == &"":
		return _refuse(R_FIRST)
	return super(uid, at, rot, group, park)


## Back to the layout at confirm time
func keep() -> void:
	if baseline != null:
		board = baseline.layout_copy()
		_history.clear()
		reason = ""


## Start over from the same sample: start layout, the same batch, the same counts
func retry() -> void:
	_closed = false
	_run = copy_run(_src)
	_items.clear()
	for inst: ItemInstance in _run.board.items() + _run.storage.items():
		_items[inst.uid] = inst
	board = _run.board.layout_copy()
	_history.clear()
	reason = ""
	shown = &""
	chosen = &""
	baseline = null
	changed_once = false
	original = measure()


## Drop the practice (switching sample or closing the window)
func close() -> void:
	_closed = true
	shown = &""
	_history.clear()


#region effects
## Layers and the battle-start numbers that come from placement, for [param lv]'s cards on [param target]:
## {roles: uid -> layer, armor, sky, pillars, stacks, per: uid -> {role, armor, sky, boons}}.
## Per piece = the whole minus the same board without that piece (same formula, nothing re-derived).
static func effects(lv: LevelModule, target: GridInventory) -> Dictionary:
	var run := lv.run_state() if lv != null else null
	var whole := EarthHeavenPerk.effect_for(lv, target, run)
	var roles := EarthHeaven.roles(target, true)
	var stacks := EarthHeavenPerk.pillar_stacks(lv)
	var per := {}
	for uid in roles:
		var without := target.layout_copy()
		without.remove(int(uid))
		var rest := EarthHeavenPerk.effect_for(lv, without, run)
		per[int(uid)] = {"role": roles[uid], "armor": whole.armor_gain - rest.armor_gain, "sky": whole.sky_true - rest.sky_true,
			"boons": stacks if roles[uid] == EarthHeaven.PILLAR else 0}
	return {"roles": roles, "armor": whole.armor_gain, "sky": whole.sky_true, "pillars": whole.pillar, "stacks": stacks, "per": per}


func measure(target: GridInventory = board) -> Dictionary:
	return effects(level(), target)


## Every piece at confirm time vs now: [{uid, role_was, role, was: {armor, sky, boons}, now: {...}, gained, lost}]
## (empty before confirming)
func changes(target: GridInventory = board) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if baseline == null:
		return out
	var a := effects(level(), baseline)
	var b := effects(level(), target)
	var uids: Array[int] = []
	for inst: ItemInstance in baseline.items() + target.items():
		if not uids.has(inst.uid):
			uids.append(inst.uid)
	uids.sort()
	for uid in uids:
		var was: Dictionary = (a["per"] as Dictionary).get(uid, {})
		var now: Dictionary = (b["per"] as Dictionary).get(uid, {})
		var gained := false
		var lost := false
		for k in ["armor", "sky", "boons"]:
			gained = gained or int(now.get(k, 0)) > int(was.get(k, 0))
			lost = lost or int(now.get(k, 0)) < int(was.get(k, 0))
		out.append({"uid": uid, "role_was": was.get("role", &""), "role": now.get("role", &""),
			"was": was, "now": now, "gained": gained, "lost": lost})
	return out
#endregion
