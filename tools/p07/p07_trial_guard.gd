## P07-T09 trial "leave one shield place free and still hold" (nothing is saved, no real run is touched):
##     godot --path . --script res://tools/p07/p07_trial_guard.gd                      <- open the trial window, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_guard.gd -- --replay [--lang=zh|en]
##                                                                                     <- auto replay, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_guard.gd -- --replay --shot=<dir> [--lang=zh|en] [--size=1280x1000]
##                                                                                     <- same replay, one screenshot per step; --size sets the
##                                                                                        main window (default 1600x900; 1280x1000 = narrow)
##     godot --headless --path . --script res://tools/p07/p07_trial_guard.gd -- --table
##                                                                                     <- the comparison tables (markdown) on stdout
## Every row is a choice of what the three constructed places hold, judged by [P07TrialGuard.look] on L2-19's
## [P07MarcusGuard] with the real block of each shield definition. Text size: PACKSDC_TEXT_SIZE=small|medium|large.
## Exit 0 = every step matched (the table: every A1 row came out as the card says). Replay also checks the item uid
## counter, the global random stream and every file under user:// (logs and caches left out) are untouched, and that
## the window gives the opener its focus back.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_guard.gd")
const G := preload("res://core/run/faith/p07_marcus_guard.gd")
const W := preload("res://ui/game/p07_trial_guard_window.gd")
const STEPS: Array[String] = ["start", "try", "confirm_full", "hint1", "hint2", "take_kite", "confirm_kite", "undo", "take_round2",
	"confirm_round2", "put_back", "swap23", "take_place2", "other_ch", "back_marcus", "tied", "tied_take", "tied_hint", "other10",
	"three_again", "edge", "edge_off", "edge_restore", "edge_bare", "fold", "reset", "close_window"]
const SEED := 20261217
const KITE := T.UID0 + 1
const R2 := T.UID0 + 2
const R3 := T.UID0 + 3

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _size := Vector2i(1600, 900)
var _replay := false
var _w: P07TrialGuardWindow = null
var _gone := false
var _opened := false
var _host: Control = null
var _opener: Button = null
var _uid0 := 0
var _frames := 0
var _i := 0
var _bad := 0
var _rand0 := 0
var _files0 := {}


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
		var bad := 0
		for row in T.A1:
			var r := T.look(T.state_of(row))
			if int(r["guard"]["group"]) != StatMath.from_float(float(row[3])) or bool(r["met"]) != bool(row[4]):
				bad += 1
				print("A1 MISMATCH ", row, " → ", T.sig(r))
		print(table())
		print("TABLE %s · A1 %d rows · %d mismatches" % ["OK" if bad == 0 else "FAIL", T.A1.size(), bad])
		finish(0 if bad == 0 else 1)
		return
	_shot = String(opts.get("shot", ""))
	_replay = opts.has("replay") or _shot != ""
	_lang = String(opts.get("lang", "zh"))
	UiText.lang = _lang
	var wh := String(opts.get("size", "")).split("x")
	if wh.size() == 2 and wh[0].is_valid_int() and wh[1].is_valid_int():
		_size = Vector2i(int(wh[0]), int(wh[1]))
	var tier := OS.get_environment("PACKSDC_TEXT_SIZE")
	if tier != "":
		_tier = tier
		UiTheme.pinned_text_size = StringName(tier)
		UiTheme.set_text_size(StringName(tier))
	UiTheme.install()
	root.size = _size
	if _size != Vector2i(1600, 900):
		_tier += "_%dx%d" % [_size.x, _size.y]
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_host)
	_opener = Button.new()
	_opener.text = "P07-T09"
	_opener.focus_mode = Control.FOCUS_ALL
	_host.add_child(_opener)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


func _open() -> void:
	root.size = _size
	_uid0 = ItemInstance._next_uid
	_files0 = user_files()
	if _replay:
		_mute(true)
	seed(SEED)
	_rand0 = randi()
	seed(SEED)
	_opener.grab_focus()
	_w = P07TrialGuardWindow.open(_host)
	_w.tree_exited.connect(func(): _gone = true)
	if not _replay:
		_w.tree_exited.connect(func(): finish(0))


