## P07-1M: try the earth card batch just dealt on the pick page with this run's own bag, then go back
## and pick for real. For line 1 to hook to the pick page; nothing here is wired to it.
##
## Opened on the LIVE run (only read). [method why_not] says whether it may open: the run follows the
## earth god, the pick owed now is an ordinary earth card slot (not a regular pick, the select / seed
## batch, faith-change repicks or the generic fallback), its batch is already dealt and holds earth
## cards. Everything else happens on copies made with the 1I copy ([method P07EarthChoices.copy_run]:
## the same card defs, level state and layout, item instances are layout copies with the same uids, bags,
## gaps, locks and rotations kept), plus the run's ground items:
## - the practice run (never picked on) holds the unpicked start; the practice board starts as the run's
##   layout and moves go through the layout trial checks ([LayoutTrial], sandbox: never committed);
## - [method look]: a fresh copy of the unpicked start (start layout, as the pick page would take it)
##   picks the card for real; its numbers are measured on the start layout and on the practice layout
##   with [method P07EarthChoices.effects]. Switching cards starts again from the same unpicked start,
##   the practice layout is kept.
## The live run is never written. Any change to it (another batch, a pick, moved items, level, faith, the
## run ending) makes the practice stale ([method stale_reason]): every action is refused and the window
## drops it, so nothing can be laid over the new state.
class_name P07EarthLayout
extends "res://core/run/layout_trial.gd"

## Item uids the copies may take (the global counter is handed back)
const UID_BASE := 1_730_000_000

#region why it cannot open (why_not) / why an action is refused
const R_NO_RUN := "layout.no_run"            # no run, or the run is over
const R_NOT_EARTH := "layout.not_earth"      # the run does not follow the earth god (faithless included)
const R_NO_PICK := "layout.no_pick"          # no pick owed
const R_NORMAL := "layout.normal"            # the pick owed now is a regular level pick
const R_SPECIAL := "layout.special"          # the select / seed batch comes first
const R_REPICK := "layout.repick"            # faith-change repicks come first
const R_GENERIC := "layout.generic"          # the earth slot falls back to generic cards
const R_NOT_DEALT := "layout.not_dealt"      # the batch is not on show yet (the pick page deals it)
const R_NO_CARD := "layout.no_card"          # the batch holds no earth card
const R_STALE := "layout.stale"              # closed, or the live run changed since opening
const R_NOT_IN_BATCH := "layout.not_in_batch"
#endregion

## The batch as dealt on the live run, in order (earth cards only; the batch holds nothing else)
var cards: Array[StringName] = []
## The card shown now (&"" = none)
var shown := &""
## The live run's layout when opened ([method restore] goes back to it)
var start: GridInventory = null
var _src: RunState = null
var _sig := ""
var _picked: RunState = null


## The practice for [param run]'s pick page, or null when [method why_not] says it cannot open
## (then nothing is copied and nothing is shown: the pick page stays as it is)
static func open(run: RunState) -> P07EarthLayout:
	if why_not(run) != "":
		return null
	return P07EarthLayout.new(run)


## [param run] = the live run (only read). Use [method open]: it refuses runs this practice is not for
func _init(run: RunState) -> void:
	_src = run
	_sig = signature(run)
	super(copy_of(run), true)
	start = board.layout_copy()
	cards = earth_cards(LevelModule.of(run))


#region what may open
## Why [param run]'s pick page cannot open this practice ("" = it can)
static func why_not(run: RunState) -> String:
	if run == null or run.board == null or run.is_over():
		return R_NO_RUN
	var lv := LevelModule.of(run)
	if lv == null:
		return R_NO_PICK
	if lv.god() != EarthPool.GOD:
		return R_NOT_EARTH
	var cp := lv.current_pick()
	if cp.is_empty():
		return R_NO_PICK
	if bool(cp.get("seed", false)):
		return R_SPECIAL
	if bool(cp.get("convert", false)):
		return R_REPICK
	if not bool(cp.get("qual", false)):
		return R_NORMAL
	if bool(cp.get("generic", false)):
		return R_GENERIC
	if lv.offer_ids.is_empty() or not lv.offer_qual:
		return R_NOT_DEALT
	if earth_cards(lv).is_empty():
		return R_NO_CARD
	return ""


## The earth cards of the batch on show, in order
static func earth_cards(lv: LevelModule) -> Array[StringName]:
	var out: Array[StringName] = []
	if lv == null:
		return out
	var r := lv.rules()
	for s in lv.offer_ids:
		var cid := StringName(s)
		if r.god_of(cid) == EarthPool.GOD and r.is_qual(cid):
			out.append(cid)
	return out


## Everything of the live run the practice depends on, as one string: run identity, faith, level state
## (batch, draw counter, taken, counts), bag layout and ground items
static func signature(run: RunState) -> String:
	if run == null:
		return ""
	var lv := LevelModule.of(run)
	return JSON.stringify([run.run_id, run.run_seed, run.selected_faith, run.is_over(), lv.to_dict() if lv != null else {},
		run.board.to_dict() if run.board != null else {}, run.storage.to_dict() if run.storage != null else {}])
#endregion


#region reading
func source() -> RunState:
	return _src


func level() -> LevelModule:
	return LevelModule.of(_run)


func is_closed() -> bool:
	return _closed


