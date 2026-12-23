## P07-1C: playable demo of the earth "share the guard" trial and of its natural discovery.
## Two separate sandboxes, both thrown away on [method close]:
##
## - [member free]: a free trial board with two LENT steel round shields; shield A carries a demo earth
##   guard layer, shield B none. The player drags them around and toggles the original rule against
##   the trial ([member shared]). Nothing from this board is ever sent to discovery.
## - [member practice]: an isolated practice save with its own two shields (same start layout) and its
##   own [P07EarthDiscovery] state ([member save]). Only an explicit simulated battle settle
##   ([method settle]) turns the real 1A preview of the practice layout into a synthetic battle transfer
##   for 1B. Every practice event key and run key starts with [constant SIM]; the save key with "practice:".
##
## Rules are never rewritten here: drag / validate / undo = [LayoutTrial] in sandbox mode, block numbers =
## [BattleCompiler] (earth vs no faith), the move = [P07EarthShare], discovery = [P07EarthDiscovery].
## Real items, the uid counter, saves, random state and formal draws are not touched: the four demo
## shields borrow uids from [constant UID_BASE] / [constant PRACTICE_BASE] and the counter is put back.
class_name P07EarthDemo
extends RefCounted

const Trial := preload("res://core/run/layout_trial.gd")


## The sandbox: [LayoutTrial] drag / validate / undo as is; the whole-player measure is skipped
## (a bare scratch run has no character to compile; the demo reads block per shield via [method blocks])
class DemoTrial extends "res://core/run/layout_trial.gd":
	func measure(_target: GridInventory = board) -> Dictionary:
		return {}

const SHIELD := &"steel_round_shield"
const SIZE := Vector2i(7, 7)
## Shield A (with the layer) and shield B start on the edge, apart: both ground, nothing moves yet.
## The demo never hints where to put them.
const START: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 4)]
## Lent shields of the free trial (far above real items, apart from EarthTrial's 1_500_000_000)
const UID_BASE := 1_500_000_100
## The practice save's own shields
const PRACTICE_BASE := 1_500_000_110
## Prefix of every simulated key (runs, events, pick windows)
const SIM := "sim:"

## Route 1: free trial with lent shields
var free: Trial = null
## Route 2: the practice save's board
var practice: Trial = null
## Route 1: trial rule on (false = original rule)
var shared := false
## Route 2: the practice save's discovery state (1B shape)
var save: Dictionary = {}
## Route 2: every simulated event and 1B's answer, oldest first: {kind, reason, new, event}
var events: Array[Dictionary] = []
## Route 2: which simulated run this is (1 = first)
var run_no := 1
## Route 2: the extra option snapshot this run started with (prefer at run start)
var run_extra := false
var _n := 0
var _last_window := ""
var _closed := false


## The demo needs the shield in content
static func available(items: ItemDatabase) -> bool:
	return items != null and items.get_def(SHIELD) != null


## A throwaway run for one sandbox: earth faith, no cards, a bare 7x7 board, shield A (layer) and B.
## Borrows uids from [param base] and restores the real counter.
static func scratch(items: ItemDatabase, base: int) -> RunState:
	var s := RunState.new()
	s.items = items
	s.selected_faith = TempLayers.EARTH
	s.board = GridInventory.new(SIZE, RunState.BOARD_ID, false)
	s.storage = ItemStash.new(RunState.STORAGE_ID, 0)
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = base
	for i in START.size():
		var inst := ItemInstance.create(items.get_def(SHIELD))
		if i == 0:
			inst.state[TempLayers.MARK_KEY] = {"kind": String(TempLayers.EARTH_GUARD), "faith": String(TempLayers.EARTH)}
		s.board.place(inst, START[i], 0)
	ItemInstance._next_uid = saved
	var lv := LevelModule.new()
	s.modules[LevelModule.ID] = lv
	lv.install(s)
	return s