## Click sounds off / back on (they draw from the global random stream)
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
		if _shot == "" or STEPS[_i] == "close_window":
			_i += 1
	elif _shot != "" and _frames % gap == 8 and _i < STEPS.size():
		var path := "%s/p07_t09_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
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


func _press(b: Button) -> void:
	if b != null and is_instance_valid(b) and not b.disabled:
		b.pressed.emit()
	else:
		_expect("key %s on screen and enabled" % (b.text if b != null and is_instance_valid(b) else "?"), false)


func _p(points: float) -> int:
	return StatMath.from_float(points)


func _n(uid: int) -> String:
	return _w.shield(uid)


## Not confirmed, no hint shown
func _clean() -> bool:
	return _w.result.is_empty() and _w.hint_level == 0 and _w.hint_lines().is_empty() and _w.report_text().contains(W.tx("e_confirm")) \
		and _w.hint_key.disabled


func _says(text: String) -> bool:
	return _w.report_text().contains(text)


func _print_right() -> void:
	for line in _w.report_text().split("\n"):
		print("     ", line)


func _confirm() -> Dictionary:
	_press(_w.confirm_key)
	_print_right()
	return _w.result


func _hint() -> void:
	_press(_w.hint_key)
	for line in _w.hint_lines():
		print("     ", line)


