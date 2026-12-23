## P07-T21 steal two, slip away, keep one (nothing is saved, no real run is touched):
##     godot --path . --script res://tools/p07/p07_trial_ledger.gd                  <- open the trial window, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_ledger.gd -- --replay [--lang=zh|en]
##                                                                               <- auto replay through the window, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_ledger.gd -- --replay --shot=<dir> [--lang=zh|en] [--size=1280x1000]
##                                                                               <- same replay, one screenshot per step; --size sets the
##                                                                                  main window (default 1600x900; 1280x1000 = narrow)
##     godot --headless --path . --script res://tools/p07/p07_trial_ledger.gd -- --table
##                                                                               <- A1's tables (markdown) on stdout
## The trial is pure: every row is a run of the trial on a sample, through L2-14's ledger and cards, with fixed landing
## inputs; nothing rolls. Text size: PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = the tables were written / every
## replay step matched, and the item uid counter, the global random stream and every file under user:// (logs and
## caches left out) are as before; the replay also checks the opener gets its focus back.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_ledger.gd")
const L := preload("res://core/run/faith/p07_action_ledger.gd")
const C := preload("res://core/run/faith/p07_action_ledger_cards.gd")
const LT := preload("res://tools/p07/p07_action_ledger.gd")

const W := preload("res://ui/game/p07_trial_ledger_window.gd")

const SEED := 20261221
const STEPS: Array[String] = ["start", "try", "keyboard_keep", "rest_cancel", "rest", "steal_one", "busy", "take_one",
	"resend", "tidy_one", "steal_two", "take_two", "tidy_two", "hint_one", "hint_two", "slip", "again", "free", "trip",
	"retry", "order", "other_rest", "miss", "empty", "plain", "close", "reopen", "pad_back"]
const UP_TEXT := {"other": "其他牌（轻步）", "keep": "留一手", "skip": "跳过"}
const TAG_TEXT := {"ambush": "偷袭开战", "fight": "开战", "won": "构造胜利", "pick:keep": "选留一手", "pick:light_step": "选轻步",
	"skip_up": "跳过升级", "rest": "休息", "skip_rest": "跳过休息", "enter": "遇第二个敌人", "steal": "偷取",
	"take": "取物", "tidy": "整理回页", "slip": "付费溜走", "free": "免费逃跑", "drop": "丢下", "rechallenge": "再次挑战",
	"new_trip": "新的一趟"}


var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _size := Vector2i(1600, 900)
var _replay := false
var _w: P07TrialLedgerWindow = null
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


static func names(keys: Array, sep: String = "、") -> String:
	var out: PackedStringArray = []
	for k in keys:
		out.append("%s（%s）" % [T.item_name(String(k)), k])
	return sep.join(out)


static func lr(c: Vector2i) -> String:
	return "%d/%d" % [c.x, c.y]


