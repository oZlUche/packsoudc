## P07-T02 sun trial (nothing is saved, the real foe is never written):
##     godot --path . --script res://tools/p07/p07_trial_sun.gd                    <- open the trial, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_sun.gd -- --replay [--lang=zh|en]
##                                                                                  <- auto replay, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_sun.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                                  <- same replay, one screenshot per step
##     godot --headless --path . --script res://tools/p07/p07_trial_sun.gd -- --table
##                                                                                  <- every sample x pick x length (markdown)
## Samples: [P07TrialSun] (the L2-02 pair samples and one drained single, real fights with the sun god's real rule, items
## and battle rules, fixed seed). Text size: PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = every step matched. Replay also
## checks the item uid counter, the global random stream and every file under user:// (logs and caches left out) are
## untouched.
extends CliTool

const STEPS: Array[String] = ["start", "try", "fight_met", "again", "recv_a", "fold", "unfold", "day", "hint_1", "hint_2", "undo", "guard",
	"guard_hint", "guard_long", "drained", "reset", "back"]
const SEED := 20261216

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _w: P07TrialSunWindow = null
var _opened := false
var _host: Control = null
var _opener: Button = null
var _uid0 := 0
var _frames := 0
var _i := 0
var _bad := 0
var _rand0 := 0
var _files0 := {}
var _once := ""


static func user_files(dir := "user://") -> Dictionary:
	var out := {}
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		var path := dir.path_join(f)
		out[path] = FileAccess.get_md5(path)
	for sub in d.get_directories():
		if not sub in ["logs", "shader_cache", "vulkan", "objectdb_snapshots"] and not sub.begins_with("."):
			out.merge(user_files(dir.path_join(sub)))
	return out


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if opts.has("table"):
		print(table())
		finish(0)
		return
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
	_opener = Button.new()
	_opener.text = "opener"
	_host.add_child(_opener)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


func _open() -> void:
	_uid0 = ItemInstance._next_uid
	_files0 = user_files()
	if _replay:
		_mute(true)
	seed(SEED)
	_rand0 = randi()
	seed(SEED)
	_opener.grab_focus()
	_w = P07TrialSunWindow.open(_host)
	if not _replay:
		_w.tree_exited.connect(func(): finish(0))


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
		print("%02d %s" % [_i + 1, STEPS[_i]])
		_do(STEPS[_i])
		if _shot == "" or STEPS[_i] == "back":
			_i += 1
	elif _shot != "" and _frames % gap == 8 and _i < STEPS.size():
		var path := "%s/p07_t02_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_i += 1
	return false


func _end() -> void:
	_expect("item uid counter untouched", ItemInstance._next_uid == _uid0)
	_expect("global random stream untouched", randi() == _rand0)
	_expect("files under user:// untouched (%d before, nothing written or added)" % _files0.size(), user_files() == _files0)
	_mute(false)
	print("REPLAY %s · %d steps · %d mismatches" % ["OK" if _bad == 0 else "FAIL", STEPS.size(), _bad])
	finish(0 if _bad == 0 else 1)