func _do(step: String) -> void:
	print("STEP %d/%d %s" % [_i + 1, STEPS.size(), step])
	match step:
		"start":
			_expect("opens on the first sample: kite 1, round 2, round 3 on the three places; Marcus; marked as practice; goal folded; nothing confirmed",
				_w.title == W.tx("title") and _w._badge.text == W.tx("badge") and _w.state["places"] == [KITE, R2, R3]
				and String(_w.state["ch"]) == T.MARCUS and not _w.goal_open and _clean())
			_expect("the candidates with their real block; the places are not cells; three samples",
				_w.list_text().contains(W.tx("f_cand") % [_n(KITE), "9"]) and _w.list_text().contains(W.tx("f_cand") % [_n(R3), "5"])
				and _w.list_text().contains(W.tx("f_places")) and _w.sample_keys.size() == 3)
			_expect("live: kite 1 main in full 9, the rounds second 5 × 40% → 2; group 9 + (5 + 5) × 40% = 13; the group wins",
				_w.table_rows()[0] == [W.tx("c_place") % 1, "%s · 9" % _n(KITE), W.tx("r_main"), "9"]
				and _w.table_rows()[1] == [W.tx("c_place") % 2, "%s · 5" % _n(R2), W.tx("r_second"), W.tx("x_part") % ["5", "2"]]
				and _says(W.tx("l_group") % ["9", "5 + 5".replace(" + ", W.tx("x_plus")), "13"]) and _says(W.tx("l_win_group") % ["13", _n(KITE)])
				and _says(W.tx("l_plain") % "9"))
			_expect("undo and hint off; focus on [Confirm]", _w.undo_key.disabled and _w.hint_key.disabled and _w.gui_get_focus_owner() == _w.confirm_key)
			var box := Rect2i(_w.position, _w.size)
			var seen := root.get_visible_rect()
			_expect("main window %s, seen as %s; the window (%s) sits inside what is seen" % [root.size, seen.size, box],
				root.size == _size and seen.encloses(Rect2(box)))
		"try":
			_press(_w.try_key)
			_expect("the goal line opens; the choice stays; nothing confirmed", _w.goal_open and _w.list_text().contains(W.tx("goal") % "11")
				and _w.try_key.text == W.tx("k_fold") and _clean())
		"confirm_full":
			var r := _confirm()
			_expect("all three on: not yet, all places taken; against the start nothing changed", not bool(r["look"]["met"])
				and _w.verdict_line() == W.tx("v_miss") % W.tx("gap_no_room") and _says(W.tx("c_group") % ["13", "13"])
				and _says(W.tx("c_main_same") % _n(KITE)) and _says(W.tx("c_freed_none")) and _says(W.tx("c_same")) and not _w.hint_key.disabled)
		"hint1":
			_hint()
			_expect("hint 1: a free place is missing; the choice unchanged", _w.hint_lines().size() == 1
				and _w.hint_lines()[0].contains(W.tx("h_room")) and _w.state["places"] == [KITE, R2, R3])
		"hint2":
			_hint()
			var lines := _w.hint_lines()
			_expect("hint 2: the highest in full (kite 1, 9); the others added up then 40% (5 + 5 = 10 → 4); no more hints",
				lines.size() == 3 and lines[1].contains(W.tx("h_main") % [_n(KITE), "9"])
				and lines[2].contains(W.tx("h_seconds") % ["5" + W.tx("x_plus") + "5", "10", "4"]) and _w.hint_key.disabled)
		"take_kite":
			_press(_w.take_keys[0])
			_expect("the kite off: place 1 empty, round 2 the main shield, 5 + (5) × 40% = 7; result and hints gone; undo on",
				_w.state["places"] == [0, R2, R3] and _w.table_rows()[1][2] == W.tx("r_main") and _says(W.tx("l_group") % ["5", "5", "7"])
				and _clean() and not _w.undo_key.disabled and _w.put_keys.has(KITE))
		"confirm_kite":
			var r := _confirm()
			_expect("not yet: the group below 11; the main shield changed, the kite (main, 9) taken off, 6 given up",
				not bool(r["look"]["met"]) and _w.verdict_line() == W.tx("v_miss") % (W.tx("gap_low") % "11")
				and _says(W.tx("c_main") % [_n(KITE), _n(R2)]) and _says(W.tx("c_removed") % [_n(KITE), W.tx("w_main"), "9"])
				and _says(W.tx("c_freed") % (W.tx("v_place") % 1)) and _says(W.tx("c_lost") % "6"))
		"undo":
			_press(_w.undo_key)
			_expect("undo: all three back, nothing confirmed", _w.state["places"] == [KITE, R2, R3] and _clean() and _w.undo_key.disabled)
		"take_round2":
			_press(_w.take_keys[1])
			_expect("round 2 off: place 2 empty, the group 9 + (5) × 40% = 11", _w.state["places"] == [KITE, 0, R3]
				and _says(W.tx("l_group") % ["9", "5", "11"]) and _clean())
		"confirm_round2":
			var r := _confirm()
			_expect("done: place 2 free, the group gives 11 and wins; main unchanged; round 2 (second, 2) taken off; 2 given up",
				bool(r["look"]["met"]) and _w.verdict_line() == W.tx("v_met") % [W.tx("v_place") % 2, "11", "11"]
				and _says(W.tx("c_main_same") % _n(KITE)) and _says(W.tx("c_removed") % [_n(R2), W.tx("w_second"), "2"]) and _says(W.tx("c_lost") % "2")
				and _w.hint_key.disabled)
		"put_back":
			_press(_w.put_keys[R2])
			_expect("round 2 back on the free place: as at the start", _w.state["places"] == [KITE, R2, R3] and _clean())
		"swap23":
			_press(_w.swap_keys["12"])
			_expect("places 2 and 3 swapped: each shows its own shield (round 3 on place 2); same values", _w.state["places"] == [KITE, R3, R2]
				and _w.list_text().contains(W.tx("p_row") % [2, W.tx("p_shield") % [_n(R3), "5"]]) and _says(W.tx("l_group") % ["9", "5" + W.tx("x_plus") + "5", "13"]))
		"take_place2":
			_press(_w.take_keys[1])
			var r := _confirm()
			_expect("round 3 off place 2: done too; against the start by identity: round 3 taken off, round 2 moved 2 → 3",
				bool(r["look"]["met"]) and _says(W.tx("c_removed") % [_n(R3), W.tx("w_second"), "2"]) and _says(W.tx("c_moved") % [_n(R2), 2, 3]))
		"other_ch":
			_press(_w.ch_keys[T.OTHER_CH])
			_expect("another character: the usual rule, 9; the seconds not counted; the Marcus line says 11; result gone",
				_says(W.tx("l_group_plain") % "9") and _w.table_rows()[2][2] == W.tx("r_second_off") and _says(W.tx("l_marcus") % "11") and _clean())
			var r := _confirm()
			_expect("another character is a comparison outside the goal: 9 by the usual rule, no hint to keep trying",
				not bool(r["look"]["met"]) and _w.verdict_line() == W.tx("v_other") % "9" and _w.hint_key.disabled)
		"back_marcus":
			_press(_w.ch_keys[T.MARCUS])
			_expect("Marcus again: 11", _says(W.tx("l_group") % ["9", "5", "11"]) and String(_w.state["ch"]) == T.MARCUS)
		"tied":
			_press(_w.sample_keys[T.S_TIED])
			_expect("the contrast sample: said it is a contrast and may have no answer; all three on; the temporary block 11 came first",
				_w.list_text().contains(W.tx("n_tied")) and _w.state["places"] == [KITE, R2, R3] and _w.list_text().contains(W.tx("g_other") % "11")
				and _says(W.tx("l_other") % [W.tx("o_made") % G.text(G.SRC_TEMP, _lang), "11"]) and _says(W.tx("l_win_group") % ["13", _n(KITE)]) and _clean())
		"tied_take":
			_press(_w.take_keys[1])
			var r := _confirm()
			_expect("a place free: the group 11 equals the temporary 11, which keeps the block; not yet: the block comes from another source",
				not bool(r["look"]["met"]) and _says(W.tx("l_win_tie") % [W.tx("o_made") % G.text(G.SRC_TEMP, _lang), "11"])
				and _w.verdict_line() == W.tx("v_miss") % W.tx("gap_other_wins"))
		"tied_hint":
			_hint()
			_hint()
			var lines := _w.hint_lines()
			_expect("hints: the winning source 11 against the group 11; the tie goes to the layer that was there",
				lines.size() == 4 and lines[0].contains(W.tx("h_source") % [W.tx("o_made") % G.text(G.SRC_TEMP, _lang), "11", "11"]) and lines[3].contains(W.tx("h_tie") % ["11", "11"]))
		"other10":
			_press(_w.less_key)
			var r := _confirm()
			_expect("the temporary block 10: the same choice holds again", bool(r["look"]["met"]) and _w.list_text().contains(W.tx("g_other") % "10")
				and _says(W.tx("l_win_group") % ["11", _n(KITE)]))
		"three_again":
			_press(_w.sample_keys[T.S_THREE])
			_expect("back to the first sample at any time: its start, no independent source", _w.state["places"] == [KITE, R2, R3]
				and int(_w.state["other"]) == 0 and _says(W.tx("l_other_none")) and _clean())
		"edge":
			_press(_w.sample_keys[T.S_EDGE])
			_expect("the non-shield layer: the chain mail in the studded satchel, block 2, not a shield: another source, outside the group",
				_w.list_text().contains(W.tx("n_edge") % [Names.of(T.def_of(T.PIECE)), Names.of(T.def_of(T.PIECE_BAG)), "2"])
				and _says(W.tx("l_other") % [_w.source_name(_w.live()["guard"]), "2"]) and _says(W.tx("l_win_group") % ["13", _n(KITE)]))
		"edge_off":
			_press(_w.off_keys[0])
			_expect("the kite stops working: still on place 1 (not working); not in the group; round 2 main, 7",
				_w.list_text().contains(W.tx("p_row") % [1, W.tx("p_shield") % [_n(KITE), "9"] + W.tx("p_off")])
				and _w.table_rows()[0][2] == W.tx("r_dropped") % G.text(G.DROP_INACTIVE, _lang) and _says(W.tx("l_group") % ["5", "5", "7"])
				and _w.off_keys[0].text == W.tx("k_on"))
			var r := _confirm()
			_hint()
			_hint()
			_expect("not yet: all places taken (the one not working still takes its place), below 11; hint 2 says it",
				not bool(r["look"]["met"]) and (r["look"]["gaps"] as Array) == [T.G_NO_ROOM, T.G_LOW]
				and _w.hint_lines()[0].contains(W.tx("h_room_off")) and _w.hint_lines()[-1].contains(W.tx("h_off_place") % _n(KITE))
				and _says(W.tx("c_stopped") % [_n(KITE), 1, W.tx("w_main"), "9"]) and _says(W.tx("c_freed_none")))
		"edge_restore":
			_press(_w.off_keys[0])
			_expect("the kite works again: 13 as before", _says(W.tx("l_group") % ["9", "5" + W.tx("x_plus") + "5", "13"]) and _clean())
		"edge_bare":
			for i in 3:
				_press(_w.take_keys[i])
			var r := _confirm()
			_expect("all three off: no shield; the chain mail gives 2", (r["look"]["gaps"] as Array) == [T.G_NO_SHIELD, T.G_LOW]
				and _says(W.tx("l_group_none")) and _says(W.tx("l_win_other") % [_w.source_name(r["look"]["guard"]), "2"])
				and _w.put_keys.size() == 3)
		"fold":
			_press(_w.try_key)
			_expect("goal folded: the comparison stays, no verdict, no hints", not _w.goal_open and not _w.result.is_empty()
				and _w.verdict_line() == W.tx("v_folded") and _w.hint_key.disabled)
		"reset":
			_press(_w.reset_key)
			_expect("start over: the sample's start, nothing to undo, nothing confirmed", _w.state["places"] == [KITE, R2, R3]
				and String(_w.state["sample"]) == T.S_EDGE and _clean() and _w.undo_key.disabled)
		"close_window":
			_press(_w.back_key)
			_expect("back closes the trial and gives the opener its focus back", _w.is_closed() and (_gone or _w.is_queued_for_deletion()) and _opener.has_focus())


