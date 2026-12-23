## P07-T16 trial "go around a fight, keep the first fight's shield" (nothing is saved, no real run is touched):
##     godot --path . --script res://tools/p07/p07_trial_star.gd                       <- open the trial window, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_star.gd -- --replay [--lang=zh|en]
##                                                                                     <- auto replay, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_star.gd -- --replay --shot=<dir> [--lang=zh|en] [--size=1280x1000]
##                                                                                     <- same replay, one screenshot per step; --size sets the
##                                                                                        main window (default 1600x900; 1280x1000 = narrow)
##     godot --headless --path . --script res://tools/p07/p07_trial_star.gd -- --table
##                                                                                     <- the chances at the two points, the A1 rows
##                                                                                        and the A2 rows (markdown) on stdout
## Every row starts a fresh copy of L2-07's FULL sample (04P3 held, both uses left), picks and confirms its changes in
## order with the practice's own confirm, ends the planning and walks 0 → 1 → 5 → 10 → 11 with the practice's own
## step; the first fight, the uses left and the shield are read from the practice record ([method P07TrialStar.judge]).
## The replay looks at both points (chances, what is out), is refused (a hunter, too far), undoes a pick, changes with
## the keyboard, walks and is judged, spends both hints, retries, sends the same confirm twice, closes and reopens on
## the kept trial, steps back and forth, goes through the other seed and every boundary, and checks the texts. Text
## size: PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = every row / step matched. Replay also checks the item uid
## counter, the global random stream and every file under user:// (logs and caches left out) are untouched, and that
## the window gives the opener its focus back.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_star.gd")
const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")
const R := preload("res://core/run/faith/p07_star_reroll.gd")
const K := preload("res://core/run/faith/p07_star_reroll_cards.gd")
const W := preload("res://ui/game/p07_trial_star_window.gd")
const CW := preload("res://ui/game/p07_star_reroll_window.gd")
const STEPS: Array[String] = ["start", "try", "look_one", "look_six", "refused", "undo", "change_six", "walk_early",
	"hints", "retry", "change_one", "callback_twice", "close_reopen", "walk_met", "both_short", "other_seed",
	"two_results", "battle_only", "special_only", "build_fail", "pad_back"]
const SEED := 20261217

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _size := Vector2i(1600, 900)
var _replay := false
var _w: P07TrialStarWindow = null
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
var _drawn := ""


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
		var rows := T.table_a1()
		var bad := 0
		for row in rows:
			if not bool(row["ok"]):
				bad += 1
				print("A1 MISMATCH ", row["key"], " want ", row["want"], " got ", row["got"])
		var a2: Array = []
		for row in T.A2:
			var m := T.misses(row)
			a2.append(m)
			if not m.is_empty():
				bad += 1
				print("A2 MISMATCH ", row["name"], " → ", m)
		print(table(rows))
		print(table_a2(a2))
		print("TABLE %s · A1 %d rows · A2 %d rows · %d mismatches" % ["OK" if bad == 0 else "FAIL", rows.size(), T.A2.size(), bad])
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
	_opener.text = "P07-T16"
	_opener.focus_mode = Control.FOCUS_ALL
	_host.add_child(_opener)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


static func _cell(v: Variant) -> String:
	return str(v).replace("|", "/")


static func chances_md(seed_used: int) -> PackedStringArray:
	var out: PackedStringArray = []
	out.append("| seed | node | from | chances (real denominator) | not in the table |")
	out.append("|---|---|---|---|---|")
	for c in T.chances_a1(seed_used):
		var parts: PackedStringArray = []
		for row in c["chances"]:
			parts.append("%s %d/%d" % [String(row[0]), int(row[1]), int(row[2])])
		var gone: PackedStringArray = []
		for o in c["out"]:
			gone.append("%s: %s%s" % [String(o["type"]), String(o["why"]), "" if int(o["by"]) < 0 else " (%d)" % int(o["by"])])
		out.append("| %d | %d | %s | %s | %s |" % [seed_used, int(c["id"]), String(c["from"]), ", ".join(parts), ", ".join(gone)])
	return out


