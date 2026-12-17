## P07-T04 nature trial (nothing is saved, the real foe is never written):
##     godot --path . --script res://tools/p07/p07_trial_nature.gd                    <- open the trial, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_nature.gd -- --replay [--lang=zh|en]
##                                                                                  <- auto replay, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_nature.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                                  <- same replay, one screenshot per step
##     godot --headless --path . --script res://tools/p07/p07_trial_nature.gd -- --table
##                                                                                  <- every heal x foe x keep / graft (markdown)
## Samples: [P07TrialNature] (the L2-05 scenes, real fights with the nature god's real rule, real healing and battle
## rules, fixed seed). Text size: PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = every step matched. Replay also
## checks the item uid counter, the global random stream and every file under user:// (logs and caches left out) are
## untouched.
extends CliTool

const STEPS: Array[String] = ["start", "try", "fight_met", "again", "five", "fold", "unfold", "guard", "harvest", "immune", "hint_1", "hint_2",
	"undo", "keep", "one", "full", "twice", "regen", "reset", "back"]
const SEED := 20261216

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _w: P07TrialNatureWindow = null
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
	_w = P07TrialNatureWindow.open(_host)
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
		var path := "%s/p07_t04_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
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
	return P07TrialNatureWindow.tx(key)


func _press(keys: Dictionary, k: Variant) -> void:
	var b: Button = keys.get(k, null)
	if b != null and not b.disabled:
		b.pressed.emit()
	else:
		_expect("key %s on screen" % str(k), false)


func _fight() -> Dictionary:
	_w.fight_key.pressed.emit()
	var a := _w.result
	for r in a["rows"]:
		print("   " + " | ".join(PackedStringArray(_w.row_cells(r))))
	if _w.four_line(a) != "":
		print("   " + _w.four_line(a))
	for line in _w.compare_lines(a):
		print("   " + line)
	print("   met=%s gaps=%s" % [str(a.get("met", false)), str(a.get("gaps", []))])
	return a


func _g(a: Dictionary) -> Array:
	var g: Dictionary = a.get("grafted", {})
	return [] if g.is_empty() else [int(g["n"]), int(g["keep"]), int(g["move"]), int(g["landed"])]