#region tables
static func _row(cells: Array) -> String:
	return "| " + " | ".join(PackedStringArray(cells.map(func(c) -> String: return str(c)))) + " |"


static func _num(v: int) -> String:
	return G.shown(v)


static func _name(sample: String, uid: int) -> String:
	return T.shield_name(sample, uid, "zh") if uid > 0 else "—"


static func _places(sample: String, r: Dictionary) -> String:
	var parts: PackedStringArray = []
	for p in r["places"]:
		var uid := int(p["uid"])
		if uid == 0:
			parts.append("位%d 空" % (int(p["at"]) + 1))
			continue
		var role := String(p["role"])
		var what := ""
		match role:
			T.R_MAIN:
				what = "主盾 %s" % _num(int(p["part"]))
			T.R_SECOND:
				what = ("副盾 %s → %s" % [_num(int(p["value"])), _num(int(p["part"]))]) if String(r["ch"]) == T.MARCUS \
					else "%s，原规则不计" % _num(int(p["value"]))
			_:
				what = "剔除（%s）" % String(p["why"])
		parts.append("位%d %s · %s" % [int(p["at"]) + 1, _name(sample, uid), what])
	return "<br>".join(parts)


static func _win(r: Dictionary) -> String:
	var g: Dictionary = r["guard"]
	match String(g["win_from"]):
		G.WIN_GROUP:
			return "盾组 %s" % _num(int(g["win"]))
		G.WIN_OTHER:
			return "独立来源 %s（%s）" % [_num(int(g["win"])), String(g["other_kind"])]
	return "无"


