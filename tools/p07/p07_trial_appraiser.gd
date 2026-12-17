## P07-T14 trial "the last precheck" (nothing is saved, no real run is touched):
##     godot --path . --script res://tools/p07/p07_trial_appraiser.gd                  <- open the trial window, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_appraiser.gd -- --replay [--lang=zh|en]
##                                                                                     <- auto replay, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_appraiser.gd -- --replay --shot=<dir> [--lang=zh|en] [--size=1280x1000]
##                                                                                     <- same replay, one screenshot per step; --size sets the
##                                                                                        main window (default 1600x900; 1280x1000 = narrow)
##     godot --headless --path . --script res://tools/p07/p07_trial_appraiser.gd -- --table
##                                                                                     <- the samples and the A1 / A2 comparison
##                                                                                        tables (markdown) on stdout
## Every sample starts with two of the chapter's three prechecks spent on two other pieces, the appraisal unused; the
## table lists each piece's slots with L2-12's own legality ([method P07AppraiserCheck.slot_why]) and real candidates
## ([method P07AppraiserCheck.options], for the record only: the trial never shows them before a confirm). Every row
## runs its steps from the start ([method P07TrialAppraiser.run_steps]) and is judged against the start by
## [method P07TrialAppraiser.judge]. The replay picks slots with clicks and with the keyboard, is refused (another
## piece, a fixed slot, too many, no options, unloaded), confirms one slot then two, sends the same confirm twice,
## closes and reopens on the kept state, goes through every sample, the next chapter, unloading and a same-name
## piece, and checks the texts. Text size: PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = every row / step matched.
## Replay also checks the item uid counter, the global random stream and every file under user:// (logs and caches
## left out) are untouched, and that the window gives the opener its focus back.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_appraiser.gd")
const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const W := preload("res://ui/game/p07_trial_appraiser_window.gd")
const CW := preload("res://ui/game/p07_appraiser_check_window.gd")
const STEPS: Array[String] = ["start", "try", "pick_one", "cross", "fixed", "confirm_one", "hints_spent", "retry",
	"keys_two", "confirm_two", "callback_twice", "close_reopen", "swapped", "moved", "no_p2", "empty", "seen_one",
	"seen_again", "next_chapter", "unload", "swap_piece", "pad_back"]
const SEED := 20261217

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _size := Vector2i(1600, 900)
var _replay := false
var _w: P07TrialAppraiserWindow = null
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
		for row in T.A1 + T.A2:
			var m := T.misses(row)
			if not m.is_empty():
				bad += 1
				print("A1 MISMATCH ", row["name"], " → ", m)
		print(table())
		print("TABLE %s · A1 %d rows · A2 %d rows · %d mismatches" % ["OK" if bad == 0 else "FAIL", T.A1.size(),
			T.A2.size(), bad])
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
	_opener.text = "P07-T14"
	_opener.focus_mode = Control.FOCUS_ALL
	_host.add_child(_opener)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


func _open(kept: Dictionary = {}) -> void:
	_gone = false
	_opener.grab_focus()
	_w = P07TrialAppraiserWindow.open(_host, T.S_PAIR, kept)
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
		var path := "%s/p07_t14_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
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


## An arrow / tab / accept / back key, as the pad or the keyboard sends it
func _key(action: String) -> void:
	for down in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		_w.push_input(ev)


func _slot(uid: int, i: int) -> void:
	_press(_w.slot_keys.get("%d:%d" % [uid, i], null))


func _confirm() -> Dictionary:
	_press(_w.confirm_key)
	_print_right()
	return _w.result


func _clear() -> void:
	if not _w.cancel_key.disabled:
		_press(_w.cancel_key)


func _pick() -> Dictionary:
	return _w.state["pick"]


func _left() -> int:
	return R.left(_w.state["rec"])


func _focus_name() -> String:
	var f := _w.gui_get_focus_owner()
	return String(f.get_meta("key", "")) if f != null and f.has_meta("key") else ""


func _refused(why: String) -> bool:
	return _w.report_text().begins_with(W.tx("n_refused") % _w.why_text(why))


func _counts_hidden() -> bool:
	return (_w.result.is_empty() and not _w.report_text().contains(W.tx("r_head").split("%")[0])
		and not _w.report_text().contains(W.tx("r_slot").split("%s")[1].split("%d")[0]))


