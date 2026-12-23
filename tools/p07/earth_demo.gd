## P07-1C two-shield trial and discovery demo, standalone (no run, no faith pick, no save):
##     godot --path . --script res://tools/p07/earth_demo.gd                     <- open the demo, play by hand, close to exit
##     godot --headless --path . --script res://tools/p07/earth_demo.gd -- --replay [--lang=zh|en]
##                                                                                 <- auto replay of both routes, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_demo.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                                 <- same replay, one screenshot per step
## Text size: PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = every step matched, 1 = a step did not match.
## Replay also checks that the uid counter and the global random stream are untouched.
extends CliTool

const STEPS: Array[String] = ["start", "hover", "drop", "trial_on", "away", "undo", "reset",
	"practice", "settle_alone", "arrange", "settle_normal", "pick", "accept", "settle_trial",
	"defeat", "prefer_on", "defeat_again", "pick_again", "close"]
const SEED := 20261215

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _w: P07EarthDemoWindow = null
var _host: Control = null
var _frames := 0
var _i := 0
var _bad := 0
var _uid0 := 0
var _rand0 := 0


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
		if _i >= STEPS.size():
			_end()
			return true
		_do(STEPS[_i])
		if _shot == "" or STEPS[_i] == "close":
			_i += 1
	elif _shot != "" and _frames % gap == 8:
		var path := "%s/p07_1c_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_i += 1
	return false


func _end() -> void:
	var same_uid := ItemInstance._next_uid == _uid0
	var same_rand := randi() == _rand0
	_expect("uid counter untouched", same_uid)
	_expect("global random stream untouched", same_rand)
	print("REPLAY %s · %d steps · %d mismatches" % ["OK" if _bad == 0 else "FAIL", STEPS.size(), _bad])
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