## [param tag] names this practice save (default "demo"); the save key is "practice:<tag>"
func _init(items: ItemDatabase, tag: String = "demo") -> void:
	free = DemoTrial.new(scratch(items, UID_BASE), true)
	practice = DemoTrial.new(scratch(items, PRACTICE_BASE), true)
	save = {"save_key": "practice:" + tag, "faith": String(TempLayers.EARTH), "discovered": false,
		"prefer": false, "offerable": false, "run_key": "", "past_runs": [], "trial_run": "",
		"offer_window": "", "skipped_window": "", "seen": []}
	_apply(_event("run_start", "run", {}))


func is_closed() -> bool:
	return _closed


## Everything goes: boards, practice save, events
func close() -> void:
	_closed = true
	free = null
	practice = null
	save = {}
	events.clear()


#region shared helpers
## Shield A (the one with the earth guard layer) of a sandbox
static func guard_uid(t: Trial) -> int:
	return _nth(t, 0)


## Shield B of a sandbox
static func other_uid(t: Trial) -> int:
	return _nth(t, 1)


static func _nth(t: Trial, i: int) -> int:
	if t == null:
		return GridInventory.EMPTY_UID
	var ids: Array = t._items.keys()
	ids.sort()
	return int(ids[i]) if i < ids.size() else GridInventory.EMPTY_UID


## Fighters the way the compiler collects them: non-bag, not benched, uid ascending
static func fighters_of(board: GridInventory) -> Array[int]:
	var out: Array[int] = []
	if board == null:
		return out
	for raw in board.items():
		var inst := raw as ItemInstance
		if inst.def != null and not board.acts_as_bag(inst.def) and not inst.is_benched():
			out.append(inst.uid)
	out.sort()
	return out


## The 1A preview for [param source] on [param board] (no dormant items here: the shields have no faith)
static func share(board: GridInventory, source: int, enabled: bool) -> Dictionary:
	return P07EarthShare.preview(board, fighters_of(board), {}, source, enabled)


## Block of every shield on [param board]: uid -> {body, extra, total}.
## body = compile without faith; extra = earth compile minus body (original rule), then moved by the
## 1A preview when [param enabled] and the move applies.
static func blocks(board: GridInventory, source: int, enabled: bool) -> Dictionary:
	var out := {}
	if board == null:
		return out
	var body := _compiled(board, &"")
	var rule := _compiled(board, TempLayers.EARTH)
	var s := share(board, source, enabled)
	var moved := String(s["reason"]) == P07EarthShare.REASON_SHARED
	for uid in body:
		var extra := int(rule.get(uid, body[uid])) - int(body[uid])
		if moved:
			extra += int((s["after"] as Dictionary).get(uid, 0)) - int((s["before"] as Dictionary).get(uid, 0))
		out[uid] = {"body": int(body[uid]), "extra": extra, "total": int(body[uid]) + extra}
	return out


static func _compiled(board: GridInventory, faith: StringName) -> Dictionary:
	var inp := CompileInput.new()
	inp.faith = FaithTags.tag_of(faith)
	var out := {}
	for it in BattleCompiler.compile(board, inp).items:
		out[it.source_uid] = roundi(StatMath.to_float(it.stats.total_of(BattleStats.BLOCK)))
	return out


## Put a sandbox back to its start layout (undo history cleared)
static func reset_trial(t: Trial) -> void:
	if t == null:
		return
	t.board = t._run.board.layout_copy()
	t._history.clear()
	t.reason = ""


static func at_start(t: Trial) -> bool:
	return t != null and t.board.to_dict() == t._run.board.to_dict()
#endregion


#region route 1: free trial
func set_shared(on: bool) -> void:
	shared = on


## Route 1 preview of shield A on [param board] (default: the current free board)
func free_share(board: GridInventory = null) -> Dictionary:
	return share(board if board != null else free.board, guard_uid(free), shared)


func free_blocks(board: GridInventory = null) -> Dictionary:
	return blocks(board if board != null else free.board, guard_uid(free), shared)
#endregion


