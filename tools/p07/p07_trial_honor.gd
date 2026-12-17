## P07-T12 trial "one cell, both daggers gain" (nothing is saved, no real run is touched):
##     godot --path . --script res://tools/p07/p07_trial_honor.gd                      <- open the trial window, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_honor.gd -- --replay [--lang=zh|en]
##                                                                                     <- auto replay, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_honor.gd -- --replay --shot=<dir> [--lang=zh|en] [--size=1280x1000]
##                                                                                     <- same replay, one screenshot per step; --size sets the
##                                                                                        main window (default 1600x900; 1280x1000 = narrow)
##     godot --headless --path . --script res://tools/p07/p07_trial_honor.gd -- --table
##                                                                                     <- the A1 comparison table (markdown) on stdout
##     godot --headless --path . --script res://tools/p07/p07_trial_honor.gd -- --cells
##                                                                                     <- every legal cell, expected by hand against the preview,
##                                                                                        and the 7 / 8 same-cell table (markdown)
## Every table row confirms one or more cells for the phalera from L2-20's constructed loan_items board (7 points =
## silver, 8 = gold), compared with the phalera where it stood on the same board with the same points
## ([method P07MarcusHonorPreview.compare]) and judged by [method P07TrialHonor.judge]. The replay points with the
## arrow keys and with clicks (the same cell either way), confirms, is refused, undoes twice, switches every sample and
## checks the texts. Text size: PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = every row / cell / step matched. Replay
## also checks the item uid counter, the global random stream and every file under user:// (logs and caches left out)
## are untouched, and that the window gives the opener its focus back.
extends CliTool

const H := preload("res://core/run/faith/p07_trial_honor.gd")
const P := preload("res://core/run/faith/p07_marcus_honor_preview.gd")
const S := preload("res://core/run/faith/p07_marcus_honor_preview_samples.gd")
const C := preload("res://core/run/faith/p07_trial_honor_cells.gd")
const W := preload("res://ui/game/p07_trial_honor_window.gd")
const STEPS: Array[String] = ["start", "try", "keys_to_0_2", "edge", "confirm_0_2", "mouse_0_1", "confirm_0_1", "taken",
	"hint_refused", "undo_1", "undo_2", "silver", "silver_0_2", "silver_hint1", "silver_hint2", "to_gold", "bench", "tight",
	"tight_hints", "tight_2_0", "masked", "bronze", "reset", "fold", "pad_back"]
const SEED := 20261217
const H_MASK := Vector2i(7, 2)

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _size := Vector2i(1600, 900)
var _replay := false
var _w: P07TrialHonorWindow = null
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
		for row in H.A1:
			var m := H.misses(row)
			if not m.is_empty():
				bad += 1
				print("A1 MISMATCH ", row["name"], " → ", m)
		print(table())
		print("TABLE %s · A1 %d rows · %d mismatches" % ["OK" if bad == 0 else "FAIL", H.A1.size(), bad])
		finish(0 if bad == 0 else 1)
		return
	if opts.has("cells"):
		var res := cells_table()
		print(res["text"])
		print("CELLS %s · %d samples · %d with a difference" % ["OK" if int(res["bad"]) == 0 else "FAIL", H.ORDER.size(), int(res["bad"])])
		finish(0 if int(res["bad"]) == 0 else 1)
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
	_opener.text = "P07-T12"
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
	_w = P07TrialHonorWindow.open(_host)
	_fit()
	_expect("window has a real size before any key (%s), its transform is invertible" % _w.size, _keys_ok())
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
		if _shot == "" or STEPS[_i] == "pad_back":
			_i += 1
	elif _shot != "" and _frames % gap == 8 and _i < STEPS.size():
		var path := "%s/p07_t12_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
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


func _says(text: String) -> bool:
	return _w.report_text().contains(text)


func _print_right() -> void:
	for line in _w.report_text().split("\n"):
		print("     ", line)


## QA-Trial-Viewport T12: under --headless the engine leaves a popup_centered sub-window at 1x1, so the
## window's scaled content transform is singular and push_input reports det == 0. Give the window the size
## open() asked for (same formula); a window that already has a real size (graphics run) is left alone.
func _fit() -> void:
	if _keys_ok():
		return
	var avail := Vector2(_host.get_viewport().get_visible_rect().size)
	var d := Vector2(P07TrialHonorWindow.DESIGN)
	_w.size = Vector2i(d * minf(1.0, minf(avail.x / d.x, avail.y / d.y) * 0.94))
	_w.position = Vector2i((avail - Vector2(_w.size)) * 0.5)


