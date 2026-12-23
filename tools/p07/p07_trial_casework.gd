## P07-T27 the fewest Case the Mark for a 90% second hand (nothing is saved, no real run is touched):
##     godot --path . --script res://tools/p07/p07_trial_casework.gd                  <- open the trial window, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_casework.gd -- --replay [--lang=zh|en]
##                                                                               <- auto replay through the window, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_casework.gd -- --replay --shot=<dir> [--lang=zh|en] [--size=1280x1000]
##                                                                               <- same replay, one screenshot per step; --size sets the
##                                                                                  main window (default 1600x900; 1280x1000 = narrow)
##     godot --headless --path . --script res://tools/p07/p07_trial_casework.gd -- --table
##                                                                               <- A1's tables (markdown) on stdout
## Every row is a run of the trial on L2-15's E1 pool (its batch, its seed): first hand, the first offered thing, the
## second hand confirmed. Text size: PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = the tables were written / every
## replay step matched, and the item uid counter, the global random stream and every file under user:// (logs and
## caches left out) are as before; the replay also checks the opener gets its focus back.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_casework.gd")
const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")
const PT := preload("res://tools/p07/p07_theft_pool.gd")
const W := preload("res://ui/game/p07_trial_casework_window.gd")

const SEED := 20261227
const STEPS: Array[String] = ["start", "try", "keyboard_case", "steal_one", "busy", "resend", "pick_one", "quote", "confirm",
	"pick_two", "third", "read_back", "stale", "other_foe", "foe_back", "retry", "empty", "short", "hint_one", "hint_two", "spent",
	"plain", "roll89", "roll90", "close", "reopen", "pad_back"]

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _size := Vector2i(1600, 900)
var _replay := false
var _w: P07TrialCaseworkWindow = null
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
	var out: Array[String] = []
	out.append("目标：%s；同一敌人 E1、同一批次、同一种子 %d，3 次机会，无眼力、无标记。\n" % [T.text("goal"), T.base_seed()])
	for sample in [T.S_INSIGHT, T.S_PLAIN]:
		out.append("### 样本 %s（%s）\n" % [sample, "目标有洞察" if T.insight_of(sample) else "目标无洞察，对照"])
		out.append("| 踩点 | 第一手 | 第一件 | 第二手报价 | 回执成功率 | 偷到 | 余量 | 判定 |")
		out.append("|---:|---:|---|---:|---:|---|---:|---|")
		for n in T.MAX_CASE + 1:
			var p := T.plan(sample, n)
			var s: Dictionary = p["state"]
			out.append("| %d | %d%% | %s | %d%% | %d%% | %s | %d | %s |" % [n, H.pct(1, n, T.insight_of(sample)),
				T.item_name(s, String(p["first"])), p["quote"], p["pct"], "是" if p["hit"] else "否（照扣 1）", p["left"],
				T.gap_text(s)])
		out.append("")
	var short: Dictionary = T.plan(T.S_INSIGHT, 1)["state"]
	var spent: Dictionary = T.plan(T.S_INSIGHT, 3)["state"]
	out.append("提示（1 份踩点时）：一 %s；二 %s\n" % [T.hint(short, 1), T.hint(short, 2)])
	out.append("提示（3 份踩点时）：一 %s；二 %s\n" % [T.hint(spent, 1), T.hint(spent, 2)])
	out.append("最少份数：有洞察 %d，无洞察 %s（最高 %d%%）" % [T.fewest(true), "无" if T.fewest(false) < 0 else str(T.fewest(false)),
		H.pct(2, T.MAX_CASE, false)])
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
	_opener.text = "P07-T27"
	_opener.focus_mode = Control.FOCUS_ALL
	_host.add_child(_opener)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


func _open() -> void:
	_gone = false
	_opener.grab_focus()
	_w = P07TrialCaseworkWindow.open(_host)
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
		_files0 = PT.user_files()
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
		var path := "%s/p07_t27_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_i += 1
	return false


