## P07-T03 brute trial (nothing is saved, the real foe is never written):
##     godot --path . --script res://tools/p07/p07_trial_brute.gd                    <- open the trial, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_brute.gd -- --replay [--lang=zh|en]
##                                                                                  <- auto replay, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_brute.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                                  <- same replay, one screenshot per step
##     godot --headless --path . --script res://tools/p07/p07_trial_brute.gd -- --table
##                                                                                  <- every sample x rhythm x length x hold (markdown)
## Samples: [P07TrialBrute] (the L2-04 samples, real fights with the brute god's real rage rule and battle rules, fixed
## seed). Text size: PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = every step matched. Replay also
## checks the item uid counter, the global random stream and every file under user:// (logs and caches left out) are
## untouched.
extends CliTool

const STEPS: Array[String] = ["start", "try", "fight_met", "again", "slow", "fold", "unfold", "early", "hint_1", "hint_2", "undo", "keep",
	"keep_hint", "odd", "quick", "bare", "block_slow", "reset", "back"]
const SEED := 20261216

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _w: P07TrialBruteWindow = null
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
	_w = P07TrialBruteWindow.open(_host)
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
		var path := "%s/p07_t03_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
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
	return P07TrialBruteWindow.tx(key)


func _press(keys: Dictionary, k: Variant) -> void:
	var b: Button = keys.get(k, null)
	if b != null and not b.disabled:
		b.pressed.emit()
	else:
		_expect("key %s on screen" % str(k), false)


static func _col(a: Dictionary, key: String) -> Array:
	return (a["rows"] as Array).map(func(r: Dictionary) -> int: return int(r[key]))


func _fight() -> Dictionary:
	_w.fight_key.pressed.emit()
	var a := _w.result
	print("   " + _w.split_line(a))
	for r in a["rows"]:
		print("   " + " | ".join(PackedStringArray(_w.row_cells(r))).replace("\n", " "))
	print("   %s" % _w.sum_line(a))
	print("   met=%s gaps=%s" % [str(a.get("met", false)), str(a.get("gaps", []))])
	return a


