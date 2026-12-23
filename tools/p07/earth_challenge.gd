## P07-1O optional goal in the two-shield free trial, through the real entry (nothing is saved):
##     godot --path . --script res://tools/p07/earth_challenge.gd                     <- the pantheon page with the trial switch on;
##                                                                                     open the single trial, "try two shields", "try a goal"
##     godot --headless --path . --script res://tools/p07/earth_challenge.gd -- --replay [--lang=zh|en]
##                                                                                     <- auto replay through the real keys, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_challenge.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                                     <- same replay, one screenshot per step in [constant SHOTS]
## The page is the real pantheon panel (view mode) on the in-memory flow of tools/p07/earth_paired_trial.gd (scratch
## save and settings paths, never written). Text size: PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = every step
## matched. The replay prints both solutions (cells, the 1A contribution table, block numbers) and checks at the
## end that the flow's save state, the item uid counter, the global random stream and every file under user://
## are untouched and that nothing counted as a discovery.
extends CliTool

const PT := preload("res://tools/p07/earth_paired_trial.gd")
const STEPS: Array[String] = ["skip", "goal_open", "diagonal", "edge_shared", "rule_off", "trial_on", "undo", "redo",
	"fold_goal", "reopen_goal", "again", "solution_2", "counter", "drag_cancel", "reset", "hint_gap", "hint_example",
	"hint_fold", "fold_goal_2", "back", "reenter", "close"]
## Steps with a screenshot
const SHOTS: Array[String] = ["skip", "goal_open", "diagonal", "edge_shared", "rule_off", "trial_on", "undo", "solution_2",
	"counter", "drag_cancel", "hint_example", "back", "reenter"]
const SEED := 20261215

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _host: Control = null
var _flow: GameFlow = null
var _panel: Control = null
var _single: EarthTrialWindow = null
var _pair: P07EarthDemoWindow = null
var _opened := false
var _frames := 0
var _i := 0
var _bad := 0
var _uid0 := 0
var _rand0 := 0
var _meta0 := ""
var _files0 := {}
var _st := {}
var _snap := false


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	_shot = String(opts.get("shot", ""))
	_replay = opts.has("replay") or _shot != ""
	_lang = String(opts.get("lang", "zh"))
	UiText.lang = _lang
	var tier := OS.get_environment("PACKSDC_TEXT_SIZE")
	if tier != "":
		_tier = tier
		UiTheme.pinned_text_size = StringName(tier)
		UiTheme.set_text_size(StringName(tier))
	UiTheme.install()
	root.size = Vector2i(1600, 900)
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_host)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


func _open() -> void:
	_files0 = PT.user_files()
	_flow = PT.make_flow()
	_panel = PT.make_panel(_flow, _host)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_meta0 = JSON.stringify(_flow.meta.to_dict())
	_uid0 = ItemInstance._next_uid
	if _replay:
		_mute(true)
	seed(SEED)
	_rand0 = randi()
	seed(SEED)
	_flow.settings.earth_trial = true
	_panel.refresh()
	if not _replay:
		_panel.tree_exited.connect(func(): finish(0))


func _mute(on: bool) -> void:
	var audio := root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not on)


func tick(_delta: float) -> bool:
	if not _opened:
		_opened = true
		_open()
		return false
	if not _replay:
		return false
	_frames += 1
	var gap := 10 if _shot != "" else 2
	if _frames % gap == 1:
		if _i >= STEPS.size():
			_end()
			return true
		_do(STEPS[_i])
		_snap = _shot != "" and STEPS[_i] in SHOTS
		if not _snap:
			_i += 1
	elif _snap and _frames % gap == 8:
		var path := "%s/p07_1o_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_snap = false
		_i += 1
	return false


func _end() -> void:
	_expect("save state untouched (meta)", JSON.stringify(_flow.meta.to_dict()) == _meta0)
	_expect("item uid counter untouched", ItemInstance._next_uid == _uid0)
	_expect("global random stream untouched", randi() == _rand0)
	_expect("files under user:// untouched (%d before, nothing written or added)" % _files0.size(), PT.user_files() == _files0)
	_mute(false)
	print("REPLAY %s · %d steps · %d mismatches" % ["OK" if _bad == 0 else "FAIL", STEPS.size(), _bad])
	finish(0 if _bad == 0 else 1)


