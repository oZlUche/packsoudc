## P07-T24 keep the commission goods, open at 45% (nothing is saved, no real run is touched):
##     godot --path . --script res://tools/p07/p07_trial_loadhide.gd                  <- open the trial window, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_loadhide.gd -- --replay [--lang=zh|en]
##                                                                                 <- auto replay through the window, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_loadhide.gd -- --replay --shot=<dir> [--lang=zh|en] [--size=1280x1000]
##                                                                                 <- same replay, one screenshot per step; --size sets the
##                                                                                    main window (default 1600x900; 1280x1000 = narrow)
##     godot --headless --path . --script res://tools/p07/p07_trial_loadhide.gd -- --table
##                                                                                 <- A1 / A2 tables (markdown) on stdout
## Every row is a load of the sample bag measured by L2-17's own hide_pct / fresh / chance; the first hit replays use
## L2-17's foe with a fixed sample. Text size: PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = the tables were written /
## every replay step matched, and the item uid counter, the global random stream and every file under user:// (logs
## and caches left out) are as before; the replay also checks the opener gets its focus back.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_loadhide.gd")
const W := preload("res://ui/game/p07_trial_loadhide_window.gd")
const LT := preload("res://tools/p07/p07_andreus_combos.gd")

const SEED := 20261224
const STEPS: Array[String] = ["start", "try", "keyboard_cell", "keep_back", "confirm_as_is", "locked", "hints", "back_out",
	"light", "confirm_light", "roll_44", "roll_again", "roll_45", "back_light", "unload_last", "unload_a", "unload_b",
	"retry", "swapped", "close", "reopen", "pad_back"]

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _size := Vector2i(1600, 900)
var _replay := false
var _w: P07TrialLoadHideWindow = null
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


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if not opts.has("table"):
		_window(opts)
		return
	var files := LT.user_files()
	var uid0 := ItemInstance._next_uid
	seed(SEED)
	var want := randi()
	seed(SEED)
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := LT.user_files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


static func _loads(s: Dictionary) -> Array:
	return [["原样全带", s], ["只换轻件", T.swap_light(s)["state"]], ["只卸最后一件", T.toggle(s, T.U_LAST)["state"]],
		["只卸 A，仍有 B", T.toggle(s, T.U_A)["state"]], ["只卸 B，仍有 A", T.toggle(s, T.U_B)["state"]],
		["A、B 都卸", T.toggle(T.toggle(s, T.U_A)["state"], T.U_B)["state"]],
		["换轻件并卸 B", T.toggle(T.swap_light(s)["state"], T.U_B)["state"]]]


static func _held_names(p: Dictionary) -> String:
	var names := {T.U_FIXED: "固定", T.U_A: "A", T.U_B: "B", T.U_LAST: "轻件" if bool(p["light"]) else "普通件"}
	var out: PackedStringArray = []
	for uid in p["held"]:
		out.append(String(names[uid]))
	return "、".join(out)