static func _gaps(r: Dictionary) -> String:
	return "**达标**" if bool(r["met"]) else ", ".join(PackedStringArray(r["gaps"]))


## Every A1 row, then what each choice changed against all three on
static func table() -> String:
	var out: PackedStringArray = []
	out.append("## 起点（真实定义，品质 0；位置是构造的，只表示可选数量）")
	out.append("")
	out.append(_row(["编号", "定义", "名字", "格挡", "盾身份"]))
	out.append(_row(["---", "---", "---", "---", "---"]))
	var shield := T.is_shield_of(T.S_THREE)
	for s in T.shields_of(T.S_THREE):
		out.append(_row([int(s["n"]), String(s["id"]), _name(T.S_THREE, int(s["uid"])), _num(int(s["value"])),
			"是" if bool(shield[int(s["uid"])]) else "否"]))
	out.append("")
	out.append("## A1 各选择（目标：至少空出一处，盾组胜出且挡 ≥ 11）")
	out.append("")
	out.append(_row(["选择", "角色", "三处", "副盾合计 → 折 40%", "盾组", "独立来源", "胜出", "空位", "结论"]))
	out.append(_row(["---", "---", "---", "---", "---", "---", "---", "---", "---"]))
	var full := T.look(T.fresh(T.S_THREE))
	for row in T.A1:
		var r := T.look(T.state_of(row))
		var g: Dictionary = r["guard"]
		out.append(_row([row[0], "马库斯" if String(row[2]) == T.MARCUS else "其他角色（%s）" % row[2], _places(T.S_THREE, r),
			"%s → %s" % [_num(int(g["second_sum"])), _num(int(g["second_part"]))], _num(int(g["group"])),
			_num(int(g["other_value"])) if int(g["other_value"]) > 0 else "—", _win(r),
			",".join(PackedStringArray((r["empty"] as Array).map(func(i) -> String: return "位%d" % (int(i) + 1)))) if not (r["empty"] as Array).is_empty() else "—",
			_gaps(r)]))
	out.append("")
	out.append("## 确认后的对照（原样 = 三件全装）")
	out.append("")
	out.append(_row(["选择", "盾组 原样 → 所选", "主盾 原样 → 所选", "空出", "取下的盾（原来贡献）", "挪位", "重复（已忽略）", "少挡", "原样 / 所选"]))
	out.append(_row(["---", "---", "---", "---", "---", "---", "---", "---", "---"]))
	for row in T.A1:
		if String(row[2]) != T.MARCUS:
			continue
		var r := T.look(T.state_of(row))
		var c := T.compare(full, r)
		var gone: PackedStringArray = []
		for f in c["removed"]:
			gone.append("%s（%s %s）" % [_name(T.S_THREE, int(f["uid"])), "主盾" if String(f["role"]) == T.R_MAIN else "副盾", _num(int(f["part"]))])
		var moves: PackedStringArray = []
		for m in c["moved"]:
			moves.append("%s 位%d → 位%d" % [_name(T.S_THREE, int(m["uid"])), int(m["from"]) + 1, int(m["to"]) + 1])
		out.append(_row([row[0], "%s → %s" % [_num(int(c["group"][0])), _num(int(c["group"][1]))],
			"%s → %s%s" % [_name(T.S_THREE, int(c["main"][0])), _name(T.S_THREE, int(c["main"][1])), "（不变）" if bool(c["same_main"]) else ""],
			",".join(PackedStringArray((c["freed"] as Array).map(func(i) -> String: return "位%d" % (int(i) + 1)))) if not (c["freed"] as Array).is_empty() else "—",
			"<br>".join(gone) if not gone.is_empty() else "—", "<br>".join(moves) if not moves.is_empty() else "—",
			",".join(PackedStringArray((c["dups"] as Array).map(func(d) -> String: return "%s 在位%d" % [_name(T.S_THREE, int(d["uid"])), int(d["at"]) + 1]))) if not (c["dups"] as Array).is_empty() else "—",
			_num(int(c["lost"])),
			"%s / %s" % ["达标" if bool(c["met"][0]) else "不达标", "达标" if bool(c["met"][1]) else "不达标"]]))
	out.append("")
	out.append("## 身份显式给（圆盾 3 不给盾身份，同名也不进组）")
	out.append("")
	out.append(_row(["选择", "三处", "盾组", "独立来源", "胜出", "结论"]))
	out.append(_row(["---", "---", "---", "---", "---", "---"]))
	var named := {T.UID0 + 1: true, T.UID0 + 2: true, T.UID0 + 3: false}
	for row in [["all three", [1, 2, 3]], ["take off round 2", [1, 0, 3]]]:
		var r := T.look(T.state_of([row[0], row[1], T.MARCUS]), named)
		var g: Dictionary = r["guard"]
		out.append(_row([row[0], _places(T.S_THREE, r), _num(int(g["group"])),
			"%s（%s）" % [_num(int(g["other_value"])), String(g["other_kind"])] if int(g["other_value"]) > 0 else "—", _win(r), _gaps(r)]))
	return "\n".join(out)

#endregion
