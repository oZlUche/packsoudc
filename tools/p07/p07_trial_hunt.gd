## P07-T01 hunt trial (nothing is saved, the real foe is never written):
##     godot --path . --script res://tools/p07/p07_trial_hunt.gd                    <- open the trial, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_hunt.gd -- --replay [--lang=zh|en]
##                                                                                  <- auto replay, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_hunt.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                                  <- same replay, one screenshot per step
##     godot --headless --path . --script res://tools/p07/p07_trial_hunt.gd -- --table
##                                                                                  <- every sample x choice x length (markdown)
## Samples: [P07TrialHunt] (three isolated ledgers with written hits, four real fights with the real hunt rule, items and
## battle rules, fixed seed). Text size: PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = every step matched. Replay also
## checks the item uid counter, the global random stream and every file under user:// (logs and caches left out) are
## untouched.
extends CliTool

const STEPS: Array[String] = ["start", "try", "fight_single", "hint_1", "hint_2", "pick_regen", "fight_met", "again", "swap_order",
	"fold", "unfold", "short", "undo", "bare", "bare_fight", "fade", "pierce", "armored", "reset", "back"]
const SEED := 20261216

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _w: P07TrialHuntWindow = null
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
	_w = P07TrialHuntWindow.open(_host)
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
		var path := "%s/p07_t01_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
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
	return P07TrialHuntWindow.tx(key)


func _press(keys: Dictionary, k: Variant) -> void:
	var b: Button = keys.get(k, null)
	if b != null and not b.disabled:
		b.pressed.emit()
	else:
		_expect("key %s on screen" % str(k), false)


func _fight() -> Dictionary:
	_w.fight_key.pressed.emit()
	var a := _w.result
	for side in ["original", "chosen"]:
		var r: Dictionary = a.get(side, {})
		print("   %s %s: %s | %s" % [side, str(r.get("plan", {})), _w.stage_cell(r, 1), _w.stage_cell(r, 2)])
	print("   met=%s gaps=%s" % [str(a.get("met", false)), str(a.get("gaps", []))])
	return a


func _do(step: String) -> void:
	var A := P07HuntSplit.ARMOR
	var R := P07HuntSplit.REGEN
	match step:
		"start":
			_expect("opens free: full armour, main = recommendation, no second, long, goal folded, nothing fought",
				[_w.sample, _w.primary, _w.secondary, _w.length, _w.goal_open, _w.result] == [P07TrialHunt.S_FULL, A, &"", P07TrialHunt.L_LONG, false, {}])
			_expect("shows armour now / max and recovery", _w.list_text().contains(_tx("f_armor") % ["100", "100"]) and _w.list_text().contains(_tx("f_regen") % "10"))
		"try":
			_w.try_key.pressed.emit()
			_expect("goal line opens, no result yet", _w.goal_open and _w.list_text().contains(_tx("goal")) and _says(_tx("e_none")))
		"fight_single":
			var a := _fight()
			_expect("main target alone: not met, gap = no second target", not a["met"] and _says(_tx("v_miss") % _tx("g_no_second")))
			_expect("original: armour −20", _says(_tx("sum_original") % (_tx("c_armor") % "20")))
		"hint_1":
			_w.hint_key.pressed.emit()
			_expect("hint 1: armour and recovery have room", _says(_tx("h_room_ok") % [_tx("t_armor"), _tx("f_armor") % ["100", "100"]]) and not _says(_tx("h_change_second")))
		"hint_2":
			_w.hint_key.pressed.emit()
			_expect("hint 2: what can change = the second target; no choice changed", _says(_tx("h_change_second")) and _w.secondary == &"" and _w.hint_key.disabled)
		"pick_regen":
			_press(_w.second_keys, R)
			_expect("picking clears the result and the hints", _w.result.is_empty() and _w.hint_level == 0)
		"fight_met":
			var a := _fight()
			_expect("armour then recovery: met, armour −10, recovery −1/s", a["met"] and _says(_tx("v_met") % ["10", "1"]))
			_expect("cost: armour 10 less than the original", _says(_tx("x_cost") % [_tx("t_armor"), "10"]))
			_once = JSON.stringify(a)
		"again":
			_w.again_key.pressed.emit()
			_expect("again: the same result", JSON.stringify(_w.result) == _once)
		"swap_order":
			_press(_w.primary_keys, R)
			var a := _fight()
			_expect("recovery then armour: met as well", a["met"] and _w.primary == R and _w.secondary == A)
		"fold":
			_w.try_key.pressed.emit()
			_expect("fold: result kept, no verdict", not _w.goal_open and not _w.result.is_empty() and not _says(_tx("v_met") % ["10", "1"]))
		"unfold":
			_w.try_key.pressed.emit()
			_expect("unfold: verdict back", _says(_tx("v_met") % ["10", "1"]))
		"short":
			_press(_w.length_keys, P07TrialHunt.L_SHORT)
			var a := _fight()
			_expect("short fight: stage 1 only, gap named", not a["met"] and _says(_tx("g_short")))
		"undo":
			_w.undo_key.pressed.emit()
			_expect("undo: long again, no result", _w.length == P07TrialHunt.L_LONG and _w.result.is_empty())
		"bare":
			_press(_w.sample_keys, P07TrialHunt.S_BARE)
			_expect("no armour left: 0/100, old result gone", _w.list_text().contains(_tx("f_armor") % ["0", "100"]) and _w.result.is_empty())
		"bare_fight":
			_press(_w.second_keys, R)
			var a := _fight()
			_w.hint_key.pressed.emit()
			_expect("eligible but nothing taken: not met, gap and hint say so", not a["met"] and _says(_tx("g_empty_armor")) and _says(_tx("h_room_empty") % [_tx("t_armor"), _tx("f_armor") % ["0", "100"]]))
		"fade":
			_press(_w.sample_keys, P07TrialHunt.S_FADE)
			_press(_w.second_keys, R)
			var a := _fight()
			_expect("second target gone: original increment, never both", not a["met"] and _says(_tx("g_second_gone")) and P07TrialHunt.lost(a["chosen"], R) == 0)
		"pierce":
			_press(_w.sample_keys, P07TrialHunt.S_PIERCE)
			_press(_w.second_keys, R)
			var a := _fight()
			_expect("real fight with a piercer: met, marked real", a["met"] and _says(_tx("tag_real")))
		"armored":
			_press(_w.sample_keys, P07TrialHunt.S_ARMORED)
			_press(_w.second_keys, R)
			var a := _fight()
			_expect("real fight with the axe: armour broken first, not met", not a["met"] and _says(_tx("g_empty_armor")))
		"reset":
			_w.reset_key.pressed.emit()
			_expect("reset: sample start, no undo, no result", _w.result.is_empty() and _w.history.is_empty() and _w.secondary == &"")
		"back":
			_w.back_key.pressed.emit()
			_expect("back: closed, no result, focus back to the opener", _w.is_closed() and _w.result.is_empty() and _opener.has_focus())