func _end() -> void:
	_expect("item uid counter untouched", ItemInstance._next_uid == _uid0)
	_expect("global random stream untouched", randi() == _rand0)
	_expect("files under user:// untouched (%d before)" % _files0.size(), PT.user_files() == _files0)
	_mute(false)
	print("REPLAY %s · %d steps · %d mismatches" % ["OK" if _bad == 0 else "FAIL", STEPS.size(), _bad])
	finish(0 if _bad == 0 else 1)


func _expect(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("   %s %s" % ["ok " if ok else "BAD", what])


func _press(nm: String) -> void:
	var b := _w.find_key(nm) if not nm.begins_with("sample:") else _w.sample_keys.get(nm.substr(7), null) as Button
	if b != null and is_instance_valid(b) and not b.disabled:
		b.pressed.emit()
	else:
		_expect("key %s on screen and enabled" % nm, false)


## QA-Trial-Viewport T27: under --headless the engine leaves a popup_centered sub-window at 1x1, so the
## window's scaled content transform is singular and push_input reports det == 0. Give the window the size
## open() asked for (same formula); a window that already has a real size (graphics run) is left alone.
func _fit() -> void:
	if _keys_ok():
		return
	var avail := Vector2(_host.get_viewport().get_visible_rect().size)
	var d := Vector2(W.DESIGN)
	_w.size = Vector2i(d * minf(1.0, minf(avail.x / d.x, avail.y / d.y) * 0.94))
	_w.position = Vector2i((avail - Vector2(_w.size)) * 0.5)


## Keys only go in through an invertible window transform
func _keys_ok() -> bool:
	return _w.size.x > 1 and _w.size.y > 1 and _w.get_final_transform().determinant() != 0.0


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


func _left() -> int:
	return int(_w.state["left"])


func _print_right() -> void:
	for line in _w.report_text().split("\n"):
		print("     ", line)


func _refused(why: String) -> bool:
	return _w.report_text().begins_with(W.tx("n_refused") % _w.why_text(why))


func _pick_first() -> void:
	_press("pick:" + String(T.offer(_w.state)[0]))


## Copies, first hand, its pick, the second hand confirmed (and its pick when it lands)
func _run(n: int) -> void:
	_press("case:%d" % n)
	_press("steal")
	_pick_first()
	_press("steal")
	if not T.offer(_w.state).is_empty():
		_pick_first()


func _do(step: String) -> void:
	print("STEP %d/%d %s" % [_i + 1, STEPS.size(), step])
	match step:
		"start":
			_expect("opens on the trial, goal folded, insight told, 3/3, 0 copies, the first hand at 100%",
				_w.sample() == T.S_INSIGHT and not _w.goal_open and _left() == 3 and int(_w.state["case"]) == 0
				and _w.list_text().contains(W.tx("insight_on")) and _w.list_text().contains(W.tx("rate") % [1, 100]) and _w.verdict_line() == "")
			_expect("focus on the steal", _focus_name() == "steal")
		"try":
			_press("try")
			_expect("the goal is shown; nothing met before the second hand", _w.goal_open and _w.list_text().contains(T.text("goal", _lang))
				and _w.verdict_line() == T.text("untried", _lang))
			_w.find_key("case:2").grab_focus()
		"keyboard_case":
			_key("ui_accept")
			_expect("2 copies by the keyboard, focus kept on it", int(_w.state["case"]) == 2 and _focus_name() == "case:2"
				and _w.list_text().contains(W.tx("case_now") % 2))
		"steal_one":
			_press("steal")
			_expect("first hand landed at 100%: 2/3, one thing to take, copies fixed", _left() == 2 and T.offer(_w.state).size() == 1
				and _w.find_key("case:3").disabled and _focus_name().begins_with("pick:"))
		"busy":
			_w.steal()
			_expect("another hand before the pick: refused, nothing spent", _refused(H.X_BUSY) and _left() == 2)
		"resend":
			_w.resend()
			_expect("the same hand again: the first answer, nothing charged", _left() == 2 and _w.report_text().contains(W.tx("replay"))
				and (_w.state["receipts"] as Array).size() == 1)
		"pick_one":
			_pick_first()
			_expect("taken; the second hand's rate is shown first: 90%", _w.list_text().contains(W.tx("rate") % [2, 90])
				and _w.find_key("steal").text == W.tx("k_confirm") % 2)
		"quote":
			_expect("the rate alone is not the goal", _w.verdict_line() == T.text("untried", _lang) and not T.judge(_w.state)["met"])
		"confirm":
			_press("steal")
			_print_right()
			_expect("confirmed at 90% with 2: met, 1/3, the plain start beside it", T.judge(_w.state)["met"] and _left() == 1
				and _w.verdict_line() == T.text("met", _lang) % [90, 2] and _w.report_text().contains(W.tx("g_cmp")))
		"pick_two":
			_pick_first()
			_expect("the second thing taken", (_w.state["picked"] as Array).size() == 2)
		"third":
			_expect("the third hand is 40%", _w.list_text().contains(W.tx("rate") % [3, 40]))
		"read_back":
			var before: Dictionary = _w.state.duplicate(true)
			_w.read_back()
			_expect("saved and read back: nothing changed", _w.state == before)
		"stale":
			_w.send_stale()
			_expect("a hand for the old order: refused, nothing spent", _refused(H.X_STALE) and _left() == 1)
		"other_foe":
			_press("face:E2")
			_expect("another foe: its first hand, 100%", _w.list_text().contains(W.tx("rate") % [1, 100]))
			_press("steal")
			_pick_first()
			_expect("its hand from the same chances: 0/3", _left() == 0)
		"foe_back":
			_press("face:E1")
			_expect("back on the first foe: its order goes on (hand 3, 40%), no chance left",
				_w.list_text().contains(W.tx("rate") % [3, 40]) and _w.find_key("steal").disabled)
		"retry":
			_w.reset()
			_expect("retry: 3/3, the copies kept, no result, no refusal or hint", _left() == 3 and int(_w.state["case"]) == 2
				and (_w.state["receipts"] as Array).is_empty() and _w.refused == "" and _w.hint_level == 0)
		"empty":
			_press("face:E3")
			_press("steal")
			_expect("an empty-handed foe: refused, nothing spent", _refused(H.X_EMPTY) and _left() == 3)
			_w.reset()
		"short":
			_run(1)
			_expect("1 copy: 80%, 10 short", _w.verdict_line() == T.text("g_short", _lang) % [80, 10])
		"hint_one":
			_w.hint()
			_expect("hint 1: how far off", _w.hint_lines() == [W.tx("h_n") % [1, 2] + T.hint(_w.state, 1, _lang)])
		"hint_two":
			_w.hint()
			_expect("hint 2: each copy and the cap; no more hints", _w.hint_lines().size() == 2 and _w.hint_key.disabled)
		"spent":
			_w.reset()
			_run(3)
			_expect("3 copies: 95%, one more than needed", _w.verdict_line() == T.text("g_spent", _lang) % [95, 1] and _w.hint_level == 0)
		"plain":
			_press("sample:" + T.S_PLAIN)
			_run(3)
			_expect("no insight: 85% at most, no goal key", _w.list_text().contains(W.tx("insight_off")) and _w.find_key("try") == null
				and T.second(_w.state)["pct"] == 85 and _w.verdict_line() == "")
		"roll89":
			_press("sample:" + T.S_R89)
			_run(2)
			_expect("another fight: 90%, landed, met", T.judge(_w.state)["met"] and T.second(_w.state)["hit"])
		"roll90":
			_press("sample:" + T.S_R90)
			_run(2)
			_print_right()
			_expect("another fight: 90%, missed, 1 spent, the goal still met, the miss told apart", T.judge(_w.state)["met"]
				and not T.second(_w.state)["hit"] and _left() == 1 and _w.report_text().contains(T.text("miss", _lang)))
		"close":
			if _w != null and not _w.is_closed():
				_w.close_window()
				_expect("closed: the opener has its focus back", _opener.has_focus())
		"reopen":
			_open()
			_expect("reopened: a fresh start, nothing from before", _w.state == T.fresh() and _w.refused == "" and not _w.goal_open)
		"pad_back":
			_key("ui_cancel")
			_expect("the pad's back closes it; the opener has its focus back", _w.is_closed() and _opener.has_focus())
#endregion