func _expect(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("   %s %s" % ["ok " if ok else "BAD", what])


func _says(text: String) -> bool:
	return _w.report_text().contains(text)


func _tx(key: String) -> String:
	return P07TrialSunWindow.tx(key)


func _press(keys: Dictionary, k: Variant) -> void:
	var b: Button = keys.get(k, null)
	if b != null and not b.disabled:
		b.pressed.emit()
	else:
		_expect("key %s on screen" % str(k), false)


func _fight() -> Dictionary:
	_w.fight_key.pressed.emit()
	var a := _w.result
	print("   %s" % _w.split_line(a))
	for line in _w.pass_lines(a) + _w.take_lines(a):
		print("   " + line)
	print("   met=%s gaps=%s" % [str(a.get("met", false)), str(a.get("gaps", []))])
	return a


func _do(step: String) -> void:
	match step:
		"start":
			_expect("opens free: borrowed sample, the heavy weapon takes it, a day and a night, goal folded, nothing fought",
				[_w.sample, _w.recv, _w.length, _w.goal_open, _w.result] == [P07TrialSun.S_A1, "b", P07TrialSun.L_NIGHT, false, {}])
			_expect("shows the day / night boundaries and both weapons' strike times", _w.list_text().contains(_w.phase_line()) and _w.list_text().contains(_w.time_lines()[1]))
		"try":
			_w.try_key.pressed.emit()
			_expect("goal line opens, no result yet", _w.goal_open and _w.list_text().contains(_tx("goal")) and _says(_tx("e_none")))
		"fight_met":
			var a := _fight()
			_expect("46 / 80 -> 40 / 86: day lost 6, night added 6, net 0, met", a["met"] and _says(_tx("x_split") % ["6", "6", "0"]))
			_once = JSON.stringify(a)
		"again":
			_w.again_key.pressed.emit()
			_expect("again: the same result, nothing carried over", JSON.stringify(_w.result) == _once)
		"recv_a":
			_press(_w.recv_keys, "a")
			var a := _fight()
			_expect("the light blade takes it: the maul strikes first that night and leaves it; met", a["met"] and _says(_tx("x_pass") % ["7", _w.weapon_name("b")]))
		"fold":
			_w.try_key.pressed.emit()
			_expect("fold: result kept, no verdict", not _w.goal_open and not _w.result.is_empty() and not _says(_tx("v_met").split("%")[0]))
		"unfold":
			_w.try_key.pressed.emit()
			_expect("unfold: verdict back", _says(_tx("v_met").split("%")[0]))
		"day":
			_press(_w.length_keys, P07TrialSun.L_DAY)
			var a := _fight()
			_expect("5 s: ends before night, not met", not a["met"] and _says(_tx("g_no_night")))
		"hint_1":
			_w.hint_key.pressed.emit()
			_expect("hint 1: night falls at 6, the fight ended before", _says(_tx("h_night_at") % "6") and _says(_tx("h_ends_before") % "5") and not _says(_tx("h_change_length")))
		"hint_2":
			_w.hint_key.pressed.emit()
			_expect("hint 2: what can change = the length; the choice unchanged", _says(_tx("h_change_length")) and _w.length == P07TrialSun.L_DAY and _w.hint_key.disabled)
		"undo":
			_w.undo_key.pressed.emit()
			_expect("undo: a day and a night again, no result", _w.length == P07TrialSun.L_NIGHT and _w.result.is_empty())
		"guard":
			_press(_w.sample_keys, P07TrialSun.S_GUARD)
			var a := _fight()
			_expect("night block: received but all blocked, not met", not a["met"] and _says(_tx("g_blocked")) and _says(_tx("x_take_blocked")))
		"guard_hint":
			_w.hint_key.pressed.emit()
			_w.hint_key.pressed.emit()
			_expect("hint 2: the picked hit does not get through", _says(_tx("h_guard").split("%")[0]) and _says(_tx("h_change_receiver")))
		"guard_long":
			_press(_w.length_keys, P07TrialSun.L_LONG)
			var a := _fight()
			_expect("two nights: the second night gets through, met", a["met"])
		"drained":
			_press(_w.sample_keys, P07TrialSun.S_DRAINED)
			var a := _fight()
			_expect("out of stamina: never received, apart from blocked", not a["met"] and _says(_tx("g_not_taken")) and not _says(_tx("g_blocked")))
		"reset":
			_w.reset_key.pressed.emit()
			_expect("reset: sample start, no undo, no result", _w.result.is_empty() and _w.history.is_empty())
		"back":
			_w.back_key.pressed.emit()
			_expect("back: closed, no result, focus back to the opener", _w.is_closed() and _w.result.is_empty() and _opener.has_focus())


static func table() -> String:
	var lines: PackedStringArray = ["| 样本 | 长度 | 接收者 | 白昼让出 | 夜里取回 | 放过 | 白天少打 | 夜里实增 | 净差 | 达标 | 差距 |", "|---|---|---|---|---|---|---|---|---|---|---|"]
	for s in P07TrialSun.SAMPLES:
		for length in P07TrialSun.LENGTHS:
			for k in P07TrialSun.keys_of(s):
				var a := P07TrialSun.attempt(s, k, length)
				var d: Dictionary = a["day"]
				var n: Dictionary = a["night"]
				var day := "—" if d.is_empty() else "%.1fs %s %s→%s" % [StatMath.to_float(int(d["t"])), d["key"], _n(int(d["base"])), _n(int(d["carry"]))]
				var night := "—" if n.is_empty() else "%.1fs %s %s→%s" % [StatMath.to_float(int(n["t"])), n["key"], _n(int(n["base"])), _n(int(n["carry"]))]
				var passes := ",".join(PackedStringArray((a["passes"] as Array).map(func(p): return "%.1fs %s" % [StatMath.to_float(int(p["t"])), p["key"]])))
				lines.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [s, length, k, day, night, passes, _n(int(a["lost"])), _n(int(a["gained"])), _n(int(a["net"])),
					"是" if a["met"] else "否", ",".join(PackedStringArray(a["gaps"]))])
	return "\n".join(lines)


static func _n(fp: int) -> String:
	var v := StatMath.to_float(fp)
	return "%d" % roundi(v) if is_equal_approx(v, float(roundi(v))) else "%.1f" % v