func _do(step: String) -> void:
	var T := P07TrialNature
	match step:
		"start":
			_expect("opens free: a draught of 10, a plain foe, graft, goal folded, nothing fought",
				[_w.heal, _w.foe, _w.graft, _w.goal_open, _w.result] == [T.H_TEN, T.F_PLAIN, true, false, {}])
			_expect("shows the heal and the foe's blows", _w.list_text().contains(_w.heal_lines()[0]) and _w.list_text().contains(_w.foe_line()))
		"try":
			_w.try_key.pressed.emit()
			_expect("goal line opens, no result yet", _w.goal_open and _w.list_text().contains(_tx("goal") % [P07TrialNatureWindow.renewal(), P07TrialNatureWindow.wither()]) and _says(_tx("e_none")))
		"fight_met":
			var a := _fight()
			_expect("restored 10 · 10 stacks · keep 5 · send 5 · the foe took 5; met", a["met"] and _g(a) == [10, 5, 5, 5] and _says(_w.four_line(a)))
			_once = JSON.stringify(a["rows"])
		"again":
			_w.again_key.pressed.emit()
			_expect("again: the same result", JSON.stringify(_w.result["rows"]) == _once)
		"five":
			_press(_w.heal_keys, T.H_FIVE)
			var a := _fight()
			_expect("5 stacks: keep 3, send 2, the foe took 2; met", a["met"] and _g(a) == [5, 3, 2, 2])
		"fold":
			_w.try_key.pressed.emit()
			_expect("fold: result kept, no verdict", not _w.goal_open and not _w.result.is_empty() and not _says(_tx("v_met").split("%")[0]))
		"unfold":
			_w.try_key.pressed.emit()
			_expect("unfold: verdict back", _says(_tx("v_met").split("%")[0]))
		"guard":
			_press(_w.foe_keys, T.F_GUARD)
			var a := _fight()
			_expect("guard on both paths: 5 into 2.5 as is, 3 into 1.5 grafted; still met", a["met"] and _says(_tx("x_cmp_guard") % [P07TrialNatureWindow.card("guard"), "10", "5", "2.5", "3", "1.5"]))
		"harvest":
			_press(_w.foe_keys, T.F_HARVEST)
			var a := _fight()
			_expect("reaping 50 as is, 51 grafted; met", a["met"] and _says(_tx("x_cmp_harvest") % [P07TrialNatureWindow.card("reap"), "10", "50", "51"]))
		"immune":
			_press(_w.foe_keys, T.F_IMMUNE)
			var a := _fight()
			_expect("immune: sent 2, the foe took 0; not met", not a["met"] and _g(a) == [5, 3, 2, 0] and _says(_tx("g_not_taken")))
		"hint_1":
			_w.hint_key.pressed.emit()
			_expect("hint 1: the heal at 1 s restored 5, 5 stacks, the first with two", _says(_tx("h_heal_row") % ["1", "5", "5", _tx("h_enough")]) and not _says(_tx("h_change_foe")))
		"hint_2":
			_w.hint_key.pressed.emit()
			_expect("hint 2: sent 2, took 0, the foe takes none, the foe can change; the choice unchanged", _says(_tx("h_landed") % ["2", "0"]) and _says(_tx("h_change_foe"))
				and _w.foe == T.F_IMMUNE and _w.hint_key.disabled)
		"undo":
			_w.undo_key.pressed.emit()
			_expect("undo: the reaping foe again, no result", _w.foe == T.F_HARVEST and _w.result.is_empty())
		"keep":
			_press(_w.choice_keys, false)
			var a := _fight()
			_expect("keep: the original path, not met", not a["met"] and _says(_tx("g_kept")) and a["chosen"]["sig"] == a["base"]["sig"])
		"one":
			_press(_w.heal_keys, T.H_ONE)
			var a := _fight()
			_expect("restored 1: one stack, the chance is kept; not met", not a["met"] and _says(_tx("g_one_stack")) and _g(a) == [])
		"full":
			_press(_w.heal_keys, T.H_FULL)
			var a := _fight()
			_expect("at full: restored 0, the rated 10 is no stack", not a["met"] and _says(_tx("x_no_real") % P07TrialNatureWindow.renewal()) and _says(_tx("g_full")))
		"twice":
			_press(_w.heal_keys, T.H_TWICE)
			var a := _fight()
			_expect("two draughts: the second keeps all 10, not grafted again; met", a["met"] and int(a["rows"][1]["move"]) == 0 and int(a["rows"][1]["n"]) == 10)
		"regen":
			_press(_w.heal_keys, T.H_REGEN)
			var a := _fight()
			_expect("regeneration: the 1.5 s beat restored 7.5, 7 stacks, keep 4 send 3; met", a["met"] and _g(a) == [7, 4, 3, 3])
		"reset":
			_w.reset_key.pressed.emit()
			_expect("reset: the heal's start, no undo, no result", _w.result.is_empty() and _w.history.is_empty() and _w.foe == T.F_PLAIN and _w.graft)
		"back":
			_w.back_key.pressed.emit()
			_expect("back: closed, no result, focus back to the opener", _w.is_closed() and _w.result.is_empty() and _opener.has_focus())


static func table() -> String:
	var lines: PackedStringArray = ["| 治疗 | 对手 | 做法 | 逐笔 实回：原样新生 → 所选新生（转出 · 实收） | 护佑 原样 / 所选 | 收割 原样 / 所选 | 对手枯萎 原样 / 所选 | 结束 原样 / 所选 | 达标 | 差距 |", "|---|---|---|---|---|---|---|---|---|---|"]
	for h in P07TrialNature.HEALS:
		for f in P07TrialNature.TRAITS:
			for g in [false, true]:
				var a := P07TrialNature.attempt(h, f, g)
				var rows: PackedStringArray = []
				for x in a["rows"]:
					rows.append("%ss %s：%d→%d%s" % [_n(int(x["t"])), _n(int(x["heal"])), int(x["base_n"]), int(x["n"]), "" if int(x["move"]) == 0 else "（%d · %d）" % [int(x["move"]), int(x["landed"])]])
				var gd := "—"
				if not (a["guard"]["base"] as Array).is_empty():
					var gb: Array = a["guard"]["base"][0]
					var gc: Array = a["guard"]["chosen"][0]
					gd = "%d→%s / %d→%s" % [int(gb[1]), _n(int(gb[2])), int(gc[1]), _n(int(gc[2]))]
				var hv := "—"
				if not (a["harvest"]["base"] as Array).is_empty():
					hv = "%d / %d" % [int(a["harvest"]["base"][1]), int(a["harvest"]["chosen"][1])]
				lines.append("| %s | %s | %s | %s | %s | %s | %d / %d | %ss / %ss | %s | %s |" % [h, f, "接枝" if g else "保留", "—" if rows.is_empty() else "<br>".join(rows), gd, hv,
					int(a["wither"][0]), int(a["wither"][1]), _n(int(a["end"][0])), _n(int(a["end"][1])), "是" if a["met"] else "否", ",".join(PackedStringArray(a["gaps"]))])
	return "\n".join(lines)


static func _n(fp: int) -> String:
	var v := StatMath.to_float(fp)
	return "%d" % roundi(v) if is_equal_approx(v, float(roundi(v))) else "%.1f" % v