static func table(rows: Array) -> String:
	var out: PackedStringArray = []
	out.append("## Chances from the start (FULL, standard weights)")
	out.append("")
	out.append_array(chances_md(P.SEED))
	out.append_array(chances_md(T.SEED_B).slice(2))
	out.append("")
	out.append("## A1 rows")
	out.append("")
	out.append("| row | seed | changes in order | drawn | want: first fight, uses left, shield, verdict | got | fight ref (base ref) | events |")
	out.append("|---|---|---|---|---|---|---|---|")
	for row in rows:
		var drawn: PackedStringArray = []
		var ids: Array = (row["types"] as Dictionary).keys()
		ids.sort()
		for id in ids:
			drawn.append("%d→%s" % [int(id), String(row["types"][id])])
		out.append("| %s | %d | %s | %s | %s | %s %s | %d (%d) | %s |" % [String(row["key"]), int(row["seed"]), _cell(row["changes"]),
			", ".join(drawn), _cell(row["want"]), _cell(row["got"]), "OK" if bool(row["ok"]) else "MISMATCH", int(row["ref"]),
			int(row["base_ref"]), "; ".join(PackedStringArray(row["events"]))])
	return "\n".join(out)


static func table_a2(missed: Array) -> String:
	var out: PackedStringArray = []
	out.append("## A2 rows")
	out.append("")
	out.append("| row | sample | steps | refusals per step | want | met |")
	out.append("|---|---|---|---|---|---|")
	for k in T.A2.size():
		var row: Dictionary = T.A2[k]
		var steps: PackedStringArray = []
		for st in row["steps"]:
			steps.append(" ".join(PackedStringArray((st as Array).map(func(x): return str(x)))))
		var whys: PackedStringArray = []
		for w in row["whys"]:
			whys.append(String(w) if String(w) != "" else "ok")
		out.append("| %s | %s | %s | %s | %s | %s |" % [String(row["name"]), String(row["sample"]), ", ".join(steps),
			", ".join(whys), _cell(row["want"]), "OK" if (missed[k] as Array).is_empty() else "MISMATCH " + _cell(missed[k])])
	return "\n".join(out)


func _open(kept: Dictionary = {}) -> void:
	_gone = false
	_opener.grab_focus()
	_w = P07TrialStarWindow.open(_host, T.S_STD, kept)
	_fit()
	_expect("window has a real size before any key (%s), its transform is invertible" % _w.size, _keys_ok())
	var mine := _w
	_w.tree_exited.connect(func(): _gone = _gone or mine == _w)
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
		root.size = _size
		_uid0 = ItemInstance._next_uid
		_files0 = user_files()
		if _replay:
			_mute(true)
		seed(SEED)
		_rand0 = randi()
		seed(SEED)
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
		var path := "%s/p07_t16_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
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


func _lists(text: String) -> bool:
	return _w.list_text().contains(text)


func _print_right() -> void:
	for line in _w.report_text().split("\n"):
		print("     ", line)


## QA-Trial-Viewport T16: under --headless the engine leaves a popup_centered sub-window at 1x1, so the
## window's scaled content transform is singular and push_input reports det == 0. Give the window the size
## open() asked for (same formula); a window that already has a real size (graphics run) is left alone.
func _fit() -> void:
	if _keys_ok():
		return
	var avail := Vector2(_host.get_viewport().get_visible_rect().size)
	var d := Vector2(P07TrialStarWindow.DESIGN)
	_w.size = Vector2i(d * minf(1.0, minf(avail.x / d.x, avail.y / d.y) * 0.94))
	_w.position = Vector2i((avail - Vector2(_w.size)) * 0.5)


## Keys only go in through an invertible window transform
func _keys_ok() -> bool:
	return _w.size.x > 1 and _w.size.y > 1 and _w.get_final_transform().determinant() != 0.0


## An arrow / tab / accept / back key, as the pad or the keyboard sends it
func _key(action: String) -> void:
	for down in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		_w.push_input(ev)


func _point(id: int) -> void:
	_press(_w.point_keys.get(id, null))


func _confirm() -> Dictionary:
	_press(_w.confirm_key)
	_print_right()
	return _w.result


func _left() -> int:
	return _w.trial.left()


func _focus_name() -> String:
	var f := _w.gui_get_focus_owner()
	return String(f.get_meta("key", "")) if f != null and f.has_meta("key") else ""


func _refused(why: String) -> bool:
	return _w.report_text().begins_with(W.tx("n_refused") % _w.why_text(why))


func _sample(at: String) -> void:
	_press(_w.sample_keys.get(at, null))