## Keys only go in through an invertible window transform
func _keys_ok() -> bool:
	return _w.size.x > 1 and _w.size.y > 1 and _w.get_final_transform().determinant() != 0.0


## An arrow / tab / back key, as the pad or the keyboard sends it
func _key(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	_w.push_input(ev)


## A click on a cell
func _click(c: Vector2i) -> void:
	_press(_w.cell_keys.get(c, null))


func _confirm() -> Dictionary:
	_press(_w.confirm_key)
	_print_right()
	return _w.result


func _gaps() -> Array:
	return _w.result["look"]["gaps"] if not _w.result.is_empty() else []


func _at() -> Vector2i:
	return _w.state["at"]


func _hist() -> Array:
	return _w.state["history"]


func _focus_cell() -> Variant:
	var f := _w.gui_get_focus_owner()
	return f.get_meta("cell") if f != null and f.has_meta("cell") else null


func _clean() -> bool:
	return _w.result.is_empty() and _w.refused.is_empty() and _w.hint_level == 0 and _w.hint_lines().is_empty()


func _tint(c: Vector2i) -> Color:
	return (_w.cell_keys[c].get_parent() as ColorRect).color


func _t(short: String) -> String:
	return W.tx("x_target_mark") % short


func _j(parts: Array) -> String:
	return W.tx("x_and").join(PackedStringArray(parts))


func _clip(n: int) -> String:
	return W.tx("p_clip") % n if n > 0 else ""


func _do(step: String) -> void:
	print("STEP %d/%d %s" % [_i + 1, STEPS.size(), step])
	var start_rows: Array[String] = ["........", ".3311...", ".42M....", ".42SS55.", "........", "........"]
	match step:
		"start":
			_expect("opens on the gold start; marked as practice; goal folded; nothing confirmed; the phalera on (3,2)",
				_w.title == W.tx("title") and _w._badge.text == W.tx("badge") and _w.sample() == H.S_GOLD and not _w.goal_open
				and _clean() and _at() == S.PIN_AT and _w.pointer == S.PIN_AT and _hist().is_empty())
			_expect("the board: K3 across (1,1)-(2,1), K4 down (1,2)-(1,3), the phalera M on (3,2)", _w.board_rows() == start_rows)
			_expect("the targets by instance and footprint", _w.list_text().contains(W.tx("x_target") % [_w.item_name("knife"), "K3",
				H.uid_of("K3"), "(1,1)" + W.tx("x_and") + "(2,1)"]) and _w.list_text().contains(W.tx("x_target") % [_w.item_name("knife"),
				"K4", H.uid_of("K4"), "(1,2)" + W.tx("x_and") + "(1,3)"]))
			_expect("the start lights K1, K2, K3 with 5 free; Drill stated apart", _w.point_line() == W.tx("p_same") % ["(3,2)", 8, "",
				_j(["K1", "K2", _t("K3")]), 5] and _w.drill_line() != "")
			_expect("undo and hint off; focus on [Confirm spot]", _w.undo_key.disabled and _w.hint_key.disabled
				and _w.gui_get_focus_owner() == _w.confirm_key)
			var box := Rect2i(_w.position, _w.size)
			var seen := root.get_visible_rect()
			_expect("main window %s, seen as %s; the window (%s) sits inside what is seen" % [root.size, seen.size, box],
				root.size == _size and seen.encloses(Rect2(box)))
		"try":
			_press(_w.try_key)
			_expect("the goal line opens (K3, K4, at least 4 free); nothing changes", _w.goal_open
				and _w.list_text().contains(W.tx("goal") % 4) and _clean() and _w.hint_key.disabled)
		"keys_to_0_2":
			_w.cell_keys[S.PIN_AT].grab_focus()
			var trail: Array = []
			for a in ["ui_down", "ui_left", "ui_left", "ui_left", "ui_up"]:
				_key(a)
				trail.append(_w.pointer)
			print("     ", trail)
			_expect("arrow keys walk the pointer and the focus together: (3,3) (2,3) (1,3) (0,3) (0,2)", trail == [Vector2i(3, 3),
				Vector2i(2, 3), Vector2i(1, 3), Vector2i(0, 3), Vector2i(0, 2)] and _focus_cell() == Vector2i(0, 2))
			_expect("pointing only: the phalera stays on (3,2), nothing confirmed", _at() == S.PIN_AT and _clean())
			_expect("preview on (0,2): 5 circle cells, 3 cut off, K3 and K4 lit, 4 free", _w.point_line() == W.tx("p_head")
				% ["(0,2)", 5, _clip(3), _j([_t("K3"), _t("K4")]), 4])
			_expect("tints: the pointed cell, both targets blue", _tint(Vector2i(0, 2)) == W.TINT["point"]
				and _tint(Vector2i(1, 1)) == W.TINT["target"] and _tint(Vector2i(1, 3)) == W.TINT["target"])
		"edge":
			_key("ui_left")
			_expect("left at the edge: the pointer and the focus stay on (0,2)", _w.pointer == Vector2i(0, 2) and _focus_cell() == Vector2i(0, 2))
			_key("ui_focus_next")
			_expect("Tab leaves the board for [Confirm spot]; the pointer stays", _w.gui_get_focus_owner() == _w.confirm_key
				and _w.pointer == Vector2i(0, 2))
		"confirm_0_2":
			_confirm()
			_expect("done on (0,2): K3 and K4 gain, 4 free", bool(_w.result["look"]["met"]) and _w.verdict_line() == W.tx("v_met") % ["(0,2)", 4])
			_expect("gained K4, kept K3, lost K1 and K2; 5 → 4", _says(W.tx("c_gain") % "K4") and _says(W.tx("c_kept") % "K3")
				and _says(W.tx("c_lost") % _j(["K1", "K2"])) and _says(W.tx("c_free") % [5, 4]))
			_expect("K4 is two cells in the circle, counted once", _says(W.tx("x_target_hits") % ["K4", 2]))
			_expect("the phalera moved; history (3,2) → (0,2); hint off once done", _w.board_rows()[2] == "M42....."
				and _w.history_line() == W.tx("g_hist") % "(3,2) → (0,2)" and _w.hint_key.disabled and not _w.undo_key.disabled)
		"mouse_0_1":
			_click(Vector2i(0, 1))
			_expect("a click points at (0,1) and the keyboard focus follows to the same cell", _w.pointer == Vector2i(0, 1)
				and _focus_cell() == Vector2i(0, 1))
			_expect("preview: K3 and K4 again, 4 free; the confirmed result stays", _w.point_line().contains(_j([_t("K3"), _t("K4")]))
				and bool(_w.result["look"]["met"]) and Vector2i(_w.result["target"]) == Vector2i(0, 2))
		"confirm_0_1":
			_confirm()
			_expect("another answer, also done: (0,1)", bool(_w.result["look"]["met"]) and _w.verdict_line() == W.tx("v_met") % ["(0,1)", 4]
				and _w.history_line() == W.tx("g_hist") % "(3,2) → (0,2) → (0,1)")
		"taken":
			_click(Vector2i(2, 2))
			_expect("pointing at K2's cell: can't go there", _w.point_line() == W.tx("p_bad") % ["(2,2)", P.text(P.WHY_TAKEN, W.lang())])
			_confirm()
			_expect("refused on top with the cell and the reason; the last success no longer stands", _w.result.is_empty()
				and _w.verdict_line() == "" and _w.report_text().begins_with(W.tx("n_refused") % ["(2,2)", P.text(P.WHY_TAKEN, W.lang())])
				and _says(W.tx("n_dropped")))
			_expect("the board unchanged: still (0,1), history kept", _at() == Vector2i(0, 1) and _hist() == [S.PIN_AT, Vector2i(0, 2)])
		"hint_refused":
			_press(_w.hint_key)
			_expect("hint 1 names the reason", _w.hint_lines() == [W.tx("h_n") % [1, 2] + W.tx("h_layout") % P.text(P.WHY_TAKEN, W.lang())])
		"undo_1":
			_press(_w.undo_key)
			_expect("undo: back on (0,2); refusal, result and hints gone", _at() == Vector2i(0, 2) and _hist() == [S.PIN_AT] and _clean()
				and _w.pointer == Vector2i(0, 2))
		"undo_2":
			_press(_w.undo_key)
			_expect("undo again: the start; nothing left to undo", _at() == S.PIN_AT and _hist().is_empty() and _w.undo_key.disabled
				and _w.board_rows() == start_rows and _clean())
		"silver":
			_press(_w.sample_keys[H.S_SILVER])
			_expect("silver, 7 points, same board; the phalera stays on (3,2)", _w.sample() == H.S_SILVER and int(_w.state["points"]) == 7
				and _at() == S.PIN_AT and _w.list_text().contains(W.tx("f_points") % [7, _w.stage_word(7)]))
			_expect("silver's start: four neighbours, K1 and K2 only", _w.point_line() == W.tx("p_same") % ["(3,2)", 4, "", _j(["K1", "K2"]), 5])
		"silver_0_2":
			_click(Vector2i(0, 2))
			_confirm()
			_expect("silver on (0,2): K4 only, K3 sits on a diagonal; not done", _gaps() == [H.G_MISS]
				and _w.verdict_line() == W.tx("v_miss") % (W.tx("gap_miss") % "K3"))
			_expect("gained K4, kept none, lost K1 and K2; 5 → 4; both columns at 7", _says(W.tx("c_gain") % "K4")
				and _says(W.tx("c_kept") % W.tx("x_none")) and _says(W.tx("c_lost") % _j(["K1", "K2"])) and _says(W.tx("c_free") % [5, 4])
				and int(_w.result["compare"]["before"]["points"]) == 7 and int(_w.result["compare"]["after"]["points"]) == 7)
		"silver_hint1":
			_press(_w.hint_key)
			_expect("hint 1: still missing K3", _w.hint_lines() == [W.tx("h_n") % [1, 2] + W.tx("h_miss") % "K3"])
		"silver_hint2":
			_press(_w.hint_key)
			for line in _w.hint_lines():
				print("     ", line)
			_expect("hint 2: silver reaches the four neighbours; gold reaches the diagonals; nothing moved; no third level",
				_w.hint_lines().size() == 3 and _w.hint_lines()[1].contains(W.tx("h_reach") % [_w.stage_word(7), W.tx("dir_four")])
				and _w.hint_lines()[2].contains(W.tx("h_gold") % 8) and _at() == Vector2i(0, 2) and _w.hint_key.disabled)
		"to_gold":
			_press(_w.sample_keys[H.S_GOLD])
			_expect("back to gold: the phalera kept on (0,2) with its history; the result cleared", _w.sample() == H.S_GOLD and _at() == Vector2i(0, 2)
				and _hist() == [S.PIN_AT] and _clean())
			_expect("same cell at 8: K3 and K4 both lit", _w.point_line() == W.tx("p_same") % ["(0,2)", 5, _clip(3), _j([_t("K3"), _t("K4")]), 4])
			_confirm()
			_expect("confirming the spot it stands on: refused as the same spot; the line under it judges that spot at gold: done",
				_w.result.is_empty() and _w.refused_line() == W.tx("n_refused") % ["(0,2)", P.text(P.WHY_SAME, W.lang())]
				and _w.here_line() == W.tx("n_here") % (W.tx("x_here_met") % 4) and _at() == Vector2i(0, 2))
		"bench":
			_press(_w.sample_keys[H.S_BENCH])
			_click(Vector2i(0, 2))
			_confirm()
			_expect("K4 benched: inside the circle but no gain; only K3; not done", _gaps() == [H.G_MISS] and _says(W.tx("x_skip")
				% ["K4", P.text(P.SKIP_BENCHED, W.lang())]) and _w.verdict_line() == W.tx("v_miss") % (W.tx("gap_miss") % "K4")
				and _w.list_text().contains(W.tx("n_bench")))
		"tight":
			_press(_w.sample_keys[H.S_TIGHT])
			_expect("3 free cells: a copper ingot on B; fresh start on (3,2)", _w.board_rows()[1] == ".3311XX." and _at() == S.PIN_AT
				and _hist().is_empty() and _w.list_text().contains(W.tx("f_board") % 3))
			_click(Vector2i(0, 2))
			_confirm()
			_expect("(0,2): both targets gain but 2 free, 2 short", _gaps() == [H.G_ROOM] and _w.verdict_line() == W.tx("v_miss") % (W.tx("gap_room") % 2)
				and _says(W.tx("c_free") % [3, 2]))
		"tight_hints":
			_press(_w.hint_key)
			_press(_w.hint_key)
			for line in _w.hint_lines():
				print("     ", line)
			_expect("hints: 2 free of 4; gold reaches four neighbours and diagonals; on a bag the phalera takes a cell",
				_w.hint_lines() == [W.tx("h_n") % [1, 2] + W.tx("h_room") % [2, 4], W.tx("h_n") % [2, 2] + W.tx("h_reach") % [_w.stage_word(8),
				_j([W.tx("dir_four"), W.tx("dir_diag")])], W.tx("h_n") % [2, 2] + W.tx("h_room_why")])
		"tight_2_0":
			_click(Vector2i(2, 0))
			_confirm()
			_expect("(2,0) off the bags: 3 free, still 1 short, and K4 out of reach", _gaps() == [H.G_MISS, H.G_ROOM]
				and _says(W.tx("c_free") % [3, 3]))
		"masked":
			_press(_w.sample_keys[H.S_MASKED])
			_click(H_MASK)
			_expect("pointing at the missing cell: can't go there", _w.point_line() == W.tx("p_bad") % ["(7,2)", P.text(P.WHY_MISSING, W.lang())]
				and _w.board_rows()[2].ends_with("#"))
			_confirm()
			_expect("refused: missing cell; no earlier result to drop", _w.refused_line() == W.tx("n_refused") % ["(7,2)", P.text(P.WHY_MISSING, W.lang())]
				and _w.list_text().contains(W.tx("t_target") % W.tx("x_no_target")))
		"bronze":
			_press(_w.sample_keys[H.S_BRONZE])
			_click(Vector2i(0, 2))
			_confirm()
			_expect("bronze marks cells only: no gain, K3 missing", _gaps() == [H.G_INERT, H.G_MISS] and _says(W.tx("r_mods_none"))
				and _says(W.tx("r_marked") % _t("K4")) and _says(W.tx("m_gain") % "K4"))
			_press(_w.hint_key)
			_expect("hint 1: bronze, then K3", _w.hint_lines() == [W.tx("h_n") % [1, 2] + W.tx("h_inert"), W.tx("h_n") % [1, 2] + W.tx("h_miss") % "K3"])
		"reset":
			_press(_w.sample_keys[H.S_GOLD])
			_click(Vector2i(0, 2))
			_confirm()
			_press(_w.reset_key)
			_expect("back to the start: (3,2), no history, nothing confirmed", _at() == S.PIN_AT and _hist().is_empty() and _clean()
				and _w.undo_key.disabled and _w.board_rows() == start_rows)
		"fold":
			_click(Vector2i(0, 1))
			_confirm()
			_press(_w.try_key)
			_expect("goal folded: the comparison stays, no verdict, no hints", not _w.goal_open and not _w.result.is_empty()
				and _w.verdict_line() == W.tx("v_free") and _w.hint_key.disabled)
		"pad_back":
			_key("ui_cancel")
			_expect("the pad's back closes the trial and gives the opener its focus back", _w.is_closed()
				and (_gone or _w.is_queued_for_deletion()) and _opener.has_focus())


#region tables
static func _shorts(rows: Array) -> String:
	var out := PackedStringArray()
	for e in rows:
		out.append(H.short_of(int(e["uid"])))
	return "、".join(out) if out.size() > 0 else "—"


static func table() -> String:
	var out := PackedStringArray()
	out.append("| 行 | 起点 | 确认的落点（依次） | 拒绝 | 受益（按实例） | 得到 | 保留 | 失去 | 空格 原样 → 试摆 | 差距 | 达标 |")
	out.append("|---|---|---|---|---|---|---|---|---|---|---|")
	var grids := PackedStringArray()
	grids.append("**原盘**（M 军功牌，1～5 匕首 K1～K5，S 小盾，A / B / C 包的空格，`.` 没有包；坐标从零起，先列后行）\n\n```text\n%s\n```"
		% "\n".join(S.diagram(H.sample_of())))
	for row in H.A1:
		var res := H.run_steps(row["steps"], String(row["sample"]))
		var r: Dictionary = res["result"]
		var steps := PackedStringArray()
		for st in row["steps"]:
			steps.append("(%d,%d)" % [st.x, st.y])
		var pts := int(H.POINTS[String(row["sample"])])
		if String(res["refused"]) != "":
			out.append("| %s | %d 点 | %s | %s | — | — | — | — | — | — | — |" % [row["name"], pts, " → ".join(steps), res["refused"]])
			continue
		var look: Dictionary = r["look"]
		var cmp: Dictionary = r["compare"]
		var gaps := PackedStringArray()
		for g in look["gaps"]:
			gaps.append(String(g) + (" " + "、".join(PackedStringArray(look["missing"])) if String(g) == H.G_MISS else ""))
		out.append("| %s | %d 点 | %s | — | %s | %s | %s | %s | %d → %d | %s | %s |" % [row["name"], pts, " → ".join(steps),
			"、".join(PackedStringArray(look["lit"])) if not (look["lit"] as Array).is_empty() else "—", _shorts(cmp["gained"]),
			_shorts(cmp["kept"]), _shorts(cmp["lost"]), int(cmp["before"]["free"]), int(cmp["after"]["free"]),
			"，".join(gaps) if gaps.size() > 0 else "—", "是" if bool(look["met"]) else "否"])
		if bool(look["met"]) or String(row["name"]) == "silver_0_2":
			var moved := H.board_now(res["state"])
			var circle: Array = cmp["after"]["cells"]
			grids.append("**%s**（`+` = 圈里没有受益者的格）\n\n```text\n%s\n```" % [row["name"], "\n".join(S.diagram(H.sample_of(), moved, circle))])
	return "\n".join(out) + "\n\n" + "\n\n".join(grids)


## Every legal cell on every sample: expected by hand ([method P07TrialHonorCells.expected], from the board alone) against
## the preview ([method P07TrialHonorCells.actual]); then the same cells at 7 and at 8 on loan_items. {text, bad}
static func cells_table() -> Dictionary:
	var out := PackedStringArray()
	var bad := 0
	out.append("| 样本 | 合法落点 | 预期有、实测没有 | 实测有、预期没有 | 亮法或空格不同 | 两件都受益且空格够 |")
	out.append("|---|---|---|---|---|---|")
	for sample in H.ORDER:
		var d := C.diff(String(sample))
		var differ: Array = []
		for e in d["differ"]:
			differ.append(e["cell"])
		if not (d["only_expected"] as Array).is_empty() or not (d["only_actual"] as Array).is_empty() or not differ.is_empty():
			bad += 1
		var sol := PackedStringArray()
		for c in C.solutions(String(sample)):
			sol.append("(%d,%d)" % [c.x, c.y])
		out.append("| %s | %d | %s | %s | %s | %s |" % [sample, int(d["cells"]),_cells(d["only_expected"]),
			_cells(d["only_actual"]), _cells(differ), "、".join(sol) if sol.size() > 0 else "—"])
	out.append("")
	out.append("| 落点 | 7 点（银）亮 | 7 点空格 | 8 点（金）亮 | 8 点空格 | 7 点达标 | 8 点达标 |")
	out.append("|---|---|---|---|---|---|---|")
	var silver := C.actual(H.S_SILVER)
	var gold := C.actual(H.S_GOLD)
	var keys: Array = gold.keys()
	keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	for c in keys:
		var g: Dictionary = gold[c]
		var sv: Dictionary = silver[c]
		if (g["lit"] as Array).is_empty() and (sv["lit"] as Array).is_empty():
			continue
		out.append("| (%d,%d) | %s | %d | %s | %d | %s | %s |" % [c.x, c.y, _names(sv["lit"]), int(sv["free"]), _names(g["lit"]),
			int(g["free"]), "是" if _met(sv) else "否", "是" if _met(g) else "否"])
	return {"text": "\n".join(out), "bad": bad}


static func _cells(cells: Array) -> String:
	var parts := PackedStringArray()
	for c in cells:
		parts.append("(%d,%d)" % [c.x, c.y])
	return "、".join(parts) if parts.size() > 0 else "—"


static func _met(e: Dictionary) -> bool:
	return (e["lit"] as Array).has("K3") and (e["lit"] as Array).has("K4") and int(e["free"]) >= H.NEED_FREE


static func _names(shorts: Array) -> String:
	return "、".join(PackedStringArray(shorts)) if not shorts.is_empty() else "—"
#endregion
