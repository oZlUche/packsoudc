## P07-T32 swap in the same-named sword after a precheck (nothing is saved, no real run is touched):
##     godot --path . --script res://tools/p07/p07_trial_checkedgear.gd                <- open the challenge, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_checkedgear.gd -- --replay [--lang=zh|en]
##                                                                               <- auto replay through the window, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_checkedgear.gd -- --replay --shot=<dir> [--lang=zh|en] [--size=1280x1000]
##                                                                               <- same replay, one screenshot per step (1280x1000 = narrow)
##     godot --headless --path . --script res://tools/p07/p07_trial_checkedgear.gd -- --table
##                                                                               <- A1's tables (markdown) on stdout
## Rows come from L2-12's practice with 08P1 (numeric) and 08P3. Exit 0 = the tables were written and the item uid
## counter, the global random stream and every file under user:// are as before.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_checkedgear.gd")
const PT := preload("res://tools/p07/p07_appraiser_check.gd")
const W := preload("res://ui/game/p07_trial_checkedgear_window.gd")
const P := preload("res://core/run/faith/p07_appraiser_check_practice.gd")

const SEED := 20261232
const STATE_TEXT := {"before": "加工前，三件有效", "processed": "A 已加工，原条仍启用", "swapped": "卸下 A，换上未查的 C", "checked": "C 已预查并换上"}


const STEPS: Array[String] = ["start", "pick_c", "spot_taken", "esc_drop", "take_off_a", "put_on_c", "hint1", "check_c",
	"fight", "read_back", "reopen", "undo", "hint2", "next_chapter", "restart", "caps", "fifth_fills", "space", "close"]

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _size := Vector2i(1600, 900)
var _replay := false
var _w: P07TrialCheckedgearWindow = null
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
	var lines: Array[String] = ["## 卡上四种对照（实测 plan()，行内为 件(演练编号→实例编号)）", "",
		"| 对照状态 | 开场盾 | 直伤增幅 | 08P1 计入 | 08P1 超限 | 08P3 计入 | 08P3 超限 |", "|---|---|---|---|---|---|---|"]
	for r in T.table():
		lines.append("| %s | %d | %d%% | %s | %s | %s | %s |" % [STATE_TEXT[r["state"]], int(r["shield"]), int(r["pct"]),
			", ".join(r["p1"]), ", ".join(r["p1_over"]), ", ".join(r["p3"]), ", ".join(r["p3_over"])])
	var s := T.fresh()
	lines.append_array(["", "## 挑战开局（第 2 章）的三把同名剑", "", "| 件 | 在位 | 预查槽 | 加工 | 08P1 | 08P3 |", "|---|---|---|---|---|---|"])
	for w in T.swords(s):
		lines.append("| %s %s | %s | %s | %d | %s | %s |" % [w["key"], w["tag"], "是" if bool(w["on"]) else "候补", str(w["checked"]),
			int(w["proc"]), "计入" if String(w["p1"]) == "" else T.text(String(w["p1"])), "计入" if String(w["p3"]) == "" else T.text(String(w["p3"]))])
	var fc := T.fight_compare(s)
	lines.append_array(["", "## 开局一战：带牌 vs 同布局无牌", "",
		"开场授予 %d，实吸收 %.1f；直伤 +%d%%；武器直接伤害带牌 %.1f / 同布局无牌 %.1f（加成 %d 次命中）。" % [int(fc["granted"]),
			StatMath.to_float(int(fc["absorbed"])), int(fc["pct"]), StatMath.to_float(int(fc["dealt_with"])), StatMath.to_float(int(fc["dealt_plain"])),
			int(fc["boosted"])]])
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
	_w = P07TrialCheckedgearWindow.open(_host)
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
		var path := "%s/p07_t32_%s_%s_%dx%d_%02d_%s.png" % [_shot, _lang, _tier, _size.x, _size.y, _i + 1, STEPS[_i]]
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


func _sp(w: P07TrialCheckedgearWindow) -> Array:
	var pl := T.plan(w.st)
	return [int(pl["shield"]), int(pl["pct"])]