func _rows_match() -> bool:
	if _w.result.is_empty():
		return false
	var p := R.piece(_w.state["pieces"], int(_w.result["uid"]))
	for row in _w.result["rows"]:
		var i := int(row["slot"])
		if str(row["view"]) != str(R.view(String(p["id"]), p["rolls"], i)):
			return false
		if not _says(W.tx("r_slot") % [i, CW.roll_text(p["rolls"][i]), int(row["view"]["numeric"]),
				int(row["view"]["space"])]):
			return false
	return true


func _hints(codes: Array) -> bool:
	var want: Array[String] = []
	for k in codes.size():
		want.append(W.tx("h_n") % [mini(k + 1, 2), 2] + W.tx("h_" + String(codes[k])))
	return _w.hint_lines() == want


func _sample(at: String) -> void:
	_press(_w.sample_keys.get(at, null))


func _do(step: String) -> void:
	print("STEP %d/%d %s" % [_i + 1, STEPS.size(), step])
	match step:
		"start":
			_expect("opens on the trial; marked as practice; goal folded; nothing picked or confirmed",
				_w.title == W.tx("title") and _w._badge.text == W.tx("badge") and _w.sample() == T.S_PAIR
				and not _w.goal_open and _w.result.is_empty() and _w.refused.is_empty() and int(_pick()["uid"]) == 0)
			_expect("facts: chapter 1, 2 used, 1 left; appraisal not used; Two samples held; the two spent named",
				_w.list_text().contains(W.tx("f_chapter") % [1, 2, 1]) and _w.list_text().contains(W.tx("f_appraise")
				% CW.tx("st_")) and _w.list_text().contains(W.tx("f_p2") % [CW.card_name(R.P2), CW.card_rule(R.P2)])
				and _w.list_text().contains(W.tx("f_spent") % _w._join([W.tx("x_spent") % [_w.piece_name(T.U_MAIL),
				"0"], W.tx("x_spent") % [_w.piece_name(T.U_KITE), "1"]])))
			_expect("two same-name pieces, numbered: No.1 two slots to check, No.2 a fixed slot", _w.list_text().contains(
				_w.piece_name(T.U_SW1)) and _w.piece_name(T.U_SW1) == W.tx("piece_no") % [CW.item_name("bone_broadsword"), 1]
				and _w.slot_keys["1402:0"].text.ends_with(W.tx("st_fixed")) and _w.slot_keys["1401:1"].text.ends_with(W.tx("st_ok")))
			_expect("nothing picked: no category or count shown; focus on No.1's first slot", _says(W.tx("p_none"))
				and _counts_hidden() and _focus_name() == "slot:1401:0" and _w.cancel_key.disabled and _w.hint_key.disabled)
			var box := Rect2i(_w.position, _w.size)
			var seen := root.get_visible_rect()
			_expect("main window %s, seen as %s; the window (%s) sits inside what is seen" % [root.size, seen.size, box],
				root.size == _size and seen.encloses(Rect2(box)))
		"try":
			_press(_w.try_key)
			_expect("the goal opens; not tried yet", _w.goal_open and _w.list_text().contains(W.tx("goal"))
				and _w.verdict_line() == W.tx("v_untried") and not _w.hint_key.disabled)
		"pick_one":
			_slot(T.U_SW1, 0)
			_print_right()
			_expect("No.1 slot 0 picked: cost and what is left only", _pick() == {"uid": T.U_SW1, "slots": [0]}
				and _says(W.tx("p_pick") % [_w.piece_name(T.U_SW1), "0"]) and _says(W.tx("p_cost") % [1, 1, 0])
				and _counts_hidden() and _w.slot_keys["1401:0"].button_pressed)
		"cross":
			_slot(T.U_SW2, 1)
			_expect("a slot of No.2 now: refused on top (one piece a precheck); the selection stays",
				_refused(T.X_CROSS) and _pick() == {"uid": T.U_SW1, "slots": [0]})
		"fixed":
			_clear()
			_slot(T.U_SW2, 0)
			_expect("cleared; No.2's fixed slot refused", _refused(R.X_FIXED) and int(_pick()["uid"]) == 0)
		"confirm_one":
			_slot(T.U_SW1, 0)
			_confirm()
			_expect("one slot confirmed: shown with its categories and counts, as the rules give them", _rows_match()
				and (_w.result["rows"] as Array).size() == 1 and _says(W.tx("r_cost") % 0))
			_expect("one slot short, none left", _w.verdict_line() == W.tx("v_one") % _w.piece_name(T.U_SW1) and _left() == 0
				and _w.list_text().contains(W.tx("f_chapter") % [1, 3, 0]))
		"hints_spent":
			_press(_w.hint_key)
			_press(_w.hint_key)
			for line in _w.hint_lines():
				print("     ", line)
			_expect("hint 1: a precheck is missing; hint 2: two slots on one piece; no piece named; no third",
				_hints([T.H_CHECKS, T.H_SAME]) and _w.hint_key.disabled
				and not "\n".join(_w.hint_lines()).contains(CW.item_name("bone_broadsword")))
		"retry":
			_press(_w.reset_key)
			_expect("retry: the start again (1 left, nothing confirmed, no hint); the goal stays open", _left() == 1
				and _w.result.is_empty() and _w.hint_lines().is_empty() and _w.goal_open and _w.log_lines().is_empty())
		"keys_two":
			_w.slot_keys["1401:0"].grab_focus()
			_key("ui_accept")
			_key("ui_focus_next")
			var second := _focus_name()
			_key("ui_accept")
			_print_right()
			_expect("keyboard: accept picks slot 0, Tab goes to slot 1, accept picks it; focus kept through the refresh",
				second == "slot:1401:1" and _pick() == {"uid": T.U_SW1, "slots": [0, 1]} and _focus_name() == "slot:1401:1")
			_expect("two new slots, cost 1 (1 → 0); still no category or count", _says(W.tx("p_cost") % [2, 1, 0])
				and _counts_hidden())
		"confirm_two":
			_confirm()
			_expect("both slots shown as the rules give them; met", _rows_match() and (_w.result["rows"] as Array).size() == 2
				and _w.verdict_line() == W.tx("v_met") % _w.piece_name(T.U_SW1) and _left() == 0)
			_expect("hint off once met; the selection cleared", _w.hint_key.disabled and int(_pick()["uid"]) == 0)
		"callback_twice":
			var before := str(_w.state)
			var again := _w.confirm(_w.last_req)
			_expect("the same confirm again: the same result, nothing charged or counted again",
				bool(again.get("repeat", false)) and _says(W.tx("r_repeat")) and str(_w.state) == before
				and R.spent(_w.state["rec"], 1) == 3 and _w.log_lines().size() == 1)
		"close_reopen":
			var kept: Dictionary = _w.state.duplicate(true)
			_slot(T.U_SW2, 1)
			_press(_w.back_key)
			_expect("[Back] closes; the opener has its focus back", _w.is_closed() and _opener.has_focus())
			_open(kept)
			_expect("reopened on the kept state: the record stays (met, none left), the selection does not",
				int(_pick()["uid"]) == 0 and _left() == 0 and _w.log_lines().size() == 1
				and bool(T.judge(_w.state)["met"]) and _w.result.is_empty())
			_press(_w.try_key)
		"swapped":
			_sample(T.S_SWAPPED)
			_expect("order swapped: No.2 listed first, numbers follow the pieces", _w.sample() == T.S_SWAPPED
				and _w.state["order"][0] == T.U_SW2 and _w.list_text().find(_w.piece_name(T.U_SW2)) < _w.list_text().find(_w.piece_name(T.U_SW1)))
			_slot(T.U_SW1, 0)
			_slot(T.U_SW1, 1)
			_confirm()
			_expect("No.1 still the one: met", _w.verdict_line() == W.tx("v_met") % _w.piece_name(T.U_SW1))
		"moved":
			_sample(T.S_MOVED)
			_slot(T.U_SW1, 0)
			_expect("slots swapped: No.1's slot 0 is fixed now", _refused(R.X_FIXED))
			_slot(T.U_SW2, 0)
			_slot(T.U_SW2, 1)
			_confirm()
			_expect("No.2 two slots: met (the choice follows the piece)", _w.verdict_line() == W.tx("v_met") % _w.piece_name(T.U_SW2))
		"no_p2":
			_sample(T.S_NO_P2)
			_slot(T.U_SW1, 0)
			_slot(T.U_SW1, 1)
			_expect("without Two samples a second slot is refused; contrast, no goal", _refused(R.X_TOO_MANY)
				and _w.list_text().contains(W.tx("n_no_p2")) and _w.list_text().contains(W.tx("goal_none"))
				and _w.verdict_line() == W.tx("v_practice") % W.tx("v_untried") and _w.list_text().contains(W.tx("f_no_p2") % CW.card_name(R.P2)))
			_press(_w.hint_key)
			_press(_w.hint_key)
			_expect("hints: two new slots missing, one slot a precheck here", _hints([T.H_ONE, T.H_SINGLE]))
		"empty":
			_sample(T.S_EMPTY)
			_expect("the plates can't be appraised anyway: said in the note", _w.list_text().contains(W.tx("n_empty")))
			_expect("plate No.1: slots 0 and 1 have no legal replacement", _w.slot_keys["1411:0"].text.ends_with(W.tx("st_slot_empty"))
				and _w.slot_keys["1411:1"].text.ends_with(W.tx("st_slot_empty")) and _w.slot_keys["1411:2"].text.ends_with(W.tx("st_ok")))
			_slot(T.U_PL1, 0)
			_expect("refused: no legal replacement", _refused(R.X_SLOT_EMPTY))
			_slot(T.U_PL2, 0)
			_slot(T.U_PL2, 1)
			_confirm()
			_expect("plate No.2 two slots: met", _w.verdict_line() == W.tx("v_met") % _w.piece_name(T.U_PL2) and _rows_match())
		"seen_one":
			_sample(T.S_SEEN)
			_expect("No.1 slot 0 seen before; contrast note", _w.slot_keys["1401:0"].text.ends_with(W.tx("st_seen"))
				and _w.list_text().contains(W.tx("n_seen_one")))
			_slot(T.U_SW1, 0)
			_slot(T.U_SW1, 1)
			_expect("new + old: one new slot, still costs 1", _says(W.tx("p_cost") % [1, 1, 0]))
			_confirm()
			_expect("charged 1, none left; both slots shown; practice only, one slot short shown", _left() == 0
				and (_w.result["rows"] as Array).size() == 2 and _says(W.tx("r_cost") % 0)
				and _w.verdict_line() == W.tx("v_practice") % (W.tx("v_one") % _w.piece_name(T.U_SW1)))
		"seen_again":
			_slot(T.U_SW1, 0)
			_slot(T.U_SW1, 1)
			_expect("all seen now: a free look again even with none left", _says(W.tx("p_again")))
			_confirm()
			_expect("looked again: free, nothing new", _says(W.tx("r_again")) and R.spent(_w.state["rec"], 1) == 3
				and _w.log_lines()[-1].ends_with(W.tx("log_again")))
		"next_chapter":
			_sample(T.S_PAIR)
			_slot(T.U_SW1, 0)
			_confirm()
			_press(_w.next_key)
			_expect("next chapter: 3 prechecks back; No.1 slot 0 still seen", _w.list_text().contains(W.tx("f_chapter") % [2, 0, 3])
				and _w.slot_keys["1401:0"].text.ends_with(W.tx("st_seen")))
			_slot(T.U_SW1, 0)
			_slot(T.U_SW1, 1)
			_confirm()
			_expect("chapter 2's precheck does not count for the trial", _w.verdict_line() == W.tx("v_one") % _w.piece_name(T.U_SW1)
				and _left() == 2)
			_press(_w.hint_key)
			_expect("hint: only chapter 1 counts", _hints([T.H_CHAPTER]))
		"unload":
			_press(_w.reset_key)
			_slot(T.U_SW1, 0)
			_press(_w.piece_keys[T.U_SW1]["unload"])
			_expect("unloaded: the selection goes; marked unloaded", int(_pick()["uid"]) == 0
				and _w.list_text().contains(_w.piece_name(T.U_SW1) + W.tx("x_gone")))
			_slot(T.U_SW1, 0)
			_expect("an unloaded piece can't be prechecked", _refused(R.X_GONE))
			_press(_w.piece_keys[T.U_SW1]["unload"])
			_expect("put back: carried again", not _w.list_text().contains(W.tx("x_gone")))
		"swap_piece":
			_slot(T.U_SW1, 0)
			_press(_w.piece_keys[T.U_SW1]["swap"])
			var nu := T.U_SW1 + T.SWAP_UID
			_expect("a same-name piece in its place, No.3; the selection goes", _w.state["order"][0] == nu
				and _w.piece_name(nu) == W.tx("piece_no") % [CW.item_name("bone_broadsword"), 3] and int(_pick()["uid"]) == 0
				and not _w.list_text().contains(_w.piece_name(T.U_SW1)))
			_slot(nu, 0)
			_slot(nu, 1)
			_confirm()
			_expect("No.3 two slots: met", _w.verdict_line() == W.tx("v_met") % _w.piece_name(nu))
		"pad_back":
			_key("ui_cancel")
			_expect("the pad's back closes the trial and gives the opener its focus back", _w.is_closed()
				and (_gone or _w.is_queued_for_deletion()) and _opener.has_focus())