func _do(step: String) -> void:
	match step:
		"start":
			_expect("opens free: 8 stacks, a 2 s weapon, the full fight, rage held, goal folded, nothing fought",
				[_w.sample, _w.rhythm, _w.length, _w.held, _w.goal_open, _w.result] == [P07TrialBrute.S_FAST, P07TrialBrute.R_FAST, P07TrialBrute.L_FULL, true, false, {}])
			_expect("shows the rage's numbers and when you strike", _w.list_text().contains(_w.rage_line()) and _w.list_text().contains(_tx("f_times") % _w._sep().join(PackedStringArray(["2", "4", "6", "8"]))))
		"try":
			_w.try_key.pressed.emit()
			_expect("goal line opens, no result yet", _w.goal_open and _w.list_text().contains(_tx("goal")) and _says(_tx("e_none")))
		"fight_met":
			var a := _fight()
			_expect("2, 4, 6 s: 8, 8, 0 against 4, 8, 4; met at 6 s", a["met"] and _col(a, "base_stacks").slice(0, 3) == [8, 8, 0] and _col(a, "stacks").slice(0, 3) == [4, 8, 4]
				and _says(_tx("v_met").split("%")[0] + "6"))
			_expect("the early cost and the late gain are marked", _says(_tx("p_early").strip_edges()) and _says(_tx("p_late").strip_edges()))
			_once = JSON.stringify(a["rows"])
		"again":
			_w.again_key.pressed.emit()
			_expect("again: the same result", JSON.stringify(_w.result["rows"]) == _once)
		"slow":
			_press(_w.rhythm_keys, P07TrialBrute.R_SLOW)
			var a := _fight()
			_expect("slow hand: the 5.2 s hit has 0 against 4 stacks; met", a["met"] and int(a["found"]["t"]) == StatMath.from_float(5.2))
		"fold":
			_w.try_key.pressed.emit()
			_expect("fold: result kept, no verdict", not _w.goal_open and not _w.result.is_empty() and not _says(_tx("v_met").split("%")[0]))
		"unfold":
			_w.try_key.pressed.emit()
			_expect("unfold: verdict back", _says(_tx("v_met").split("%")[0]))
		"early":
			_press(_w.length_keys, P07TrialBrute.L_EARLY)
			var a := _fight()
			_expect("4.5 s: no late hit, the early cost still shown; not met", not a["met"] and _says(_tx("g_ended")) and int(a["cost"]) > 0 and not ("late" in (a["rows"] as Array).map(func(r): return r["phase"])))
		"hint_1":
			_w.hint_key.pressed.emit()
			_expect("hint 1: the 8 stacks fade at 5 s, the fight ended first", _says(_tx("h_ends_before").split("%")[0]) and not _says(_tx("h_change_length")))
		"hint_2":
			_w.hint_key.pressed.emit()
			_expect("hint 2: per-stack damage, the length can change; the choice unchanged", _says(_tx("h_per_stack") % "0.5") and _says(_tx("h_change_length"))
				and _w.length == P07TrialBrute.L_EARLY and _w.hint_key.disabled)
		"undo":
			_w.undo_key.pressed.emit()
			_expect("undo: the full fight again, no result", _w.length == P07TrialBrute.L_FULL and _w.result.is_empty())
		"keep":
			_press(_w.hold_keys, false)
			var a := _fight()
			_expect("keep as is: the original path, not met", not a["met"] and _says(_tx("g_not_held")) and a["chosen"]["sig"] == a["base"]["sig"])
		"keep_hint":
			_w.hint_key.pressed.emit()
			_expect("hint 1: the hit that loses its rage on the original path is at 5.2 s", _says(_tx("h_late_hit") % ["5.2", "7"]))
		"odd":
			_press(_w.sample_keys, P07TrialBrute.S_ODD)
			var a := _fight()
			_expect("5 stacks: 3 now, 2 held; met", a["met"] and _says(_tx("c_wait") % "2") and int(a["batch"]["later"]) == 2)
		"quick":
			_press(_w.rhythm_keys, P07TrialBrute.R_QUICK)
			var a := _fight()
			_expect("1 s: hits on the 3 / 5 / 7 s beats use the stacks from before them", _col(a, "stacks") == [0, 3, 3, 5, 5, 2, 2, 0] and a["met"])
		"bare":
			_press(_w.sample_keys, P07TrialBrute.S_BARE)
			var a := _fight()
			_expect("no per-stack card: only the stacks move", not a["met"] and _says(_tx("g_no_source")) and _col(a, "change") == [0, 0, 0, 0]
				and _says((_tx("p_stacks") % "-4").strip_edges()))
		"block_slow":
			_press(_w.sample_keys, P07TrialBrute.S_BLOCK)
			_press(_w.rhythm_keys, P07TrialBrute.R_SLOW)
			var a := _fight()
			_expect("gain at 1.4 s, slow hand: no hit between 5.4 and 7.4 s", not a["met"] and _says(_tx("g_no_late")))
		"reset":
			_w.reset_key.pressed.emit()
			_expect("reset: sample start, no undo, no result", _w.result.is_empty() and _w.history.is_empty() and _w.rhythm == P07TrialBrute.R_FAST)
		"back":
			_w.back_key.pressed.emit()
			_expect("back: closed, no result, focus back to the opener", _w.is_closed() and _w.result.is_empty() and _opener.has_focus())


static func table() -> String:
	var lines: PackedStringArray = ["| 样本 | 节奏 | 时长 | 压怒 | 逐击 原样层/掉 → 所选层/掉（阶段） | 早段代价 | 晚击受益 | 净差 | 达标 | 差距 |", "|---|---|---|---|---|---|---|---|---|---|"]
	for s in P07TrialBrute.SAMPLES:
		for r in P07TrialBrute.RHYTHMS:
			for l in P07TrialBrute.LENGTHS:
				for h in [false, true]:
					var a := P07TrialBrute.attempt(s, r, l, h)
					var hits: PackedStringArray = []
					for x in a["rows"]:
						hits.append("%ss %d/%s→%d/%s%s" % [_n(int(x["t"])), int(x["base_stacks"]), _n(int(x["base_amount"])), int(x["stacks"]), _n(int(x["amount"])),
							"" if String(x["phase"]) == "" else "（%s）" % ("早" if String(x["phase"]) == "early" else "晚")])
					lines.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [s, r, l, "是" if h else "否", "<br>".join(hits), _n(int(a["cost"])), _n(int(a["got"])),
						_n(int(a["net"])), "是" if a["met"] else "否", ",".join(PackedStringArray(a["gaps"]))])
	return "\n".join(lines)


static func _n(fp: int) -> String:
	var v := StatMath.to_float(fp)
	return "%d" % roundi(v) if is_equal_approx(v, float(roundi(v))) else "%.1f" % v
