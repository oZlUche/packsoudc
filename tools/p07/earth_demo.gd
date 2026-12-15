## P07-1C two-shield trial and discovery demo, standalone (no run, no faith pick, no save):
##     godot --path . --script res://tools/p07/earth_demo.gd                     <- open the demo, play by hand, close to exit
##     godot --headless --path . --script res://tools/p07/earth_demo.gd -- --replay [--lang=zh|en]
##                                                                                 <- auto replay of both routes, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_demo.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                                 <- same replay, one screenshot per step
##     ... -- --hints [--shot=<dir>] [--lang=zh|en]                              <- P07-1G hint walk instead (1A sample,
##                                                                                 apart, what's missing, examples, fit by hand,
##                                                                                 share, undo, other-side pillar, shield B, hide)
## Text size: PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = every step matched, 1 = a step did not match.
## Shot mode: one picture per step except "close" (the window is gone; the log says SHOT SKIP); a picture that
## cannot be saved, or a missing one, counts as a mismatch.
## Replay also checks that the uid counter and the global random stream are untouched; the hint walk also
## checks after every hint key that layout, undo stack, practice save and simulated events did not move.
extends CliTool

const STEPS: Array[String] = ["start", "hover", "drop", "trial_on", "away", "undo", "reset",
	"practice", "settle_alone", "arrange", "settle_normal", "pick", "accept", "settle_trial",
	"defeat", "prefer_on", "defeat_again", "pick_again", "close"]
## P07-1G hint walk (free trial)
const HINT_STEPS: Array[String] = ["h_start", "h_sample", "h_select", "h_apart", "h_gap", "h_example",
	"h_another", "h_follow", "h_share", "h_undo", "h_other_side", "h_pick_b", "h_fold", "close"]
const SEED := 20261215

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _steps: Array[String] = STEPS
## P07-1G: what hint keys must not touch, taken before each hint action
var _still := ""
var _w: P07EarthDemoWindow = null
var _host: Control = null
var _frames := 0
var _i := 0
var _bad := 0
## screenshots actually written (shot mode); every step but "close" must have one
var _shots := 0
var _uid0 := 0
var _rand0 := 0


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	_shot = String(opts.get("shot", ""))
	if opts.has("hints"):
		_steps = HINT_STEPS
	_replay = opts.has("replay") or opts.has("hints") or _shot != ""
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


func _open() -> bool:
	var items := ItemDatabase.new()
	items.load_dir()
	_uid0 = ItemInstance._next_uid
	seed(SEED)
	_rand0 = randi()
	seed(SEED)
	_w = P07EarthDemoWindow.open(_host, items)
	if _w == null:
		push_error("steel_round_shield missing: demo cannot open")
		finish(1)
		return false
	if not _replay:
		_w.tree_exited.connect(func(): finish(0))
	return true


func _at(c: Vector2i) -> Vector2:
	return _w.grid.global_position + (Vector2(c) + Vector2(0.5, 0.5)) * _w.grid.cell_px


func _drag(uid: int, to: Vector2i, drop: bool) -> void:
	_w._begin(uid, Vector2i.ZERO, [] as Array[int])
	_w._hover(_at(to))
	if drop:
		_w._drop(_at(to))


func tick(_delta: float) -> bool:
	if _w == null:
		return not _open()
	if not _replay:
		return false
	_frames += 1
	var gap := 10 if _shot != "" else 2
	if _frames % gap == 1:
		if _i >= _steps.size():
			_end()
			return true
		if _steps == HINT_STEPS:
			_hint_step(_steps[_i])
		else:
			_do(_steps[_i])
		if _shot == "" or _steps[_i] == "close":
			if _shot != "" and _steps[_i] == "close":
				print("SHOT SKIP %02d close: the window is gone after closing, nothing to capture" % (_i + 1))
			_i += 1
	elif _shot != "" and _frames % gap == 8 and _i < _steps.size():
		var path := "%s/p07_%s_%s_%s_%02d_%s.png" % [_shot, "1g" if _steps == HINT_STEPS else "1c", _lang, _tier, _i + 1, _steps[_i]]
		var img := root.get_texture().get_image()
		if img != null and img.save_png(path) == OK:
			_shots += 1
			print("SHOT ", path)
		else:
			_expect("shot %02d %s saved" % [_i + 1, _steps[_i]], false)
		_i += 1
	return false