## Why the practice may not go on ("" = it may): closed, or the live run is not what it was at opening
func stale_reason() -> String:
	if _closed:
		return R_STALE
	if why_not(_src) != "" or signature(_src) != _sig:
		return R_STALE
	return ""


## The live run changed: drop everything (the window closes on it)
func check_live() -> bool:
	if stale_reason() == "":
		return true
	close()
	reason = R_STALE
	return false
#endregion


#region actions
## Show [param cid]: a fresh copy of the unpicked start takes it for real. {} when refused ([member reason]).
## Returns [method report]
func look(cid: StringName) -> Dictionary:
	if not check_live():
		return {}
	if not cards.has(cid):
		reason = R_NOT_IN_BATCH
		return {}
	_drop_pick()
	var copy := copy_of(_run)
	var lv := LevelModule.of(copy)
	var at := lv.offer().find(cid)
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = UID_BASE
	var got := lv.pick(at) if at >= 0 else &""
	ItemInstance._next_uid = saved
	if got != cid:
		copy.dispose()
		reason = R_NOT_IN_BATCH
		return {}
	_picked = copy
	shown = cid
	reason = ""
	return report()


## Hide the card (nothing spent)
func unlook() -> void:
	_drop_pick()
	shown = &""
	reason = ""


## The level module of the copy that took [member shown] (null = none)
func picked() -> LevelModule:
	return LevelModule.of(_picked) if _picked != null else null


## Moves go through the layout trial checks; once stale every move is refused ("trial.stale", the trial's own key)
func preview(uid: int, at: Vector2i, rot: int, group: Array[int] = [], park := false) -> GridInventory:
	if not check_live():
		return _refuse("trial.stale")
	return super(uid, at, rot, group, park)


func undo() -> bool:
	if not check_live():
		return false
	return super()


## Back to the run's own layout (the card shown stays)
func restore() -> void:
	if not check_live():
		return
	board = start.layout_copy()
	_history.clear()
	reason = ""


## The practice never writes anything back
func confirm() -> bool:
	reason = "trial.demo_refuse"
	return false


## Drop the practice (going back, leaving the page, or the live run changed)
func close() -> void:
	_closed = true
	_drop_pick()
	shown = &""
	_history.clear()


func _drop_pick() -> void:
	if _picked != null:
		_picked.dispose()
	_picked = null
#endregion


#region numbers
## What [member shown] does: {card, start: {without, with}, now: {without, with}} = [method P07EarthChoices.effects]
## without and with the card, on the run's layout and on the practice layout. {} with no card shown
func report(target: GridInventory = board) -> Dictionary:
	if shown == &"" or _picked == null:
		return {}
	return {"card": shown,
		"start": {"without": P07EarthChoices.effects(level(), start), "with": P07EarthChoices.effects(picked(), start)},
		"now": {"without": P07EarthChoices.effects(level(), target), "with": P07EarthChoices.effects(picked(), target)}}


## Per piece, what the card adds on [param layout]: [{uid, role, armor, sky, boons}] for every piece that
## gains something (armor / true damage = sure numbers at battle start; boons = a random kind each)
func gains(layout: GridInventory) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if shown == &"":
		return out
	var a := P07EarthChoices.effects(level(), layout)
	var b := P07EarthChoices.effects(picked(), layout)
	var uids: Array = (b["per"] as Dictionary).keys()
	uids.sort()
	for uid in uids:
		var was: Dictionary = (a["per"] as Dictionary).get(uid, {})
		var now: Dictionary = b["per"][uid]
		var row := {"uid": int(uid), "role": now["role"], "armor": int(now["armor"]) - int(was.get("armor", 0)),
			"sky": int(now["sky"]) - int(was.get("sky", 0)), "boons": int(now["boons"]) - int(was.get("boons", 0))}
		if int(row["armor"]) != 0 or int(row["sky"]) != 0 or int(row["boons"]) != 0:
			out.append(row)
	return out


## With the card shown: every piece on the run's layout vs the practice layout
## [{uid, role_was, role, was: {armor, sky, boons}, now: {...}, gained, lost}] (the 1I shape)
func changes(target: GridInventory = board) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if shown == &"":
		return out
	var a := P07EarthChoices.effects(picked(), start)
	var b := P07EarthChoices.effects(picked(), target)
	var uids: Array[int] = []
	for inst: ItemInstance in start.items() + target.items():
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


#region copies and checks
## The 1I copy of [param src] (layout from [param layout] when given) plus copies of its ground items
static func copy_of(src: RunState, layout: GridInventory = null) -> RunState:
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = UID_BASE
	var s := P07EarthChoices.copy_run(src, layout)
	if src.storage != null:
		s.storage = ItemStash.new(RunState.STORAGE_ID, src.storage.capacity)
		for inst: ItemInstance in src.storage.items():
			s.storage.admit(inst.layout_copy())
	ItemInstance._next_uid = saved
	return s


## A run that never opened the practice, laid out as [param layout], takes [param cid] for real:
## [method P07EarthChoices.effects] on that layout ({} when it cannot take it)
static func control(src: RunState, cid: StringName, layout: GridInventory) -> Dictionary:
	var s := copy_of(src, layout)
	var lv := LevelModule.of(s)
	var at := lv.offer().find(cid)
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = UID_BASE
	var got := lv.pick(at) if at >= 0 else &""
	ItemInstance._next_uid = saved
	var out := P07EarthChoices.effects(lv, s.board) if got == cid else {}
	s.dispose()
	return out
#endregion
