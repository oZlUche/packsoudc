## P07-T30 one appraisal shows two, and the original stays (nothing is saved, no real run is touched):
##     godot --path . --script res://tools/p07/p07_trial_drawtwo.gd                   <- open the challenge, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_drawtwo.gd -- --replay [--lang=zh|en]
##                                                                               <- auto replay through the window, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_drawtwo.gd -- --replay --shot=<dir> [--lang=zh|en] [--size=1280x1000]
##                                                                               <- same replay, one screenshot per step (1280x1000 = narrow)
##     godot --headless --path . --script res://tools/p07/p07_trial_drawtwo.gd -- --table
##                                                                               <- A1's tables (markdown) on stdout
## Rows come from L2-12's practice with 08S2 held (its pieces, its seed). Exit 0 = the tables were written and the item
## uid counter, the global random stream and every file under user:// are as before.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_drawtwo.gd")
const PT := preload("res://tools/p07/p07_appraiser_check.gd")

const SEED := 20261230


const W := preload("res://ui/game/p07_trial_drawtwo_window.gd")
const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")
const STEPS: Array[String] = ["start", "pick_a", "preview_back", "b_slot2", "esc_back", "pick_a_again", "reveal", "back_shown",
	"chapter_wait", "read_back", "keep", "reopen", "next_chapter", "restart", "take_first", "hints", "no_card", "close"]

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _size := Vector2i(1600, 900)
var _replay := false
var _w: P07TrialDrawtwoWindow = null
var _opened := false
var _host: Control = null
var _uid0 := 0
var _frames := 0
var _i := 0
var _bad := 0
var _rand0 := 0
var _files0 := {}
var _mem := {}


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if not opts.has("table"):
		_window(opts)
		return
	var files := PT.user_files()
	var uid0 := ItemInstance._next_uid
	seed(SEED)
	var want := randi()
	seed(SEED)
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := PT.user_files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


static func table() -> String:
	var lines: Array[String] = ["## 两把同名剑每个槽的预览（只看，不抽、不扣）", "",
		"| 件 | 槽 | 原条 | 合法数 | 合法备选 | 能否揭晓两条 |", "|---|---|---|---|---|---|"]
	for r in T.table():
		lines.append("| %s | %d | %s | %d | %s | %s |" % [r["key"], int(r["slot"]) + 1, r["orig"], int(r["legal"]),
			", ".join(r["ids"]), "可以" if String(r["why"]) == "" else String(r["why"])])
	var s := T.fresh()
	var pv: Dictionary = T.preview(T.select(s, T.uid_of(s, T.SW_A), 0)["state"])
	lines.append_array(["", "## sw_a 第 1 槽：首抽概率与入选两条的概率（分开列）", "", "| 备选 | 类别 | 首抽 | 入选两条 |", "|---|---|---|---|"])
	for row in pv["rows"]:
		lines.append("| %s | %s | %.1f%% | %.1f%% |" % [row["id"], row["cat"], float(row["p"]) * 100.0, float(row["two"]) * 100.0])
	lines.append_array(["", "## 同一起点的三种结局（sw_a 第 1 槽）", "", "| 选择 | 揭晓的两条 | 处理后词条 | 加工次数 | 达成 |", "|---|---|---|---|---|"])
	var names := {T.KEEP: "保留原条", 0: "采用第一条", 1: "采用第二条"}
	for e in T.endings():
		lines.append("| %s | %s | %s | %d | %s |" % [names[int(e["k"])], ", ".join(e["shown"]), ", ".join(e["after"]), int(e["proc"]),
			"是" if bool(e["met"]) else "否"])
	return "\n".join(lines)


#region the window and its replay
func _window(opts: Dictionary) -> void:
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
	var sz := String(opts.get("size", ""))
	if sz.contains("x"):
		_size = Vector2i(int(sz.get_slice("x", 0)), int(sz.get_slice("x", 1)))
	root.size = _size
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_host)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


func _open() -> void:
	_uid0 = ItemInstance._next_uid
	_files0 = PT.user_files()
	if _replay:
		_mute(true)
	seed(SEED)
	_rand0 = randi()
	seed(SEED)
	_w = P07TrialDrawtwoWindow.open(_host)
	if not _replay:
		_w.tree_exited.connect(func(): finish(0))


func _mute(on: bool) -> void:
	var audio := root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not on)


func tick(_delta: float) -> bool:
	if _host == null:
		return false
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
		if _shot == "" or STEPS[_i] == "close":
			_i += 1
	elif _shot != "" and _frames % gap == 8 and _i < STEPS.size():
		var path := "%s/p07_t30_%s_%s_%dx%d_%02d_%s.png" % [_shot, _lang, _tier, _size.x, _size.y, _i + 1, STEPS[_i]]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_i += 1
	return false