static func table() -> String:
	var out: Array[String] = []
	for sample in [T.S_BASE, T.S_ORDER]:
		out.append("### 样本 %s（第二敌：%s）\n" % [sample, names(T.SAMPLES[sample]["items"], " → ")])
		out.append("| 升级与休息 | 到第二敌前 | 取完两件 | 保证溜走后 | 带走 | 判定 |")
		out.append("|---|---|---|---|---|---|")
		for r in T.table(sample):
			var after := lr(r["after"]) if String(r["how"]) == L.A_SLIP else "余量不足，仍在原页"
			out.append("| %s，%s | %s | %s | %s | %s | %s |" % [UP_TEXT[r["up"]], "休息" if r["rest"] else "跳过休息",
				lr(r["before"]), lr(r["after_two"]), after, names(r["held"]), r["gap_text"]])
		out.append("")
	out.append("### 逐步对照（同一首战：原样 其他牌+休息 / 所选 留一手+休息）\n")
	for pair in [[T.K_OTHER, "原样"], [T.K_KEEP, "所选"]]:
		var s: Dictionary = T.plan(T.S_BASE, String(pair[0]), true)["state"]
		out.append("**%s**\n" % pair[1])
		out.append("| # | 步骤 | 遭遇 | 手序 | 本次消耗 | 余量/上限 | 物品 |")
		out.append("|---:|---|---:|---:|---:|---|---|")
		var i := 0
		for row in s["steps"]:
			i += 1
			out.append("| %d | %s | %d | %s | %d | %d/%d | %s |" % [i, TAG_TEXT.get(row["tag"], row["tag"]), row["enc"],
				str(row["hand"]) if int(row["hand"]) > 0 else "", row["cost"], row["left"], row["cap"], T.item_name(row["item"]) if row["item"] != "" else ""])
		var j := T.judge(s)
		out.append("\n判定：%s；提示一：%s；提示二：%s\n" % [T.gap_text(s), T.hint(s, 1), T.hint(s, 2)])
		if bool(j["met"]):
			out.append("（达标后无提示）\n")
	out.append("### 反例（留一手+休息起步）\n")
	out.append("| 做法 | 带走 | 离场 | 余量 | 判定 |")
	out.append("|---|---|---|---|---|")
	var start: Dictionary = T.rest(T.pick(T.fresh(), C.C_KEEP)["state"])["state"]
	var one: Dictionary = T.confirm(T.tidy(T.take(T.confirm(start, L.A_STEAL)["state"])["state"])["state"], L.A_SLIP)["state"]
	var both: Dictionary = start
	for _k in 2:
		both = T.tidy(T.take(T.confirm(both, L.A_STEAL)["state"])["state"])["state"]
	var drop: Dictionary = T.confirm(T.drop(both, "silver_nugget")["state"], L.A_SLIP)["state"]
	var free: Dictionary = T.confirm(start, L.A_FREE)["state"]
	var fight: Dictionary = T.confirm(both, L.A_FIGHT)["state"]
	for c in [["只拿一件就溜走", one], ["拿两件丢一件再溜走", drop], ["一件不偷免费逃跑", free], ["拿两件后迎战", fight]]:
		var s: Dictionary = c[1]
		var j := T.judge(s)
		out.append("| %s | %s | %s | %s | %s |" % [c[0], names(j["held"]), TAG_TEXT.get(j["how"], j["how"]), lr(T.chances(s)), T.gap_text(s)])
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
	_opener.text = "P07-T21"
	_opener.focus_mode = Control.FOCUS_ALL
	_host.add_child(_opener)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


func _open() -> void:
	_gone = false
	_opener.grab_focus()
	_w = P07TrialLedgerWindow.open(_host)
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
		var path := "%s/p07_t21_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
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
	var b := _w.find_key(nm) if not nm.begins_with("sample:") else _w.sample_keys.get(nm.substr(7), null) as Button
	if b != null and is_instance_valid(b) and not b.disabled:
		b.pressed.emit()
	else:
		_expect("key %s on screen and enabled" % nm, false)


## QA-Trial-Viewport T21: under --headless the engine leaves a popup_centered sub-window at 1x1, so the
## window's scaled content transform is singular and push_input reports det == 0. Give the window the size
## open() asked for (same formula); a window that already has a real size (graphics run) is left alone.
func _fit() -> void:
	if _keys_ok():
		return
	var avail := Vector2(_host.get_viewport().get_visible_rect().size)
	var d := Vector2(P07TrialLedgerWindow.DESIGN)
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


func _lr() -> Array:
	var c := T.chances(_w.state)
	return [c.x, c.y]


func _print_right() -> void:
	for line in _w.report_text().split("\n"):
		print("     ", line)


func _refused(why: String) -> bool:
	return _w.report_text().begins_with(W.tx("n_refused") % _w.why_text(why))


func _hand() -> void:
	_press("steal")
	_press("take")
	_press("tidy")


