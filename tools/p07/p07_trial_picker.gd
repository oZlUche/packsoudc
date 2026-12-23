## P07-T06 "what do you want to try?" picker over the real entries (today: the two-shield free trial). Nothing is saved:
##     godot --path . --script res://tools/p07/p07_trial_picker.gd                    <- a page with one key that opens the
##                                                                                     picker; click by hand, close the page to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_picker.gd -- --replay [--lang=zh|en] [--narrow]
##                                                                                     <- auto replay through the real keys
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_picker.gd -- --replay --shot=<dir> [--lang=zh|en] [--narrow]
##                                                                                     <- same replay, one screenshot per step in [constant SHOTS]
## --narrow lays the picker out in a 460 px wide room. Text size: PACKSDC_TEXT_SIZE=small|medium|large.
## Exit 0 = every step matched. The replay opens the trial three times (Esc, then Back after moving a shield and
## opening the goal, then the trial's own title-bar close), opens the picker again and leaves with Esc, and checks at
## the end that the save state, the item uid counter, the global random stream and every file under user:// are
## untouched and that nothing counted as a discovery. Test-only mock entries never appear here.
extends CliTool

const PT := preload("res://tools/p07/earth_paired_trial.gd")
const STEPS: Array[String] = ["open", "pick", "try_1", "esc", "try_2", "move", "back", "try_3", "close_all", "reopen", "leave"]
## Steps with a screenshot
const SHOTS: Array[String] = ["open", "pick", "try_1", "esc", "move", "back", "close_all", "reopen"]
const SEED := 20261217
const NARROW := Vector2(460, 0)

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _narrow := false
var _host: Control = null
var _caller: Button = null
var _flow: GameFlow = null
var _picker: P07TrialPickerWindow = null
var _trial: P07EarthDemoWindow = null
var _ends: Array = []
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
	_narrow = opts.has("narrow")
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
	var page := PanelContainer.new()
	UiTheme.stone(page, UiTheme.ART_STONE_SLATE, 0)
	_host.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := CenterContainer.new()
	page.add_child(box)
	_caller = UiTheme.make_stone_button(P07TrialPickerWindow.tx("head"), open_picker, true)
	box.add_child(_caller)
	_caller.grab_focus()
	_meta0 = JSON.stringify(_flow.meta.to_dict())
	_uid0 = ItemInstance._next_uid
	if _replay:
		_mute(true)
	seed(SEED)
	_rand0 = randi()
	seed(SEED)
	if not _replay:
		_host.tree_exited.connect(func(): finish(0))


func open_picker() -> void:
	_picker = P07TrialPickerWindow.open(_host, P07TrialPickerEntries.all(_flow.items), NARROW if _narrow else Vector2.ZERO)
	if _picker != null:
		_picker.on_end = func(how: String) -> void: _ends.append(how)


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
	var gap := 10 if _shot != "" else 3
	if _frames % gap == 1:
		if _i >= STEPS.size():
			_end()
			return true
		_do(STEPS[_i])
	elif _frames % gap == 2:
		_check(STEPS[_i])     # a frame later: scroll and focus have settled
		_snap = _shot != "" and STEPS[_i] in SHOTS
		if not _snap:
			_i += 1
	elif _snap and _frames % gap == 8:
		var path := "%s/p07_t06_%s_%s%s_%02d_%s.png" % [_shot, _lang, _tier, "_narrow" if _narrow else "", _i + 1, STEPS[_i]]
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


func _esc(target: Object) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.pressed = true
	target.call("_handle", ev)


func _cell(w: P07EarthDemoWindow, c: Vector2i) -> Vector2:
	return w.grid.global_position + (Vector2(c) + Vector2(0.5, 0.5)) * w.grid.cell_px