func _end() -> void:
	_expect("item uid counter untouched", ItemInstance._next_uid == _uid0)
	_expect("global random stream untouched", randi() == _rand0)
	_expect("files under user:// untouched", PT.user_files() == _files0)
	_mute(false)
	print("REPLAY %s · %d steps · %d mismatches" % ["OK" if _bad == 0 else "FAIL", STEPS.size(), _bad])
	finish(0 if _bad == 0 else 1)


func _expect(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("   %s %s" % ["ok " if ok else "BAD", what])


func _do(step: String) -> void:
	var w := _w
	var ua := T.uid_of(w.st, T.SW_A)
	var ub := T.uid_of(w.st, T.SW_B)
	print("%02d %s" % [_i + 1, step])
	match step:
		"start":
			_expect("marked practice only; two same-named swords tagged A / B", w._badge.text == W.tx("badge")
				and (w.piece_keys[ua] as Button).text.ends_with("A") and (w.piece_keys[ub] as Button).text.ends_with("B"))
			_mem["rec"] = T.practice_of(w.st).record.duplicate(true)
		"pick_a":
			w.select(ua)
			_expect("A slot 1 previewed: original, 3 legal, 1 left, first draw and among-two apart", w.report_text().contains(W.tx("legal") % 3)
				and w.report_text().contains(W.tx("left") % 1) and T.practice_of(w.st).record == _mem["rec"])
		"preview_back":
			w.back()
			_expect("back: free, nothing selected", (w.st["sel"] as Dictionary).is_empty() and T.practice_of(w.st).record == _mem["rec"])
		"b_slot2":
			w.select(ub)
			w.pick_slot(1)
			w.reveal()
			_expect("B slot 2: one legal, cannot make two, nothing spent", w.message == W.why_text(A.X_S2_FEW) and T.practice_of(w.st).record == _mem["rec"])
		"esc_back":
			var ev := InputEventAction.new()
			ev.action = "ui_cancel"
			ev.pressed = true
			w._input(ev)
			_expect("Esc backs out of the preview", (w.st["sel"] as Dictionary).is_empty() and not w.is_closed())
		"pick_a_again":
			w.select(ua)
			_expect("A slot 1 again", int(w.st["sel"]["slot"]) == 0)
		"reveal":
			w.reveal()
			_mem["shown"] = A.shown(T.practice_of(w.st).record).duplicate(true)
			_expect("two different revealed, the appraisal spent, three choices", (_mem["shown"] as Array).size() == 2
				and A.used(T.practice_of(w.st).record) and w.choice_keys.size() == 3)
		"back_shown":
			w.back()
			_expect("back after the reveal chooses nothing", T.phase(w.st) == T.X_SHOWN and w.message == W.tx("no_pending"))
		"chapter_wait":
			w.next_chapter()
			_expect("no chapter change while two wait", w.message == W.why_text(A.X_PENDING) and T.practice_of(w.st).chapter() == 1)
		"read_back":
			w.read_back()
			_expect("read back: same piece, same two in order", A.shown(T.practice_of(w.st).record) == _mem["shown"] and w.message == W.tx("read_ok"))
		"keep":
			w.choose(T.KEEP)
			_mem["saved"] = w.st.duplicate(true)
			_expect("kept the original: goal met, piece as at the start", bool(T.judge(w.st)["met"]))
		"reopen":
			w.close_window()
			_w = P07TrialDrawtwoWindow.open(_host, T.S_TRIAL, T.read_back(_mem["saved"])["state"])
			_expect("closed and opened again with the saved state: still met", _w != w and bool(T.judge(_w.st)["met"]))
		"next_chapter":
			w.next_chapter()
			_expect("chapter 2: the appraisal not given back", T.practice_of(w.st).chapter() == 2 and w.list_text().contains(W.tx("g_pieces") % [2, 0]))
		"restart":
			w.restart()
			_expect("start over: one appraisal again", not A.used(T.practice_of(w.st).record))
		"take_first":
			w.select(ua)
			w.reveal()
			w.choose(0)
			_expect("the first taken: one processing, goal not met", not bool(T.judge(w.st)["met"]) and String(T.judge(w.st)["gap"]) == T.G_TOOK)
		"hints":
			w.show_hint(1)
			w.show_hint(2)
			_expect("hint 1: the affix changed; hint 2: spent at the reveal", w.report_text().contains(T.text("h_took", _lang)) and w.report_text().contains(T.text("h_count", _lang)))
		"no_card":
			w.pick_sample(T.S_NO_CARD)
			w.select(ua)
			w.reveal()
			_expect("no card: refused, no goal", w.message == W.why_text("not_held") and w.list_text().contains(T.text("no_goal", _lang)))
		"close":
			w.close_window()
			_expect("closed", w.is_closed())
#endregion