#region route 2: simulated run in the practice save
## The practice run accepted the trial (the next settle uses the trial rule)
func trial_on() -> bool:
	return not _closed and String(save.get("trial_run", "")) != "" and save["trial_run"] == save["run_key"]


func offer_open() -> bool:
	return not _closed and String(save.get("offer_window", "")) != ""


func discovered() -> bool:
	return not _closed and bool(save.get("discovered", false))


func prefer() -> bool:
	return not _closed and bool(save.get("prefer", false))


## What the next simulated settle would send, from the real 1A preview of [param board]
## (default: the practice board). Nothing is sent.
## {share, mode, to_other, gain}: normal = the neighbour's actual extra; trial = only the target's
## positive increase over the original rule.
func battle_preview(board: GridInventory = null) -> Dictionary:
	var b := board if board != null else practice.board
	var on := trial_on()
	var s := share(b, guard_uid(practice), on)
	var target := int(s["target_uid"])
	var before: Dictionary = s["before"]
	var after: Dictionary = s["after"]
	var gain := 0
	match String(s["reason"]):
		P07EarthShare.REASON_SHARED:
			gain = maxi(0, int(after.get(target, 0)) - int(before.get(target, 0)))
		P07EarthShare.REASON_DISABLED:
			gain = int(before.get(target, 0))
	return {"share": s, "mode": "trial" if on else "normal", "to_other": gain > 0, "gain": gain}


## Simulated battle settle: send the current practice layout's transfer to 1B as a settled battle of
## the practice save (its own shields, so not borrowed)
func settle() -> Dictionary:
	if _closed:
		return _apply(_event("transfer", "battle", {}))
	var p := battle_preview()
	return _apply(_event("transfer", "battle", {"mode": p["mode"], "faith": String(save["faith"]),
		"settled": true, "to_other": p["to_other"], "borrowed": false, "gain": int(p["gain"])}))


## Simulated normal card pick window
func next_pick() -> Dictionary:
	_last_window = "%spick:%d" % [SIM, _n + 1]
	return _apply(_event("pick_window", "pick", {"window_key": _last_window}))


func accept() -> Dictionary:
	return _apply(_event("accept", "player", {"window_key": _window()}))


func skip() -> Dictionary:
	return _apply(_event("skip", "player", {"window_key": _window()}))


func set_prefer(on: bool) -> Dictionary:
	return _apply(_event("set_prefer", "player", {"value": on}))


## Simulated defeat, then a new practice run; discovery and preference stay with the practice save
func defeat_restart() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append(_apply(_event("run_end", "run", {"result": "lose"})))
	run_no += 1
	out.append(_apply(_event("run_start", "run", {})))
	return out


## The open window, else the last one offered (1B answers stale_window)
func _window() -> String:
	var w := String(save.get("offer_window", ""))
	return w if w != "" else (_last_window if _last_window != "" else SIM + "pick:0")


func run_key() -> String:
	return "%srun:%d" % [SIM, run_no]


func _event(kind: String, source: String, fields: Dictionary) -> Dictionary:
	_n += 1
	var e := {"save_key": String(save.get("save_key", "")), "run_key": run_key() if kind == "run_start" else String(save.get("run_key", "")),
		"event_key": "%s%s:%d" % [SIM, kind, _n], "source": source, "kind": kind}
	e.merge(fields, true)
	return e


func _apply(e: Dictionary) -> Dictionary:
	if _closed:
		return {"kind": e["kind"], "reason": P07EarthDiscovery.REASON_INVALID, "new": false, "event": e}
	var r := P07EarthDiscovery.advance(save, e)
	if r["next"] != null:
		save = r["next"]
	if String(e["kind"]) == "run_start" and r["reason"] == P07EarthDiscovery.REASON_RUN_STARTED:
		run_extra = bool(save["prefer"])
	var row := {"kind": String(e["kind"]), "reason": String(r["reason"]), "new": bool(r["new_discovery"]), "event": e}
	events.append(row)
	return row
#endregion