static func _affs(p: Dictionary) -> String:
	var out := PackedStringArray()
	for r in p["rolls"]:
		out.append(String((r as Dictionary)["id"]))
	return "[" + ", ".join(out) + "]"


static func _ints(a: Array) -> String:
	var out := PackedStringArray()
	for v in a:
		out.append(str(v))
	return "+".join(out) if out.size() > 0 else "—"


static func _step(st: Array) -> String:
	match String(st[0]):
		"slot":
			return "点 %d 的 %d 槽" % [int(st[1]), int(st[2])]
		"pick":
			return "换到 %d" % int(st[1])
		"confirm":
			return "确认"
		"stale":
			return "按旧版本确认"
		"raw":
			return "直接请求 %d %s" % [int(st[1]), str(st[2])]
		"cancel":
			return "取消"
		"reset":
			return "重试"
		"next":
			return "到下一章"
		"unload":
			return "卸下 %d" % int(st[1])
		"back":
			return "放回 %d" % int(st[1])
		"replace":
			return "%d 换成同名另一件" % int(st[1])
		"reopen":
			return "关窗再开"
	return str(st)


static func table() -> String:
	var out := PackedStringArray()
	out.append("**样本**（编号 = 演练 uid；号 = 同名两件的编号；每槽：当前词条 · 原规则判定 · 真实候选，只给验收看，窗口确认前不露）")
	out.append("")
	out.append("| 样本 | 列表顺序 | 持有 | 件 | 号 | 词条 | 每槽 | 已查过 | 鉴定资格 | 能达标的件 |")
	out.append("|---|---|---|---|---|---|---|---|---|---|")
	for name in T.ORDER:
		var s := T.fresh(name)
		for u in s["order"]:
			var p := T.piece(s, int(u))
			var slots := PackedStringArray()
			for i in (p["rolls"] as Array).size():
				var why := R.slot_why(p, i)
				var ok: Array = R.options(String(p["id"]), p["rolls"], i)["ok"]
				slots.append("%d %s · %s · %s" % [i, String((p["rolls"][i] as Dictionary)["id"]),
					"可查" if why == R.X_OK else why, "/".join(PackedStringArray(ok)) if ok.size() > 0 else "无"])
			out.append("| %s | %s | %s | %d %s | %s | %s | %s | %s | %s | %s |" % [name, _ints(s["order"]),
				_ints(s["held"]) if (s["held"] as Array).size() > 0 else "无 08P2", int(u), String(p["id"]),
				str(int(p["no"])) if int(p["no"]) > 0 else "—", _affs(p), "<br>".join(slots),
				_ints(R.seen_slots(s["rec"], int(u))), "有" if P07AppraiserCheckAppraise.piece_why(p) == R.X_OK
					else P07AppraiserCheckAppraise.piece_why(p), str(T.want(name)) if int(u) == T.want(name) else ""])
	out.append("")
	out.append("**A1 对照**（每行从初态起按步骤走；判定 = 与初态比：同一实例新增的槽、扣次、鉴定状态与每件鉴定资格）")
	out.append("")
	_rows(out, T.A1)
	out.append("")
	out.append("**A2 对照**（1 号已看一槽、到下一章、卸下与放回、换成同名另一件、关窗再开；只算第 1 章；剩余 = 第 1 章的）")
	out.append("")
	_rows(out, T.A2)
	return "\n".join(out)