func _do(step: String) -> void:
	print("STEP %d/%d %s" % [_i + 1, STEPS.size(), step])
	match step:
		"start":
			_expect("opens on the trial, goal folded, 2/3 after the ambush, the upgrade offers keep one back",
				_w.sample() == T.S_BASE and not _w.goal_open and _lr() == [2, 3] and _w.find_key("keep") != null
				and _w.list_text().contains(W.tx("first")) and _w.verdict_line() == "")
			_expect("focus on the first card", _focus_name() == "keep")
		"try":
			_press("try")
			_expect("the goal is shown", _w.goal_open and _w.list_text().contains(T.text("goal", _lang)))
			_expect("before the second foe: no verdict yet", _w.verdict_line() == "")
			_w.find_key("keep").grab_focus()
		"keyboard_keep":
			_key("ui_accept")
			_expect("keep one back by the keyboard: 3/4, the rest is next, focus on it", _lr() == [3, 4] and _w.phase() == T.P_REST and _focus_name() == "rest")
		"rest_cancel":
			_press("rest_cancel")
			_expect("cancelled: nothing back, the rest still open", _lr() == [3, 4] and _refused(L.X_CANCELLED) and _w.find_key("rest") != null)
		"rest":
			_press("rest")
			_expect("rested: 4/4, the second foe", _lr() == [4, 4] and _w.phase() == T.P_ENEMY and _w.list_text().contains(W.tx("rest_done") % 1))
			_expect("free escape and slip greyed for now", _w.find_key("slip").disabled and not _w.find_key("free").disabled)
		"steal_one":
			_press("steal")
			_expect("hand 1: 3/4, take it", _lr() == [3, 4] and _w.find_key("take") != null and _w.find_key("steal") == null)
		"busy":
			_w.act(L.A_STEAL)
			_expect("another hand before taking: refused, nothing spent", _refused(L.X_BUSY) and _lr() == [3, 4])
		"take_one":
			_press("take")
			_expect("taken: in hand, tidy next", (_w.state["carried"] as Array) == ["silver_nugget"] and _w.find_key("tidy") != null)
		"resend":
			_w.resend()
			_expect("the same confirm again: nothing charged again", _lr() == [3, 4] and _w.report_text().contains(W.tx("replay")))
		"tidy_one":
			_press("tidy")
			_expect("tidied: hand 2 open, free escape closed", _w.find_key("steal").text == W.tx("k_steal") % 2 and _w.find_key("free").disabled)
		"steal_two":
			_press("steal")
			_expect("hand 2: 2/4", _lr() == [2, 4])
		"take_two":
			_press("take")
		"tidy_two":
			_press("tidy")
			_expect("both in hand: not left yet", (_w.state["carried"] as Array).size() == 2 and _w.verdict_line() == T.text("g_leave", _lang))
			_print_right()
		"hint_one":
			_w.hint()
			_expect("hint 1: the key condition", _w.hint_lines() == [W.tx("h_n") % [1, 2] + T.hint(_w.state, 1, _lang)])
		"hint_two":
			_w.hint()
			_expect("hint 2: keep vs rest; no more hints", _w.hint_lines().size() == 2 and _w.hint_key.disabled)
		"slip":
			_press("slip")
			_print_right()
			_expect("slipped away: 1/4, met, the comparison shows 0/3", _lr() == [1, 4] and T.judge(_w.state)["met"]
				and _w.verdict_line() == T.text("met", _lang) and _w.report_text().contains(W.tx("g_cmp")) and _w.hint_lines().is_empty())
		"again":
			_press("again")
			_expect("the same foe again: free escape open, nothing left to take", _w.phase() == T.P_ENEMY and not _w.find_key("free").disabled
				and _w.find_key("slip").disabled and T.pool(_w.state).is_empty())
		"free":
			_press("free")
			_expect("free escape: 1/4 still, still met", _lr() == [1, 4] and T.judge(_w.state)["met"])
		"trip":
			_press("trip")
			_expect("a new trip: 3/3", _lr() == [3, 3])
		"retry":
			_w.reset()
			_expect("retry: the same first fight, 2/3, no refusal or hint", _w.state == T.fresh() and _w.refused == "" and _w.hint_level == 0)
		"order":
			_press("sample:" + T.S_ORDER)
			_press("keep")
			_press("rest")
			_hand()
			_expect("order swapped: the first hand takes the shard", (_w.state["carried"] as Array) == ["gravestone_shard"])
			_hand()
			_press("slip")
			_expect("order swapped: met as well", T.judge(_w.state)["met"])
		"other_rest":
			_w.reset()
			_press("light_step")
			_press("rest")
			_hand()
			_hand()
			_press("slip")
			_expect("another card and the rest: 0/3, one short", _lr() == [0, 3] and _w.verdict_line() == T.text("g_left", _lang) % 1)
		"miss":
			_press("sample:" + T.S_MISS)
			_press("keep")
			_press("rest")
			_hand()
			_press("steal")
			_expect("the second hand misses: charged, first thing kept, only the fight", _lr() == [2, 4] and (_w.state["carried"] as Array) == ["silver_nugget"]
				and _w.find_key("slip").disabled and not _w.find_key("fight").disabled and _w.verdict_line() == T.text("no_goal", _lang))
		"empty":
			_press("sample:" + T.S_EMPTY)
			_press("keep")
			_press("rest")
			_hand()
			_press("steal")
			_expect("an empty pool: nothing spent, stealing greyed", _lr() == [3, 4] and _refused(L.X_EMPTY) and _w.find_key("steal").disabled)
		"plain":
			_press("sample:" + T.S_PLAIN)
			_expect("a free first fight: 3/3, keep one back not offered", _lr() == [3, 3] and _w.find_key("keep") == null)
			_press("light_step")
			_press("rest")
			_expect("a rest at full: nothing back, nothing kept", _lr() == [3, 3] and _w.list_text().contains(W.tx("rest_done") % 0))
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