static func table() -> String:
	var out: PackedStringArray = []
	for sample in T.ORDER_SAMPLES:
		var s := T.fresh(sample)
		out.append("### 样本 %s（A 在 %s，B 在 %s）\n" % [sample, s["items"][T.U_A]["cells"][0], s["items"][T.U_B]["cells"][0]])
		out.append("| 从原样开始 | 带着 | 实重 | 空格 | 空格项 | 负重项 | 躲藏常驻 | 层数 | 首轮合计 | 判定 |")
		out.append("|---|---|---:|---:|---:|---:|---:|---:|---:|---|")
		for row in _loads(s):
			var c: Dictionary = T.confirm(row[1])["state"]
			var p: Dictionary = c["locked"]
			out.append("| %s | %s | %d | %d | %d | %d | %d%% | %d | %d%% | %s |" % [row[0], _held_names(p),
				p["weight"], p["cells"], p["by_cells"], p["by_load"], p["hide"], p["layers"], p["pct"], T.gap_text(c)])
		out.append("")
	out.append("### 提示（原样确认后）\n")
	var c0: Dictionary = T.confirm(T.fresh())["state"]
	out.append("1. " + T.hint(c0, 1))
	out.append("2. " + T.hint(c0, 2) + "\n")
	out.append("### A2 · 45% 快照上的第一次来袭（损失 6）\n")
	out.append("| 取样 | 闪过 | 层数 | 下次 | 实损 | 重发同一事件 |")
	out.append("|---:|---|---|---:|---:|---|")
	var snap: Dictionary = T.confirm(T.swap_light(T.fresh())["state"])["state"]
	for n in [44, 45]:
		var r := T.first_hit(snap, n)
		var again := T.first_hit(snap, n, 6, "t24:foe1", r["state"])
		out.append("| %d | %s | %d → %d | %d%% | %d | 重放 %s，层数 %d |" % [n, "是" if r["res"]["dodged"] else "否", r["res"]["layers_before"],
			r["res"]["layers_after"], r["res"]["next"], r["res"]["loss"], again["res"]["replay"], again["res"]["layers_after"]])
	out.append("\n### A2 · 边界样本（不替代原题）\n")
	out.append("| 样本 | 给的格 | 有效空格 | 空格项 | 负重项 | 躲藏 | 层数 | 首轮 |")
	out.append("|---|---:|---:|---:|---:|---:|---:|---:|")
	for r in T.boundary():
		var m: Dictionary = r["m"]
		out.append("| %s | %d | %d | %d | %d | %d%% | %d | %d%% |" % [r["name"], r["cells_in"], m["cells"], m["by_cells"], m["by_load"], m["hide"], m["layers"], m["pct"]])
	return "\n".join(out)


#region window and replay
func _window(opts: Dictionary) -> void:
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
	_opener.text = "P07-T24"
	_opener.focus_mode = Control.FOCUS_ALL
	_host.add_child(_opener)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


func _open() -> void:
	_gone = false
	_opener.grab_focus()
	_w = P07TrialLoadHideWindow.open(_host)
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
		_files0 = LT.user_files()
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
		var path := "%s/p07_t24_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_i += 1
	return false


func _end() -> void:
	_expect("item uid counter untouched", ItemInstance._next_uid == _uid0)
	_expect("global random stream untouched", randi() == _rand0)
	_expect("files under user:// untouched (%d before)" % _files0.size(), LT.user_files() == _files0)
	_mute(false)
	print("REPLAY %s · %d steps · %d mismatches" % ["OK" if _bad == 0 else "FAIL", STEPS.size(), _bad])
	finish(0 if _bad == 0 else 1)