static func _rows(out: PackedStringArray, list: Array) -> void:
	out.append("| 行 | 样本 | 步骤 | 拒绝 | 新增最多的件 | 新增的槽 | 扣次 | 剩余 | 鉴定保留 | 差距 | 达标 |")
	out.append("|---|---|---|---|---|---|---|---|---|---|---|")
	for row in list:
		var ran := T.run_steps(row["steps"], String(row["sample"]))
		var steps := PackedStringArray()
		for st in row["steps"]:
			steps.append(_step(st))
		var flow := " → ".join(steps) if steps.size() > 0 else "（不动）"
		if String(ran["refused"]) != "":
			out.append("| %s | %s | %s | %s | — | — | — | — | — | — | — |" % [row["name"], row["sample"], flow,
				ran["refused"]])
			continue
		var j := T.judge(ran["state"])
		var news: Array = (j["new"] as Dictionary).get(int(j["uid"]), [])
		out.append("| %s | %s | %s | — | %s | %s | %d | %d | %s | %s | %s |" % [row["name"], row["sample"], flow,
			str(int(j["uid"])) if int(j["uid"]) > 0 else "—", _ints(news), int(j["charged"]), int(j["left"]),
			"是" if bool(j["kept"]) else "否", String(j["gap"]) if String(j["gap"]) != "" else "—",
			"是" if bool(j["met"]) else "否"])