func _expect(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("   %s %s" % ["ok " if ok else "BAD", what])


#region input as the player gives it
func _at(w: Window, c: Vector2i) -> Vector2:
	var g: InventoryView = w.get("grid")
	return g.global_position + (Vector2(c) + Vector2(0.5, 0.5)) * g.cell_px


## Drag [param uid] by its top-left cell to [param to]; [param drop] false = still held (hovering)
func _drag(w: Window, uid: int, to: Vector2i, drop: bool) -> void:
	w.call("_begin", uid, Vector2i.ZERO, [] as Array[int])
	w.call("_hover", _at(w, to))
	if drop:
		w.call("_drop", _at(w, to))


func _esc(w: Window) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.pressed = true
	w.call("_handle", ev)
#endregion


func _a() -> int:
	return P07EarthDemo.guard_uid(_pair.current())


func _b() -> int:
	return P07EarthDemo.other_uid(_pair.current())


func _goal() -> Dictionary:
	return _pair.goal()


func _has(key: String) -> bool:
	return PT.has_text(_pair, key)


## One solution as the record wants it: cells of A and B, the 1A table of A (original / trial), block numbers
func _record(tag: String) -> String:
	var t := _pair.current()
	var a := _a()
	var b := _b()
	var off := P07EarthDemo.share(t.board, a, false)
	var on := P07EarthDemo.share(t.board, a, true)
	var bo := P07EarthDemo.blocks(t.board, a, false)
	var bt := P07EarthDemo.blocks(t.board, a, true)
	var g := _goal()
	var line := "%s: A %s · B %s · layers A %s, B %s · 1A original %s → trial %s · A extra %d → %d, B extra %d → %d, B own block %d → %d, B total %d → %d · A gives %d, B gains %d" % [
		tag, t.board.get_item(a).origin, t.board.get_item(b).origin, EarthHeaven.roles(t.board, true).get(a, &""),
		EarthHeaven.roles(t.board, true).get(b, &""), off["before"], on["after"], int(bo[a]["extra"]), int(bt[a]["extra"]),
		int(bo[b]["extra"]), int(bt[b]["extra"]), int(bo[b]["body"]), int(bt[b]["body"]), int(bo[b]["total"]), int(bt[b]["total"]),
		int(g["loss"]), int(g["gain"])]
	print("   SOLUTION ", line)
	return line


func _do(step: String) -> void:
	var w := _pair
	match step:
		"skip":
			var key := _panel.find_child("EarthTrial", true, false) as Button
			if key != null:
				key.pressed.emit()
			_single = PT.single_of(_panel)
			_drag(_single, _single.earth().shield_uid(), Vector2i(1, 1), true)
			_st["single"] = _single_sig()
			_single.pair_key.pressed.emit()
			_pair = _single.pair_window
			w = _pair
			_drag(w, _a(), Vector2i(1, 1), true)     # moving without the goal: nothing asks anything
		"goal_open":
			w._undo()
			w.goal_key.pressed.emit()
		"diagonal":
			_drag(w, _a(), Vector2i(1, 1), true)
			_drag(w, _b(), Vector2i(3, 3), true)
			w.hint_keys["gap"].pressed.emit()
		"edge_shared":
			_drag(w, _b(), Vector2i(2, 0), true)
			_drag(w, _a(), Vector2i(0, 0), true)
		"rule_off":
			_drag(w, _b(), Vector2i(3, 3), true)
			_drag(w, _a(), Vector2i(1, 2), true)
		"trial_on":
			w.rule_key.pressed.emit()
			_st["s1"] = _record("solution 1")
		"undo":
			(w.controls.get_child(0) as Button).pressed.emit()
		"redo":
			_drag(w, _a(), Vector2i(1, 2), true)
		"fold_goal":
			_st["blocks"] = JSON.stringify(P07EarthDemo.blocks(w.current().board, _a(), w.core.shared))
			w.goal_key.pressed.emit()
		"reopen_goal":
			w.goal_key.pressed.emit()
		"again":
			w.again_key.pressed.emit()
		"solution_2":
			_drag(w, _a(), Vector2i(1, 1), true)
			_drag(w, _b(), Vector2i(3, 1), true)
			_st["s2"] = _record("solution 2")
		"counter":
			w.rule_key.pressed.emit()
		"drag_cancel":
			_st["board"] = JSON.stringify(w.current().board.to_dict())
			_drag(w, _b(), Vector2i(1, 3), false)
			_st["held"] = [w._uid, w._report.text]
		"reset":
			_esc(w)
			w.rule_key.pressed.emit()
			w.reset_key.pressed.emit()
		"hint_gap":
			w.hint_keys["gap"].pressed.emit()
		"hint_example":
			w.hint_keys["example"].pressed.emit()
		"hint_fold":
			w.hint_keys["fold"].pressed.emit()
		"fold_goal_2":
			w.goal_key.pressed.emit()
		"back":
			_st["old_pair"] = w
			PT.back_key(w).pressed.emit()
		"reenter":
			_single.pair_key.pressed.emit()
			_pair = _single.pair_window
		"close":
			PT.back_key(_pair).pressed.emit()
	print("STEP %02d %s" % [_i + 1, step])
	_check(step)


func _single_sig() -> String:
	var s := _single
	return JSON.stringify([s.earth().board.to_dict(), s.earth()._history.size(), s.earth().has_card(EarthHeavenPerk.PILLAR)])


func _check(step: String) -> void:
	var w := _pair
	var g := _goal() if w != null and is_instance_valid(w) and not w.core.is_closed() else {}
	match step:
		"skip":
			_expect("real entry: pantheon page → single trial → \"try two shields\"; goal key there, goal closed, nothing asked",
				w != null and w.visible and w.free_only and w.goal_key != null and w.goal_key.visible and not w.goal_open
				and w.again_key.get_parent() != w._free_row and not _has("g_head") and w.hint_uid == GridInventory.EMPTY_UID)
		"goal_open":
			_expect("goal opened on the layout on show (start: A (0,0), B (0,4), nothing reset), A and B named, A picked for hints",
				w.goal_open and w.goal_key.button_pressed and _has("g_head") and _has("g_ab") and w.hint_uid == _a()
				and w.current().board.get_item(_a()).origin == Vector2i(0, 0) and w.current().board.get_item(_b()).origin == Vector2i(0, 4))
			_expect("not yet: A is on the edge (ground), the gap first, examples only on request",
				g["state"] == P07EarthChallenge.NOT_YET and g["reason"] == P07EarthShare.REASON_GROUND and _has("g_not_yet") and _has("g_more")
				and w.example().is_empty() and w.again_key.get_parent() == w._free_row and w.again_key.disabled)
		"diagonal":
			_expect("A (1,1), B (3,3) corner to corner: not yet (no neighbour); \"what's missing\" says corner only",
				g["state"] == P07EarthChallenge.NOT_YET and g["reason"] == P07EarthShare.REASON_NO_NEIGHBOUR and w.gap_open and PT.has_text(w, "hg_diagonal"))
		"edge_shared":
			_expect("A (0,0) shares an edge with B (2,0) but sits on the edge: not yet (ground), nothing passed on",
				g["state"] == P07EarthChallenge.NOT_YET and g["reason"] == P07EarthShare.REASON_GROUND and int(g["gain"]) == 0)
		"rule_off":
			_expect("A (1,2) pillar next to B (3,3): this layout would share, but the original rule is on: not met, says turn the trial on",
				g["state"] == P07EarthChallenge.RULE_OFF and not g["met"] and _has("g_rule_off") and w.again_key.disabled)
		"trial_on":
			_expect("trial on: met; A gives 1 (extra +1 → +0), B gains 1 (extra +1 → +2), B's own block unchanged, answered in place",
				g["state"] == P07EarthChallenge.MET and int(g["loss"]) == 1 and int(g["gain"]) == 1 and g["a_extra"] == [1, 0]
				and g["b_extra"] == [1, 2] and (g["b_body"] as Array)[0] == (g["b_body"] as Array)[1] and _has("g_met") and _has("g_from")
				and not w.again_key.disabled)
			_expect("nothing counted as a discovery", not w.core.discovered())
		"undo":
			_expect("undo: A back to (0,0), not met any more", w.current().board.get_item(_a()).origin == Vector2i(0, 0)
				and g["state"] == P07EarthChallenge.NOT_YET and w.again_key.disabled)
		"redo":
			_expect("A to (1,2) again: met again", g["state"] == P07EarthChallenge.MET)
		"fold_goal":
			_expect("fold: the plain trial goes on (layout, rule, numbers the same), A no longer picked, no goal text",
				not w.goal_open and not _has("g_head") and w.again_key.get_parent() != w._free_row and w.hint_uid == GridInventory.EMPTY_UID and w.core.shared
				and JSON.stringify(P07EarthDemo.blocks(w.current().board, _a(), w.core.shared)) == String(_st["blocks"]))
		"reopen_goal":
			_expect("open again on a layout that already meets it: the answer straight away", g["state"] == P07EarthChallenge.MET and _has("g_met"))
		"again":
			_expect("\"try another layout\": back to the start layout, the goal and the trial rule stay, not met",
				P07EarthDemo.at_start(w.current()) and w.goal_open and w.core.shared and g["state"] == P07EarthChallenge.NOT_YET
				and w._hint.text == P07EarthDemoWindow.tx("g_reset"))
		"solution_2":
			_expect("second layout: A (1,1), B (3,1) both pillars, met: A gives 1, B gains 1",
				g["state"] == P07EarthChallenge.MET and int(g["loss"]) == 1 and int(g["gain"]) == 1 and String(_st["s2"]) != String(_st["s1"]))
		"counter":
			_expect("same layout, trial rule off: not met (counter example)", g["state"] == P07EarthChallenge.RULE_OFF and not g["met"] and _has("g_rule_off"))
		"drag_cancel":
			var held: Array = _st["held"]
			_expect("holding B over another spot: the goal still reads the layout put down, and says it judges after the drop",
				int(held[0]) == _b() and String(held[1]).contains(P07EarthDemoWindow.tx("g_drop")) and g["state"] == P07EarthChallenge.RULE_OFF)
		"reset":
			_expect("Esc drops the drag (B where it was); then trial on and reset: start layout, goal still open, not met",
				w._uid == 0 and w.visible and P07EarthDemo.at_start(w.current()) and w.goal_open and w.core.shared and g["state"] == P07EarthChallenge.NOT_YET)
		"hint_gap":
			_expect("\"what's missing\" on A: the edge gap", w.gap_open and PT.has_text(w, "hg_edge"))
		"hint_example":
			var e := w.example()
			_expect("\"show a layout\" on request: an outlined one-move example for A, nothing moved", not e.is_empty()
				and P07EarthDemo.at_start(w.current()) and PT.has_text(w, "he_show"))
		"hint_fold":
			_expect("hints hidden: no example, no source; the goal stays", w.example().is_empty() and w.hint_uid == GridInventory.EMPTY_UID and w.goal_open)
		"fold_goal_2":
			_expect("goal folded again: plain trial", not w.goal_open and not _has("g_head"))
		"back":
			var old: P07EarthDemoWindow = _st["old_pair"]
			_expect("back: the two-shield trial goes, the single one as it was (board, card switches, undo record), focus on its key",
				(old.is_queued_for_deletion() or not old.visible) and _single.pair_window == null and _single.visible
				and _single_sig() == String(_st["single"]) and _single.pair_key.has_focus())
		"reenter":
			_expect("enter again: a fresh trial, goal closed (not kept across windows), start layout, original rule",
				w != _st["old_pair"] and not w.goal_open and not w.core.shared and P07EarthDemo.at_start(w.current()) and not _has("g_head"))
		"close":
			_expect("back again: single trial on show, nothing else open", _single.visible and _single.pair_window == null)