func _end() -> void:
	if _shot != "":
		var want := _steps.size() - _steps.count("close")
		_expect("%d shots for %d steps (close has none)" % [_shots, want], _shots == want)
	var same_uid := ItemInstance._next_uid == _uid0
	var same_rand := randi() == _rand0
	_expect("uid counter untouched", same_uid)
	_expect("global random stream untouched", same_rand)
	print("REPLAY %s · %d steps · %d mismatches" % ["OK" if _bad == 0 else "FAIL", _steps.size(), _bad])
	finish(0 if _bad == 0 else 1)


func _expect(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("   %s %s" % ["ok " if ok else "BAD", what])


func _extra(uid: int) -> int:
	var t := _w.current()
	var on := _w.core.shared if _w.route == P07EarthDemoWindow.FREE else _w.core.trial_on()
	return int((P07EarthDemo.blocks(t.board, P07EarthDemo.guard_uid(t), on).get(uid, {"extra": -99}) as Dictionary)["extra"])


func _do(step: String) -> void:
	var c := _w.core
	var t := _w.current()
	var a := P07EarthDemo.guard_uid(t)
	var b := P07EarthDemo.other_uid(t)
	var last := ""
	match step:
		"start", "practice":
			if step == "practice":
				_w.tab_keys[P07EarthDemoWindow.SIM].pressed.emit()
				t = _w.current()
				a = P07EarthDemo.guard_uid(t)
				b = P07EarthDemo.other_uid(t)
		"hover":
			_drag(a, Vector2i(1, 2), false)
		"drop":
			_w._drop(_at(Vector2i(1, 2)))
		"trial_on":
			_w.rule_key.pressed.emit()
		"away":
			_drag(b, Vector2i(4, 4), true)
		"undo":
			_w._undo()
		"reset":
			_w.reset_key.pressed.emit()
		"arrange":
			_drag(a, Vector2i(1, 2), true)
		"settle_alone", "settle_normal", "settle_trial":
			_w.sim_keys["settle"].pressed.emit()
		"pick", "pick_again":
			_w.sim_keys["pick"].pressed.emit()
		"accept":
			_w.sim_keys["accept"].pressed.emit()
		"defeat", "defeat_again":
			_w.sim_keys["defeat"].pressed.emit()
		"prefer_on":
			_w.sim_keys["prefer"].pressed.emit()
		"close":
			_w._close()
	if step != "close":
		last = String(c.events.back()["reason"]) if not c.events.is_empty() else ""
	print("STEP %02d %s" % [_i + 1, step])
	match step:
		"start":
			_expect("A ground +2, B +0, nobody gets it", _extra(a) == 2 and _extra(b) == 0 and _w.benefit_uid == GridInventory.EMPTY_UID)
		"hover":
			_expect("hover marks B, A still at (0,0)", _w.benefit_uid == b and t.board.get_item(a).origin == Vector2i(0, 0))
		"drop":
			_expect("original rule: A +1, B +1", t.board.get_item(a).origin == Vector2i(1, 2) and _extra(a) == 1 and _extra(b) == 1 and _w.benefit_uid == b)
		"trial_on":
			_expect("trial: A +0, B +2", c.shared and _extra(a) == 0 and _extra(b) == 2 and _w.benefit_uid == b)
		"away":
			_expect("B moved off: no neighbour, nobody gets it", _w.benefit_uid == GridInventory.EMPTY_UID and _extra(a) == 1)
		"undo":
			_expect("undo puts B back: B +2 again", _extra(b) == 2 and _w.benefit_uid == b)
		"reset":
			_expect("reset: back to start, A ground", P07EarthDemo.at_start(t) and _w.benefit_uid == GridInventory.EMPTY_UID)
		"practice":
			_expect("practice board at start, not discovered", _w.route == P07EarthDemoWindow.SIM and P07EarthDemo.at_start(t) and not c.discovered())
		"settle_alone":
			_expect("ground only gives itself: self_only, not discovered", last == P07EarthDiscovery.REASON_SELF_ONLY and not c.discovered())
		"arrange":
			_expect("practice A at (1,2) beside B", t.board.get_item(a).origin == Vector2i(1, 2) and _w.benefit_uid == b)
		"settle_normal":
			_expect("normal transfer: offerable, still not discovered", last == P07EarthDiscovery.REASON_OFFERABLE and not c.discovered())
		"pick":
			_expect("next pick offers the trial", last == P07EarthDiscovery.REASON_OFFER and c.offer_open())
		"accept":
			_expect("trial accepted this run", last == P07EarthDiscovery.REASON_ACCEPTED and c.trial_on() and not c.discovered())
		"settle_trial":
			_expect("trial transfer: discovered", last == P07EarthDiscovery.REASON_DISCOVERED and bool(c.events.back()["new"]) and c.discovered())
		"defeat":
			_expect("defeat keeps discovery, run 2, preference off", c.discovered() and c.run_no == 2 and not c.prefer() and not c.run_extra)
		"prefer_on":
			_expect("preference on for next run", last == P07EarthDiscovery.REASON_PREFER_SET and c.prefer() and not c.run_extra)
		"defeat_again":
			_expect("run 3 starts with the extra option", c.run_no == 3 and c.run_extra and c.discovered())
		"pick_again":
			_expect("no first-discovery offer after discovery", last == P07EarthDiscovery.REASON_NO_OFFER and not c.offer_open())
		"close":
			_expect("closed: practice save destroyed", c.is_closed() and c.save.is_empty() and c.free == null)


#region P07-1G hint walk
## Press and release on a shield's own cell (+1, +1 inside it): a click, not a move
func _click(uid: int) -> void:
	var at := _w.trial.board.get_item(uid).origin + Vector2i.ONE
	_w._begin(uid, Vector2i.ONE, [] as Array[int])
	_w._drop(_at(at))


## Snapshot of what hint keys must leave alone
func _frozen() -> String:
	var c := _w.core
	return JSON.stringify([_w.trial.board.to_dict(), _w.trial._history.size(), c.save, c.events.size(), ItemInstance._next_uid])


## The report holds the longest fixed piece of [param key]'s text (between format marks)
func _has(key: String) -> bool:
	var parts := P07EarthDemoWindow.tx(key).split("%")
	var best := ""
	for i in parts.size():
		var piece := parts[i] if i == 0 else parts[i].substr(1)
		if piece.length() > best.length():
			best = piece
	return _w._report.text.contains(best)


## The example on show, placed on a copy through the trial's own move rules: target and block numbers
func _example_ok(e: Dictionary) -> bool:
	var t := _w.trial
	var copy := t.preview(int(e["uid"]), e["at"], int(e["rot"]))
	if copy == null:
		return false
	var a := P07EarthDemo.guard_uid(t)
	var s := P07EarthDemo.share(copy, a, false)
	var off := P07EarthDemo.blocks(copy, a, false)
	var on := P07EarthDemo.blocks(copy, a, true)
	var tgt := int(e["target_uid"])
	return copy.to_dict() == P07EarthHints.moved(t.board, t.item(int(e["uid"])), e["at"], int(e["rot"])).to_dict() \
		and String(s["reason"]) == P07EarthShare.REASON_DISABLED and int(s["target_uid"]) == tgt \
		and int(off[a]["extra"]) == 1 and int(off[tgt]["extra"]) == 1 and int(on[a]["extra"]) == 0 and int(on[tgt]["extra"]) == 2


func _hint_step(step: String) -> void:
	var t := _w.current()
	var a := P07EarthDemo.guard_uid(t)
	var b := P07EarthDemo.other_uid(t)
	var keys := _w.hint_keys
	var frozen := step in ["h_select", "h_gap", "h_example", "h_another", "h_pick_b", "h_fold"]
	if frozen:
		_still = _frozen()
	match step:
		"h_sample":
			_drag(a, Vector2i(1, 1), true)
			_drag(b, Vector2i(3, 1), true)
		"h_select":
			_click(a)
		"h_apart":
			_drag(b, Vector2i(3, 3), true)
		"h_gap":
			keys["gap"].pressed.emit()
		"h_example":
			keys["example"].pressed.emit()
		"h_another":
			keys["next"].pressed.emit()
		"h_follow":
			_drag(a, Vector2i(1, 2), true)
		"h_share":
			_w.rule_key.pressed.emit()
		"h_undo":
			_w._undo()
		"h_other_side":
			_w.reset_key.pressed.emit()
			_drag(b, Vector2i(3, 1), true)
			_drag(a, Vector2i(4, 3), true)
		"h_pick_b":
			_click(b)
			keys["gap"].pressed.emit()
		"h_fold":
			keys["fold"].pressed.emit()
		"close":
			_w._close()
	print("STEP %02d %s" % [_i + 1, step])
	if frozen:
		_expect("hint keys left layout, undo stack, practice save, events and uids alone", _frozen() == _still)
	var st := P07EarthHints.status(t.board, {}, a) if step != "close" else {}
	var e := _w.example() if step != "close" else {}
	match step:
		"h_start":
			_expect("no source picked: one passive line, hint keys off", _w.hint_uid == GridInventory.EMPTY_UID and _has("h_pick")
				and keys["gap"].disabled and keys["example"].disabled and keys["next"].disabled and keys["fold"].disabled)
		"h_sample":
			_expect("1A sample A (1,1), B (3,1): A can pass to B, still no hint shown", bool(st["ready"]) and int(st["target_uid"]) == b
				and _w.hint_uid == GridInventory.EMPTY_UID and t._history.size() == 2)
		"h_select":
			_expect("click A: picked, no move, ready to B, own table A+1 B+1 -> A+0 B+2", _w.hint_uid == a and _has("hs_ready")
				and st["before"] == {a: 1, b: 1} and st["after"] == {a: 0, b: 2} and keys["example"].disabled)
		"h_apart":
			_expect("B to (3,3): A is a pillar without a valid neighbour", String(st["reason"]) == P07EarthShare.REASON_NO_NEIGHBOUR and _has("hs_no_neighbour") and not keys["example"].disabled)
		"h_gap":
			var g := P07EarthHints.gap(t.board, {}, a, [])
			_expect("what's missing: corner contact only, cells (2,2) / (3,3)", _w.gap_open and String(g["kind"]) == P07EarthHints.GAP_DIAGONAL
				and g["mine"] == [Vector2i(2, 2)] and g["theirs"] == [Vector2i(3, 3)] and _has("hg_diagonal"))
		"h_example":
			_expect("example 1: A one step to (2,1), checked on a copy", _w._examples.size() == 12 and int(e["uid"]) == a and e["at"] == Vector2i(2, 1)
				and _example_ok(e) and _has("he_show") and t.board.get_item(a).origin == Vector2i(1, 1))
		"h_another":
			_expect("example 2: A to (1,2), checked on a copy", _w.example_at == 1 and e["at"] == Vector2i(1, 2) and _example_ok(e))
		"h_follow":
			_expect("A put there by hand: example folded, A ready to B", e.is_empty() and bool(st["ready"]) and int(st["target_uid"]) == b and _has("hs_ready"))
		"h_share":
			_expect("sharing on: A +0, B +2 marked now", _w.core.shared and _extra(a) == 0 and _extra(b) == 2 and _w._report.text.contains(P07EarthDemoWindow.tx("hc_now_mark")))
		"h_undo":
			_expect("undo: corner contact again, gap follows", t.board.get_item(a).origin == Vector2i(1, 1) and _w.gap_open and _has("hg_diagonal") and e.is_empty())
		"h_other_side":
			_expect("other-side pillar A (4,3) under B (3,1): ready to B", t.board.get_item(a).origin == Vector2i(4, 3) and bool(st["ready"]) and int(st["target_uid"]) == b and _extra(b) == 2)
		"h_pick_b":
			_expect("click B: no layer, moving cannot fix, no layout offered", _w.hint_uid == b and _has("hs_no_layer") and _has("hg_no_layer") and keys["example"].disabled)
		"h_fold":
			_expect("hide: back to the passive line", _w.hint_uid == GridInventory.EMPTY_UID and not _w.gap_open and _has("h_pick"))
		"close":
			_expect("closed: sandboxes destroyed", _w.core.is_closed() and _w.core.free == null)
#endregion