func _hint_codes() -> Array:
	var out: Array = []
	for h in _w.trial.hint(_w.hint_level):
		out.append(String(h["code"]))
	return out


func _verdict() -> String:
	return _w.verdict_line()


func _type_of(id: int) -> String:
	return String(NodeEvents.effective_type(_w.trial.practice.graph().get_node(id)))


func _walk_to_end() -> void:
	if _w.end_key != null:
		_press(_w.end_key)
	_press(_w.walk_key)
	_print_right()


func _do(step: String) -> void:
	print("STEP %d/%d %s" % [_i + 1, STEPS.size(), step])
	match step:
		"start":
			_expect("opens on the trial; marked as practice; goal folded; nothing picked, changed or walked",
				_w.title == W.tx("title") and _w._badge.text == W.tx("badge") and _w.sample() == T.S_STD
				and not _w.goal_open and _w.result.is_empty() and _w.refused.is_empty() and _w.trial.draft == -1)
			_expect("facts: chapter 1, 2 left, at 0, planning; Hold Fast held; the route with its types",
				_lists(W.tx("f_status") % [1, 2, 2, 0]) and _lists(W.tx("f_plan"))
				and _lists(W.tx("f_card") % [CW.card_name(K.P3), CW.card_rule(K.P3)])
				and _lists(W.tx("route_node") % [11, CW.type_name(&"battle")]))
			_expect("battle points: 1 and 6 open; 11 too far, 14 hunter, 17 commission, 19 needs Far Reach",
				_w.point_keys[1].text.ends_with(W.tx("st_ok")) and _w.point_keys[6].text.ends_with(W.tx("st_ok"))
				and _w.point_keys[11].text.ends_with(W.tx("st_far")) and _w.point_keys[14].text.ends_with(W.tx("st_hunter"))
				and _w.point_keys[17].text.ends_with(W.tx("st_anchor")) and _w.point_keys[19].text.ends_with(W.tx("st_needs_far")))
			_expect("nothing picked: the free look explained; focus on point 1; undo and hint off", _says(W.tx("p_none"))
				and _focus_name() == "point:1" and _w.cancel_key.disabled and _w.hint_key.disabled)
			var box := Rect2i(_w.position, _w.size)
			var seen := root.get_visible_rect()
			_expect("main window %s, seen as %s; the window (%s) sits inside what is seen" % [root.size, seen.size, box],
				root.size == _size and seen.encloses(Rect2(box)))
		"try":
			_press(_w.try_key)
			_expect("the goal opens; no fight yet", _w.goal_open and _lists(_w.goal_line()) and _verdict() == W.tx("v_plan")
				and not _w.hint_key.disabled)
		"look_one":
			_point(1)
			_print_right()
			var chance := W.tx("p_chance") % [CW.type_name(&"event"), 2, 7, 29]
			_expect("1 picked: may become 5 types out of 7, battle out as its own type; a confirm would spend 2 → 1",
				_w.trial.draft == 1 and _says(chance) and _says(W.tx("p_out") % (W.tx("o_same") % CW.type_name(&"battle")))
				and _says(W.tx("p_cost") % [2, 1]) and _left() == 2 and _w.point_keys[1].button_pressed)
		"look_six":
			_point(6)
			var out := _w._join([W.tx("o_same") % CW.type_name(&"battle"), W.tx("o_adjacent") % [CW.type_name(&"rest"), 9, CW.type_name(&"rest")]])
			_expect("6 picked: 4 types out of 6; rest out (next to 9, a rest)", _w.trial.draft == 6
				and _says(W.tx("p_chance") % [CW.type_name(&"search"), 2, 6, 33]) and _says(W.tx("p_out") % out) and _left() == 2)
		"refused":
			_point(14)
			_expect("14: refused on top (a hunter stands there); the pick stays on 6", _refused(R.N_HUNTER) and _w.trial.draft == 6)
			_point(11)
			_expect("11: refused (more than three edges away)", _refused(R.N_FAR) and _w.trial.draft == 6 and _left() == 2)
			_w.press_point(5)
			_expect("5 (no key: asked for by hand): open by the rules, but this trial changes only 1 and 6; said so",
				_refused(T.X_OFF) and _says(W.tx("why_off_list") % _w.choice_word()) and _w.trial.draft == 6)
			_point(14)
		"undo":
			_press(_w.cancel_key)
			_expect("undo: the pick goes, nothing spent", _w.trial.draft == -1 and _left() == 2 and _says(W.tx("p_none")))
			_press(_w.hint_key)
			_expect("hint 1 before walking: walk the route to know the first fight", _hint_codes() == ["walk"])
		"change_six":
			_w.point_keys[6].grab_focus()
			_key("ui_accept")
			_expect("keyboard: accept on 6 picks it; focus stays on it through the refresh; the hint goes", _w.trial.draft == 6
				and _focus_name() == "point:6" and _w.hint_level == 0)
			_confirm()
			var to := _type_of(6)
			_expect("6 changed: battle → %s, 1 left; the old type and what it became said" % to, _left() == 1 and to != "battle"
				and _says(W.tx("r_applied") % [6, CW.type_name(&"battle"), CW.type_name(StringName(to)), 1])
				and _w.point_keys[6].text == W.tx("pt_changed") % [6, CW.type_name(&"battle"), CW.type_name(StringName(to))])
		"walk_early":
			_press(_w.end_key)
			_expect("planning over: walking keys; changing is off", _w.trial.phase == T.PH_WALK and _w.step_key != null
				and _w.confirm_key.disabled and _lists(W.tx("f_walk")))
			_press(_w.walk_key)
			_print_right()
			_expect("the first fight came at 1: still too early (Hold Fast 8 there)", _verdict() == W.tx("v_still") % [1, 11])
			_expect("against the original: 1 / 2 left / 16 then 1 / 1 left / 8; 11 a later fight with 4",
				_says(W.tx("c_base") % [1, 2, 16, 3]) and _says(W.tx("c_mine") % [1, 1, 8, 5]) and _says(W.tx("c_later") % [11, 1, 4, 4]))
		"hints":
			_press(_w.hint_key)
			_expect("hint 1: where the first fight was; the shield (8, enough)", _hint_codes() == ["where_early", "enough"])
			_press(_w.hint_key)
			for line in _w.hint_lines():
				print("     ", line)
			_expect("hint 2: the rule (+8 a use left at the first fight, +4 later); no third; no point to change named",
				_hint_codes() == ["where_early", "enough", "rule"] and _w.hint_key.disabled
				and _w.hint_lines()[1].begins_with(W.tx("h_n") % [1, 2]) and _w.hint_lines()[2].begins_with(W.tx("h_n") % [2, 2])
				and not "\n".join(_w.hint_lines()).contains("6"))
		"retry":
			_press(_w.reset_key)
			_expect("retry: the start again (2 left, planning, nothing changed, no result or hint); the goal stays open",
				_left() == 2 and _w.trial.phase == T.PH_PLAN and _w.result.is_empty() and _w.hint_lines().is_empty()
				and _w.goal_open and _w.log_lines().is_empty() and _type_of(6) == "battle")
		"change_one":
			_point(1)
			_confirm()
			_drawn = _type_of(1)
			_expect("1 changed: battle → %s, 1 left" % _drawn, _left() == 1 and _drawn != "battle"
				and _says(W.tx("r_applied") % [1, CW.type_name(&"battle"), CW.type_name(StringName(_drawn)), 1]))
		"callback_twice":
			var again := _w.confirm(_w.last_req)
			_expect("the same confirm again: the same answer, nothing spent or drawn again", bool(again.get("repeat", false))
				and _says(W.tx("r_repeat")) and _left() == 1 and _w.log_lines().size() == 2)
		"close_reopen":
			var kept := _w.keep_state()
			_point(6)
			_press(_w.back_key)
			_expect("[Back] closes; the opener has its focus back", _w.is_closed() and _opener.has_focus())
			_open(JSON.parse_string(JSON.stringify(kept)))
			_expect("reopened on the kept trial: 1 stays changed to %s, 1 left; the pick on 6 is not kept" % _drawn,
				_type_of(1) == _drawn and _left() == 1 and _w.trial.draft == -1 and _w.point_keys[1].text.ends_with(W.tx("pt_changed").split("·")[1].strip_edges()))
			_point(1)
			_expect("1 again: refused (changed this chapter), no draw again", _refused(R.N_CHANGED) and _type_of(1) == _drawn)
			_press(_w.try_key)
		"walk_met":
			_press(_w.end_key)
			_press(_w.step_key)
			_press(_w.back_step_key)
			_press(_w.step_key)
			_expect("step to 1, back to 0, to 1 again: the changed 1 is arrived at once; no fight", _w.trial.here() == 1
				and (_w.trial.judge()["arrived"] as Array) == [1] and _w.trial.judge()["first"].is_empty()
				and _w.log_lines().filter(func(l): return String(l).contains(W.tx("l_arrive").split("%d")[1].strip_edges())).size() == 1)
			_press(_w.walk_key)
			_print_right()
			_expect("met: 11 the first fight with 8", _verdict() == W.tx("v_met") % [11, 8] and bool(_w.trial.judge()["met"]))
			_expect("against the original: first fight 1 → 11, one use spent, shield 16 → 8",
				_says(W.tx("c_cost") % [1, 16, 8]) and _says(W.tx("c_base") % [1, 2, 16, 3]))
		"both_short":
			_press(_w.reset_key)
			_point(1)
			_confirm()
			_point(6)
			_confirm()
			_walk_to_end()
			_expect("both changed: 11 the first fight with 0, 8 short", _verdict() == W.tx("v_short") % [11, 0, 8] and _left() == 0)
			_press(_w.hint_key)
			_expect("hint 1: 11 is the first fight; 0 of 8, 8 short", _hint_codes() == ["where_ok", "short"]
				and _w.hint_lines()[1].ends_with(W.tx("h_short") % [0, 8, 8]))
		"other_seed":
			_sample(T.S_SEED)
			_point(1)
			_confirm()
			var other := _type_of(1)
			_expect("another seed: 1 drew %s (the trial drew %s); the note says so" % [other, _drawn], other != _drawn
				and _lists(W.tx("n_other_seed")))
			_walk_to_end()
			_expect("met the same way", _verdict() == W.tx("v_met") % [11, 8])
		"two_results":
			_sample(T.S_TWO)
			_expect("boundary: Two Readings held; no goal", _lists(W.tx("goal_none")) and _lists(W.tx("n_two_results") % CW.card_name(K.S1)))
			_point(1)
			_confirm()
			var types: Array = _w.result.get("types", [])
			_expect("two revealed, one use spent; pick one", types.size() == 2 and _left() == 1 and _w.choice_keys.size() == 2
				and _says(W.tx("r_two") % [1, CW.type_name(&"battle"), CW.type_name(types[0]), CW.type_name(types[1]), 1]))
			_press(_w.end_key)
			_expect("planning can't end while the pair waits", _refused(R.W_PENDING))
			var kept := _w.keep_state()
			_press(_w.back_key)
			_open(JSON.parse_string(JSON.stringify(kept)))
			_expect("reopened: the same two wait", str(_w.trial.practice.pending().get("types", [])) == str(types)
				and _w.choice_keys.size() == 2 and _left() == 1)
			_w.choice_keys[1].grab_focus()
			_key("ui_accept")
			_expect("the second taken with the keyboard: 1 is %s now" % String(types[1]), _type_of(1) == String(types[1])
				and _w.choice_keys.is_empty())
			_press(_w.try_key)
			_walk_to_end()
			_expect("practice only: the verdict shown without a goal", _verdict() == W.tx("v_practice") % (W.tx("v_met") % [11, 8])
				and not bool(_w.trial.judge()["met"]))
		"battle_only":
			_sample(T.S_ONLY)
			_point(1)
			_expect("only the old type left: refused, no use spent", _refused(R.N_NO_CANDIDATE) and _left() == 2
				and _lists(W.tx("n_battle_only")))
		"special_only":
			_sample(T.S_SPECIAL)
			_point(1)
			_expect("special points only: refused, no use spent", _refused(R.N_SPECIAL) and _left() == 2)
		"build_fail":
			_sample(T.S_FAIL)
			_point(10)
			_confirm()
			_expect("10 drawn into a battle that can't be made: refused, said, no use spent, 10 still a chest",
				_refused(P.X_BUILD) and _says(W.tx("r_fail") % 10) and _left() == 2 and _type_of(10) == "chest")
		"pad_back":
			_key("ui_cancel")
			_expect("the pad's back closes the trial and gives the opener its focus back", _w.is_closed()
				and (_gone or _w.is_queued_for_deletion()) and _opener.has_focus())