## Every sample with every choice of main and second target (none included) and both lengths
static func table() -> String:
	var lines: PackedStringArray = ["| 样本 | 账本 | 长度 | 主标 | 副标 | 第一档 | 第二档 | 护甲减 | 恢复减 | 达标 | 差距 |", "|---|---|---|---|---|---|---|---|---|---|---|"]
	for s in P07TrialHunt.SAMPLES:
		var ts := P07TrialHunt.targets(s)
		var mains: Array = ts.duplicate()
		if mains.is_empty():
			mains = [&""]
		for length in P07TrialHunt.LENGTHS:
			for m in mains:
				var seconds: Array = [&""]
				for o in ts:
					if o != m:
						seconds.append(o)
				for o in seconds:
					var a := P07TrialHunt.attempt(s, m, o, length)
					var r: Dictionary = a["chosen"]
					lines.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [s, "隔离" if a["isolated"] else "实战", length, String(r["plan"]["primary"]),
						String(r["plan"]["secondary"]), _st(P07TrialHunt.stage_of(r, 1)), _st(P07TrialHunt.stage_of(r, 2)),
						_n(P07TrialHunt.lost(r, P07TrialHunt.ARMOR)), _n(P07TrialHunt.lost(r, P07TrialHunt.REGEN)), "是" if a["met"] else "否", ",".join(PackedStringArray(a["gaps"]))])
	return "\n".join(lines)


static func _st(s: Dictionary) -> String:
	if s.is_empty():
		return "—"
	var stacks := StringName(String(s["target"])) in [P07TrialHunt.TEMPO, P07HuntSplit.EXPOSED]
	var a := str(int(s["from"])) if stacks else _n(int(s["from"]))
	var b := str(int(s["to"])) if stacks else _n(int(s["to"]))
	return "%.1fs %s %s %s→%s" % [StatMath.to_float(int(s["t"])), String(s["kind"]), String(s["target"]), a, b]


static func _n(fp: int) -> String:
	var v := StatMath.to_float(fp)
	return "%d" % roundi(v) if is_equal_approx(v, float(roundi(v))) else "%.1f" % v