func _expect(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("   %s %s" % ["ok " if ok else "BAD", what])


func _press(nm: String) -> void:
	var b := _w.find_key(nm)
	if nm == "confirm":
		b = _w.confirm_key
	elif nm == "back_out":
		b = _w.back_out_key
	if b != null and is_instance_valid(b) and not b.disabled:
		b.pressed.emit()
	else:
		_expect("key %s on screen and enabled" % nm, false)


## An arrow / accept / back key, as the pad or the keyboard sends it
func _key(action: String) -> void:
	for down in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		_w.push_input(ev)


func _focus_name() -> String:
	var f := _w.gui_get_focus_owner()
	return String(f.get_meta("key", "")) if f != null and f.has_meta("key") else ""


func _pct() -> int:
	return int(T.preview(_w.state)["pct"])


func _print_right() -> void:
	for line in _w.report_text().split("\n"):
		print("     ", line)


func _refused(why: String) -> bool:
	return _w.report_text().begins_with(W.tx("n_refused") % _w.why_text(why))


func _do(step: String) -> void:
	print("STEP %d/%d %s" % [_i + 1, STEPS.size(), step])
	match step:
		"start":
			_expect("opens on the trial, goal folded, preview 44%, nothing judged, focus on A's cell",
				_w.sample() == T.S_BASE and not _w.goal_open and _pct() == 44 and _w.verdict_line() == "" and _focus_name() == "cell:0,1"
				and _w.report_text().contains(W.tx("preview")))
		"try":
			_press("try")
			_expect("the goal is shown; still a preview", _w.goal_open and _w.list_text().contains(T.text("goal", _lang)) and _w.verdict_line() == "")
			_w.find_key("cell:0,1").grab_focus()
		"keyboard_cell":
			_key("ui_accept")
			_expect("A unloaded by the keyboard: 46% preview, A off, focus kept", _pct() == 46 and not T.held(_w.state, T.U_A) and _focus_name() == "cell:0,1")
		"keep_back":
			_key("ui_accept")
			_expect("A kept again: 44%", _pct() == 44 and T.held(_w.state, T.U_A))
		"confirm_as_is":
			_press("confirm")
			_expect("confirmed as is: 44%, 1 short", _w.verdict_line() == T.text("g_pct", _lang) % [44, 1])
		"locked":
			_w.press_cell(Vector2i(2, 1))
			_expect("after the confirm the load is locked", _w.report_text().begins_with(W.tx("n_refused") % W.tx("why_locked")) and T.held(_w.state, T.U_LAST))
		"hints":
			_w.hint()
			_w.hint()
			_expect("two hints: the rule, then 23/48 and 24/48", _w.hint_lines().size() == 2 and _w.hint_lines()[1].ends_with(T.hint(_w.state, 2, _lang)))
		"back_out":
			_press("back_out")
			_expect("choose again: no verdict, the load as it was", _w.verdict_line() == "" and _w.state["locked"].is_empty() and _pct() == 44)
		"light":
			_press("light")
			_expect("the light piece: 45% preview", _pct() == 45)
		"confirm_light":
			_press("confirm")
			_expect("confirmed: met at 45%, the hit keys appear", T.judge(_w.state)["met"] and _w.verdict_line() == T.text("met", _lang) % 45 and _w.find_key("roll:44") != null)
		"roll_44":
			_press("roll:44")
			_expect("sample 44: dodged, 5 → 2 layers, next 30%", bool(_w.hit["dodged"]) and int(_w.hit["layers_after"]) == 2 and int(_w.hit["next"]) == 30)
		"roll_again":
			_press("again")
			_expect("the same event again: no more layers lost", bool(_w.hit["replay"]) and int(_w.hit["layers_after"]) == 2 and _w.report_text().contains(W.tx("hit_replay")))
		"roll_45":
			_press("roll:45")
			_expect("sample 45 from the same snapshot: loss 6, still 5 layers, next 45%; the goal still met", not bool(_w.hit["dodged"])
				and int(_w.hit["loss"]) == 6 and int(_w.hit["layers_after"]) == 5 and int(_w.hit["next"]) == 45 and T.judge(_w.state)["met"])
		"back_light":
			_press("back_out")
			_press("light")
			_expect("back out and swap back: 44%, the hit cleared", _pct() == 44 and _w.hit.is_empty())
		"unload_last":
			_w.press_cell(Vector2i(2, 1))
			_press("confirm")
			_expect("only the last piece off: 46%, met", T.judge(_w.state)["met"] and int(_w.state["locked"]["pct"]) == 46)
			_press("back_out")
			_w.press_cell(Vector2i(2, 1))
		"unload_a":
			_w.press_cell(Vector2i(0, 1))
			_press("confirm")
			_expect("only A off (B still there): 46% but the goods is missing", _w.verdict_line() == T.text("g_goods", _lang))
			_press("back_out")
			_w.press_cell(Vector2i(0, 1))
		"unload_b":
			_w.press_cell(Vector2i(1, 1))
			_press("confirm")
			_expect("only B off: 46%, met", T.judge(_w.state)["met"])
		"retry":
			_w.reset()
			_w.reset()
			_expect("two retries: the start each time, no hint or refusal", _w.state == T.fresh() and _w.hint_level == 0 and _w.refused == "")
		"swapped":
			_w.pick_sample(T.S_SWAPPED)
			_w.press_cell(Vector2i(0, 1))
			_press("confirm")
			_expect("swapped: (0,1) is now B; unloading it keeps A, met", T.judge(_w.state)["met"] and T.held(_w.state, T.U_A))
		"close":
			if _w != null and not _w.is_closed():
				_w.close_window()
				_expect("closed: the opener has its focus back", _opener.has_focus())
		"reopen":
			_open()
			_expect("reopened: a fresh start", _w.state == T.fresh() and _w.refused == "" and not _w.goal_open and _w.hit.is_empty())
		"pad_back":
			_key("ui_cancel")
			_expect("the pad's back closes it; the opener has its focus back", _w.is_closed() and _opener.has_focus())
#endregion