func _do(step: String) -> void:
	var w := _w
	var ua := T.uid_of(w.st, T.OLD)
	var uc := T.uid_of(w.st, T.NEW)
	print("%02d %s" % [_i + 1, step])
	match step:
		"start":
			_expect("practice only; three same-named swords tagged A / B / C; 9 / 4%, short of damage",
				w._badge.text.begins_with(W.tx("badge").get_slice("%", 0)) and (w.piece_keys[ua] as Button).text.contains(" A")
				and (w.piece_keys[uc] as Button).text.contains(" C") and _sp(w) == [9, 4] and String(T.judge(w.st)["gap"]) == T.G_PCT)
		"pick_c":
			w.select(uc)
			_expect("C selected: in reserve, put-on key, one slot", w.act_keys.has("equip") and w.slot_keys.size() == 1)
		"spot_taken":
			w.equip_selected()
			_expect("C cannot take A's spot while A is on; nothing changed", w.message == W.why_text(P.X_SPOT) and _sp(w) == [9, 4])
		"esc_drop":
			var ev := InputEventAction.new()
			ev.action = "ui_cancel"
			ev.pressed = true
			w._input(ev)
			_expect("Esc drops the selection, the window stays", w.sel_uid == 0 and not w.is_closed())
		"take_off_a":
			w.select(ua)
			w.unequip_selected()
			_expect("A off: 6 / 4%", _sp(w) == [6, 4])
		"put_on_c":
			w.select(uc)
			w.equip_selected()
			_expect("C on, not checked: 6 / 4%, C counts nowhere", _sp(w) == [6, 4]
				and w.report_text().contains(T.text(T.N_UNCHECKED, _lang)))
		"hint1":
			w.show_hint(1)
			_expect("hint 1: shield short", w.report_text().contains(T.text("h_shield", _lang)))
		"check_c":
			w.toggle_slot(0)
			w.check_selected()
			_expect("C prechecked: 9 / 6%, goal met", _sp(w) == [9, 6] and bool(T.judge(w.st)["met"]))
		"fight":
			_expect("no fight lines before the key", not w.report_text().contains(W.tx("g_fight")))
			w.fight()
			_expect("fight compare shown: shield 9 given", w.report_text().contains(W.tx("g_fight"))
				and int(T.fight_compare(w.st)["granted"]) == 9)
		"read_back":
			w.read_back()
			_expect("read back: same columns", w.message == W.tx("read_ok") and _sp(w) == [9, 6])
			_mem["saved"] = w.st.duplicate(true)
		"reopen":
			w.close_window()
			_w = P07TrialCheckedgearWindow.open(_host, T.S_TRIAL, T.read_back(_mem["saved"])["state"])
			_expect("closed and opened again with the saved state: still met", _w != w and bool(T.judge(_w.st)["met"]))
		"undo":
			w.undo()
			_expect("undo the precheck: 6 / 4%", _sp(w) == [6, 4])
		"hint2":
			w.show_hint(2)
			_expect("hint 2: each column on its own", w.report_text().contains(T.text("h_cols", _lang)))
		"next_chapter":
			w.next_chapter()
			_expect("chapter 3: prechecks counted afresh", T.practice_of(w.st).chapter() == 3 and w.message == W.tx("next_ok") % 3)
		"restart":
			w.restart()
			_expect("start over: 9 / 4%, chapter 2", _sp(w) == [9, 4] and T.practice_of(w.st).chapter() == 2)
		"caps":
			w.pick_sample(T.S_FRESH)
			for key in ["kite", "plate"]:
				w.select(T.uid_of(w.st, key))
				w.toggle_slot(1)
				w.check_selected()
			var pl := T.plan(w.st)
			_mem["fifth"] = int(pl["p1"]["over"][0]) if not (pl["p1"]["over"] as Array).is_empty() else 0
			_mem["gone"] = int(pl["p1"]["rows"][0])
			_expect("five prechecked: 12 / 8%, one past four in each", _sp(w) == [12, 8] and int(_mem["fifth"]) != 0
				and (pl["p3"]["over"] as Array).size() == 1 and w.column_lines().size() == 6)
		"fifth_fills":
			w.select(int(_mem["gone"]))
			w.unequip_selected()
			var pl := T.plan(w.st)
			_expect("one off: the fifth fills in, still 12 / 8%", _sp(w) == [12, 8] and (pl["p1"]["rows"] as Array).has(int(_mem["fifth"])))
		"space":
			w.pick_sample(T.S_SPACE)
			var got: Array = []
			for lay in PC_KEYS:
				w.set_layout(lay)
				got.append(_sp(w)[0])
			_expect("space: shield 6 / 3 / 3 by layout, no goal", got == [6, 3, 3] and not T.has_goal(w.sample))
		"close":
			w.close_window()
			_expect("closed", w.is_closed())


const PC_KEYS: Array[String] = ["edge", "inner", "crowded"]
#endregion