func _do(step: String) -> void:
	var id := P07TrialPickerEntries.EARTH_ID
	match step:
		"open", "reopen":
			_caller.pressed.emit()
		"pick":
			(_picker.row_keys[id] as Button).pressed.emit()
		"try_1", "try_2", "try_3":
			_st["before"] = _st.get("last", 0)
			(_picker.go_keys[id] as Button).pressed.emit()
			_trial = _picker.child as P07EarthDemoWindow
			_st["last"] = _trial.get_instance_id() if _trial != null else 0
			if step == "try_1":
				_st["again"] = _picker.go_to(id)
		"esc":
			_st["closed"] = _trial.core
			_esc(_trial)
		"move":
			var a := P07EarthDemo.guard_uid(_trial.current())
			_trial._begin(a, Vector2i.ZERO, [] as Array[int])
			_trial._hover(_cell(_trial, Vector2i(1, 2)))
			_trial._drop(_cell(_trial, Vector2i(1, 2)))
			_trial.goal_key.pressed.emit()
		"back":
			_st["closed"] = _trial.core
			PT.back_key(_trial).pressed.emit()
		"close_all":
			_st["closed"] = _trial.core
			_st["old_picker"] = _picker
			_trial.close_requested.emit()
		"leave":
			_esc(_picker)
	print("STEP %02d %s" % [_i + 1, step])


func _check(step: String) -> void:
	var id := P07TrialPickerEntries.EARTH_ID
	var p := _picker
	match step:
		"open":
			_expect("picker on show: one row (the two-shield goal), nothing unfolded, nothing opened, focus on the row",
				p != null and p.visible and p.listed == [id] and p.selected == "" and p.child == null and (p.row_keys[id] as Button).has_focus())
			if _narrow:
				_expect("narrow room: picker %d px wide ≤ 460" % p.size.x, p.size.x <= 460)
		"pick":
			_expect("select only unfolds the explanation (known conditions, \"Try it\"); nothing opened",
				p.selected == id and (p.row_more[id] as Control).visible and p.child == null and p.visible)
		"try_1":
			_expect("\"Try it\" opens the free two-shield trial (free only), the picker steps aside",
				_trial != null and _trial.visible and _trial.free_only and not p.visible)
			_expect("fresh draft: start layout, original rule, goal folded, its own \"Try a goal\" key there",
				P07EarthDemo.at_start(_trial.current()) and not _trial.core.shared and not _trial.goal_open and _trial.goal_key.visible)
			_expect("a second \"Try it\" returns the same trial (only one opens)", _st["again"] == _trial)
		"esc":
			var old: P07EarthDemo = _st["closed"]
			_expect("Esc: back on the picker, same row unfolded, the trial's sandbox released",
				p.visible and p.child == null and p.selected == id and (p.row_more[id] as Control).visible and old.is_closed() and _ends.is_empty())
			_expect("focus on that row's \"Try it\"", (p.go_keys[id] as Button).has_focus())
		"try_2":
			_expect("second time: a new trial, start layout again (nothing kept)", _trial.get_instance_id() != int(_st["before"]) and P07EarthDemo.at_start(_trial.current()) and not _trial.goal_open)
		"move":
			_expect("in the trial: shield A moved to (1,2), the goal opened (the trial's own question)",
				_trial.goal_open and _trial.current().board.get_item(P07EarthDemo.guard_uid(_trial.current())).origin == Vector2i(1, 2))
			_expect("nothing counted as a discovery", not _trial.core.discovered())
		"back":
			var old: P07EarthDemo = _st["closed"]
			_expect("Back: picker again on the same row, trial released, the picker did not end",
				p.visible and p.child == null and p.selected == id and old.is_closed() and _ends.is_empty())
		"try_3":
			_expect("third time: fresh again (goal folded, start layout)", _trial.get_instance_id() != int(_st["before"]) and not _trial.goal_open and P07EarthDemo.at_start(_trial.current()))
		"close_all":
			var old: P07EarthDemo = _st["closed"]
			var gone: Variant = _st["old_picker"]
			_expect("the trial's title-bar close ends the whole group once; the picker does not come back",
				_ends == [P07TrialPickerWindow.END_ALL] and (not is_instance_valid(gone) or (gone as Node).is_queued_for_deletion()) and old.is_closed())
			_expect("focus back on the page key that opened the picker", _caller.has_focus())
		"reopen":
			_expect("open again: a new picker, nothing unfolded (a fresh start)", not is_instance_valid(_st["old_picker"]) and p.visible and p.selected == "" and p.child == null)
		"leave":
			_expect("Esc on the picker: it goes (back), focus on the page key, nothing opened",
				_ends == [P07TrialPickerWindow.END_ALL, P07TrialPickerWindow.END_BACK] and _caller.has_focus())
