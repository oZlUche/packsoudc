## P07-T05 skill trial (nothing is saved, no real run is touched):
##     godot --path . --script res://tools/p07/p07_trial_skill.gd                      <- open the trial window, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_skill.gd -- --replay [--lang=zh|en]
##                                                                                     <- auto replay, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_skill.gd -- --replay --shot=<dir> [--lang=zh|en] [--size=1280x1000]
##                                                                                     <- same replay, one screenshot per step; --size sets the
##                                                                                        main window (default 1600x900; 1280x1000 = narrow: seen as 1280 wide)
##     godot --headless --path . --script res://tools/p07/p07_trial_skill.gd -- --table
##                                                                                     <- the comparison tables (markdown) on stdout
## Every attempt runs the L2-06 practice twice on the same start ([P07TrialSkill.attempt]): the plain fight and the
## fight where the first picked weapon gives way to the second. Text size: PACKSDC_TEXT_SIZE=small|medium|large.
## Exit 0 = every step matched (the table: every row could be run and the A1 pair came out as the card says). Replay
## also checks the item uid counter, the global random stream and every file under user:// (logs and caches left out)
## are untouched, and that the window gives the opener its focus back.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_skill.gd")
const P := preload("res://core/run/faith/p07_skill_yield_practice.gd")
const W := preload("res://ui/game/p07_trial_skill_window.gd")
const STEPS: Array[String] = ["start", "try", "fight7", "hint1", "hint2", "stamina6", "stamina5", "fight5", "again", "swap", "fight_swap", "undo",
	"stamina3", "fight3", "hint3", "third", "fight_third", "late", "late_hint", "crowd", "crowd_hint", "again_sample", "fold", "reset", "close_window"]
const SEED := 20261217

## The rows written out in full: [sample, first, second, stamina]
const DETAIL := [
	["rack", "knife", "sword", 5], ["rack", "knife", "sword", 7], ["rack", "knife", "sword", 3], ["rack", "knife", "sword", 1],
	["rack", "sword", "knife", 5], ["rack", "knife", "third", 3], ["rack", "third", "sword", 7],
	["late", "knife", "sword", 5], ["late", "knife", "third", 3], ["crowd", "knife", "sword", 5], ["again", "knife", "sword", 5],
	["again", "knife", "sword", 7],
]
## The card's A1 pair: [first, second, stamina, met]
const A1 := [["knife", "sword", 5, true], ["knife", "sword", 7, false], ["knife", "sword", 3, false], ["knife", "sword", 1, false]]

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _size := Vector2i(1600, 900)
var _replay := false
var _table := false
var _w: P07TrialSkillWindow = null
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
var _last_sig := ""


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
	_shot = String(opts.get("shot", ""))
	_replay = opts.has("replay") or _shot != ""
	_table = opts.has("table")
	_lang = String(opts.get("lang", "zh"))
	UiText.lang = _lang
	var wh := String(opts.get("size", "")).split("x")
	if wh.size() == 2 and wh[0].is_valid_int() and wh[1].is_valid_int():
		_size = Vector2i(int(wh[0]), int(wh[1]))
	if _table:
		var bad := 0
		for row in A1:
			var a := T.attempt(T.S_RACK, String(row[0]), String(row[1]), int(row[2]))
			if bool(a["met"]) != bool(row[3]):
				bad += 1
				print("A1 MISMATCH ", row, " → ", a["why"])
		print(table())
		print("TABLE %s · A1 %d rows · %d mismatches" % ["OK" if bad == 0 else "FAIL", A1.size(), bad])
		finish(0 if bad == 0 else 1)
		return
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
	_opener.text = "P07-T05"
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
	_w = P07TrialSkillWindow.open(_host)
	_w.tree_exited.connect(func(): _gone = true)
	if not _replay:
		_w.tree_exited.connect(func(): finish(0))


## Click sounds off / back on (they draw from the global random stream)
func _mute(on: bool) -> void:
	var audio := root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not on)


func tick(_delta: float) -> bool:
	if _table:
		return true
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
		var path := "%s/p07_t05_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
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


static func _kn() -> String:
	return W.weapon("knife")


static func _sw() -> String:
	return W.weapon("sword")


static func _dg() -> String:
	return W.weapon("third")


func _fp(v: float) -> int:
	return StatMath.from_float(v)


## Nothing fought, no hint shown
func _clean() -> bool:
	return _w.result.is_empty() and _w.hint_level == 0 and _w.hint_lines().is_empty() and _w.report_text().contains(W.tx("e_none")) and _w.hint_key.disabled


func _fight() -> Dictionary:
	_press(_w.fight_key)
	_print_result()
	return _w.result


func _print_result() -> void:
	print("   ", _w.at_line())
	for row in _w.table_rows():
		print("     | %s |" % " | ".join(PackedStringArray((row as Array).map(func(c) -> String: return str(c).replace("\n", " / ")))))
	for line in [_w.change_line(), _w.cost_line()] + Array(_w.later_lines()) + [_w.verdict_line()]:
		if String(line) != "":
			print("     ", line)


func _hint() -> void:
	_press(_w.hint_key)
	for line in _w.hint_lines():
		print("     ", line)


func _says(text: String) -> bool:
	return _w.report_text().contains(text)


func _chosen(s: String, a: String, b: String, st: int) -> bool:
	return _w.sample == s and _w.first == a and _w.second == b and _w.stamina == st


func _do(step: String) -> void:
	print("STEP %d/%d %s" % [_i + 1, STEPS.size(), step])
	match step:
		"start":
			_expect("opens on the rack: the knife first, the sword taking over, stamina 7; marked as practice; nothing fought, goal folded",
				_w.title == W.tx("title") and _w._badge.text == W.tx("badge") and _chosen(T.S_RACK, "knife", "sword", 7) and not _w.goal_open and _clean())
			_expect("four samples, three weapons in each row, the stamina keys; the start facts from the practice",
				_w.sample_keys.size() == 4 and _w.first_keys.size() == 3 and _w.second_keys.size() == 3 and _w.list_text().contains(W.tx("g_stamina") % 7)
				and _w.list_text().contains(W.tx("f_weapon") % [_kn(), "2", "1.00"]) and _w.list_text().contains(W.tx("f_weapon") % [_dg(), "3", "1.00"])
				and _w.list_text().contains(W.tx("f_weapon") % [_sw(), "5", "1.00"]) and _w.list_text().contains(W.tx("f_carry_two")))
			_expect("again, undo and hint off before anything", _w.again_key.disabled and _w.undo_key.disabled and _w.hint_key.disabled)
			var box := Rect2i(_w.position, _w.size)
			var seen := root.get_visible_rect()
			_expect("main window %s, seen as %s; the window (%s) sits inside what is seen" % [root.size, seen.size, box],
				root.size == _size and seen.encloses(Rect2(box)))
		"try":
			_press(_w.try_key)
			_expect("the goal line opens; the choice stays; still nothing fought", _w.goal_open and _w.list_text().contains(W.tx("goal") % W.combo())
				and _w.try_key.text == W.tx("k_fold") and _chosen(T.S_RACK, "knife", "sword", 7) and _clean())
		"fight7":
			var a := _fight()
			var rows := _w.table_rows()
			_expect("stamina 7: both strike either way; not met, both can pay", not bool(a["met"]) and a["why"] == ["both_afford"]
				and _w.at_line() == W.tx("a_at") % "1.00" and String(rows[0][1]) == String(rows[0][2]) and _w.change_line() == W.tx("x_same")
				and _w.verdict_line() == W.tx("v_miss") % (W.tx("g_both_afford") % "7") and not _w.hint_key.disabled and not _w.again_key.disabled)
		"hint1":
			_hint()
			_expect("hint 1: 7 on hand, 2 + 5 = 7: enough together; nothing changed", _w.hint_level == 1 and _w.hint_lines().size() == 1
				and String(_w.hint_lines()[0]).contains(W.tx("h_together") % ["7", _kn(), "2", _sw(), "5", "7", W.tx("h_pays")]) and _chosen(T.S_RACK, "knife", "sword", 7))
		"hint2":
			_hint()
			var last := String(_w.hint_lines()[1]) if _w.hint_lines().size() > 1 else ""
			_expect("hint 2: the sword alone can pay; what can be changed is the stamina, no value; no more hints",
				_w.hint_level == 2 and last.contains(W.tx("h_taker") % [_sw(), "5", "7", W.tx("h_can")]) and last.contains(W.tx("h_vary_stamina"))
				and _w.hint_key.disabled and _chosen(T.S_RACK, "knife", "sword", 7))
		"stamina6":
			_press(_w.less_key)
			_expect("stamina 6: the result and the hints are gone; undo on", _chosen(T.S_RACK, "knife", "sword", 6) and _clean() and not _w.undo_key.disabled
				and _w.again_key.disabled)
		"stamina5":
			_press(_w.less_key)
			_expect("stamina 5", _chosen(T.S_RACK, "knife", "sword", 5) and _clean())
		"fight5":
			var a := _fight()
			var rows := _w.table_rows()
			_expect("1.00 s as is: the knife pays 2, the sword misses (next 1.99); chosen: the knife lets it go (next 2.00), the sword pays 5",
				bool(a["met"]) and String(rows[0][1]) == "\n".join([W.tx("t_fired") % [_kn(), "2", "2.00"], W.tx("t_skipped") % [_sw(), "1.99"]])
				and String(rows[0][2]) == "\n".join([W.tx("t_yield") % [_kn(), "2.00"], W.tx("t_fired") % [_sw(), "5", "2.00"]]))
			_expect("stamina 3 / 0; combo 0 broken (1 cleared) / 1; strikes 1 / 1", rows[1] == [W.tx("row_left"), "3", "0"]
				and rows[2] == [W.combo(), W.tx("c_layers") % 0 + W.tx("c_break") % 1, W.tx("c_layers") % 1] and rows[3] == [W.tx("row_fires"), W.tx("c_times") % 1, W.tx("c_times") % 1])
			_expect("what changed, the cost, done", _w.change_line() == W.tx("x_change") % W.tx("x_sep").join(PackedStringArray([W.tx("x_item") % [_kn(), W.tx("w_fired") % "2", W.tx("w_yield")],
				W.tx("x_item") % [_sw(), W.tx("w_skipped"), W.tx("w_fired") % "5"]])) and _w.cost_line().begins_with((W.tx("x_cost") % [_kn(), "§", "3", "0"]).split("§")[0])
				and _w.verdict_line() == W.tx("v_met") % ["1.00", _kn(), _sw(), _sw(), "5", W.combo()] and _w.hint_key.disabled)
			_last_sig = String(a["trial"]["sig"])
		"again":
			_press(_w.again_key)
			_print_result()
			var a := _w.result
			_expect("again: the same two fights and the same verdict", bool(a.get("met", false)) and String(a["trial"]["sig"]) == _last_sig
				and _chosen(T.S_RACK, "knife", "sword", 5))
		"swap":
			_press(_w.first_keys["sword"])
			_expect("the sword first: the two swap; result gone", _chosen(T.S_RACK, "sword", "knife", 5) and _clean())
		"fight_swap":
			var a := _fight()
			_expect("the sword lets it go, the knife pays 2, 3 left: met too", bool(a["met"]) and String(_w.table_rows()[0][2]) == "\n".join([W.tx("t_yield") % [_sw(), "2.00"],
				W.tx("t_fired") % [_kn(), "2", "2.00"]]) and _w.table_rows()[1] == [W.tx("row_left"), "0", "3"])
		"undo":
			_press(_w.undo_key)
			_expect("undo: the knife first again, result gone", _chosen(T.S_RACK, "knife", "sword", 5) and _clean())
		"stamina3":
			_press(_w.less_key)
			_press(_w.less_key)
			_expect("stamina 3", _chosen(T.S_RACK, "knife", "sword", 3) and _clean())
		"fight3":
			var a := _fight()
			_expect("stamina 3: the sword cannot pay alone; the fights the same", not bool(a["met"]) and a["why"] == ["short_receiver"]
				and _w.verdict_line() == W.tx("v_miss") % (W.tx("g_short_receiver") % ["3", _sw()]) and _w.change_line() == W.tx("x_same"))
		"hint3":
			_hint()
			_hint()
			var lines := _w.hint_lines()
			_expect("hints: 3 on hand, 2 + 5 = 7 not enough; the sword alone needs 5, 3 on hand: it cannot; change the stamina",
				lines.size() == 2 and String(lines[0]).contains(W.tx("h_together") % ["3", _kn(), "2", _sw(), "5", "7", W.tx("h_short")])
				and String(lines[1]).contains(W.tx("h_taker") % [_sw(), "5", "3", W.tx("h_cannot")]) and String(lines[1]).contains(W.tx("h_vary_stamina")))
		"third":
			_press(_w.second_keys["third"])
			_expect("the quenched dagger takes over: result and hints gone", _chosen(T.S_RACK, "knife", "third", 3) and _clean())
		"fight_third":
			var a := _fight()
			_expect("the knife lets it go, the dagger pays 3, 0 left: met", bool(a["met"]) and String(_w.table_rows()[0][2]).contains(W.tx("t_fired") % [_dg(), "3", "2.00"])
				and _w.table_rows()[1] == [W.tx("row_left"), "1", "0"])
		"late":
			_press(_w.sample_keys[T.S_LATE])
			_expect("the late sample: its own start (knife, sword, 5); the ready times to the scheduler's step", _chosen(T.S_LATE, "knife", "sword", 5)
				and _w.list_text().contains(W.tx("f_weapon") % [_kn(), "2", "1.0000"]) and _w.list_text().contains(W.tx("f_weapon") % [_sw(), "5", "1.0001"]) and _clean())
			var a := _fight()
			_expect("never at the same instant: 1.0000 and 1.0001 s, no table; not met", not bool(a["met"]) and a["why"] == [T.G_NOT_TOGETHER]
				and _w.at_line() == W.tx("a_apart") % [_kn(), "1.0000", _sw(), "1.0001"] and _w.table_rows().is_empty()
				and _w.verdict_line() == W.tx("v_miss") % W.tx("g_not_together"))
		"late_hint":
			_hint()
			_hint()
			var lines := _w.hint_lines()
			_expect("hints: the scheduler's two times; change which two", lines.size() == 2 and String(lines[0]).contains(W.tx("h_times") % [_kn(), "1.0000", _sw(), "1.0001"])
				and String(lines[1]).contains(W.tx("h_vary_pick")))
		"crowd":
			_press(_w.sample_keys[T.S_CROWD])
			_expect("all three carried: said", _w.list_text().contains(W.tx("f_carry_all")) and _clean())
			var a := _fight()
			_expect("the dagger is due too: no giving way; three turns in the scheduler's order", not bool(a["met"]) and a["why"] == ["third"]
				and String(_w.table_rows()[0][1]).split("\n").size() == 3 and _w.verdict_line() == W.tx("v_miss") % (W.tx("g_third") % _dg()))
		"crowd_hint":
			_hint()
			_expect("hint 1 names the dagger", _w.hint_lines().size() == 1 and String(_w.hint_lines()[0]).contains(W.tx("h_third") % _dg()))
		"again_sample":
			_press(_w.sample_keys[T.S_AGAIN])
			_expect("stamina comes back 5 a second, 2.5 s", _w.list_text().contains(W.tx("f_regen") % "5") and _w.list_text().contains(W.tx("f_length") % "2.5") and _clean())
			var a := _fight()
			_expect("met at 1.00 s; at 2.00 s both due again: already given way, as usual", bool(a["met"]) and int(a["at"]) == _fp(1.0)
				and _w.later_lines() == [W.tx("x_later") % ["2.00", W.tx("g_used")]] and _says(W.tx("x_later") % ["2.00", W.tx("g_used")]))
		"fold":
			_press(_w.try_key)
			_expect("goal folded: the comparison stays, no verdict, the choice kept", not _w.goal_open and not _w.result.is_empty()
				and _w.verdict_line() == W.tx("v_folded") and _chosen(T.S_AGAIN, "knife", "sword", 5) and _w.hint_key.disabled)
		"reset":
			_press(_w.sample_keys[T.S_RACK])
			_press(_w.reset_key)
			_expect("reset: the sample's start, nothing to undo, nothing fought", _chosen(T.S_RACK, "knife", "sword", 7) and _clean() and _w.undo_key.disabled)
		"close_window":
			_press(_w.back_key)
			_expect("back closes the trial and gives the opener its focus back", _w.is_closed() and (_gone or _w.is_queued_for_deletion()) and _opener.has_focus())


#region tables
static func _row(cells: Array) -> String:
	return "| " + " | ".join(PackedStringArray(cells.map(func(c) -> String: return str(c)))) + " |"


static func _num(fp: int) -> String:
	var v := StatMath.to_float(fp)
	return "%d" % roundi(v) if is_equal_approx(v, float(roundi(v))) else String.num(v, 2)


static func _turns(a: Dictionary, mode: String, among: Array) -> String:
	var fight: Dictionary = a[mode]
	var parts: PackedStringArray = []
	for x in (a["turns"] as Dictionary)[mode]:
		var who := T.short_of(fight, int(x[0]))
		var nxt := (" 下次 %s" % T.secs(int(x[4]), among)) if int(x[4]) >= 0 else ""
		match String(x[1]):
			"fired":
				parts.append("%s %s%s" % [who, "额外" if String(x[2]) == "free" else "付%s" % _num(int(x[3])), nxt])
			"skipped":
				parts.append("%s 缺耐%s" % [who, nxt])
			"yield":
				parts.append("%s 让出%s" % [who, nxt])
	return " → ".join(parts) if not parts.is_empty() else "—"


static func _pair(d: Dictionary, key: String, fmt: Callable) -> String:
	var v: Array = d[key]
	return "%s / %s" % [fmt.call(int(v[0])), fmt.call(int(v[1]))]


static func _why(a: Dictionary) -> String:
	return "达标" if bool(a["met"]) else ", ".join(PackedStringArray((a["why"] as Array).map(func(w) -> String: return String(w))))


## Every pick on every sample (who goes first → who takes over, by starting stamina), then the detail rows
static func table() -> String:
	var out: PackedStringArray = []
	out.append("## 起点（来自 L2-06 演练样本）")
	out.append("")
	out.append(_row(["样本", "演练样本", "匕首 knife", "淬火匕首 third", "制式短剑 sword", "耐力回复/秒", "时长", "未选的也带上"]))
	out.append(_row(["---", "---", "---", "---", "---", "---", "---", "---"]))
	for s in T.SAMPLES:
		var f := T.facts(s)
		var cells: Array = [s, T.scene_of(s)]
		for w in T.RACK:
			var x := T.weapon_of(f, w)
			cells.append("耗 %s · %s 秒就绪" % [_num(int(x["cost"])), String.num(StatMath.to_float(int(x["ready"])), 4)])
		cells.append_array([_num(int(f["regen"])), _num(int(f["seconds"])), "是" if bool(f["carry_all"]) else "否"])
		out.append(_row(cells))
	out.append("")
	out.append("## 每种选法（行 = 先手 → 接手，列 = 起始耐力；格 = 达标或原判定原因）")
	for s in T.SAMPLES:
		out.append("")
		out.append("### %s" % s)
		out.append("")
		var head: Array = ["先 → 后"]
		for st in range(T.STAMINA_MIN, T.STAMINA_MAX + 1):
			head.append(st)
		out.append(_row(head))
		out.append(_row(head.map(func(_c) -> String: return "---")))
		for first in T.RACK:
			for second in T.RACK:
				if first == second:
					continue
				var cells: Array = ["%s → %s" % [first, second]]
				for st in range(T.STAMINA_MIN, T.STAMINA_MAX + 1):
					var a := T.attempt(s, first, second, st)
					cells.append(("**达标** %s" % T.secs(int(a["at"]))) if bool(a["met"]) else _why(a))
				out.append(_row(cells))
	out.append("")
	out.append("## 逐条（原样 / 所选；同一初态、同一种子 %d）" % P.SEED)
	out.append("")
	out.append(_row(["样本", "先 → 后 · 耐力", "判定时刻", "原样（调度顺序）", "所选（调度顺序）", "剩耐力", "连击", "断连（次/清层）", "这一刻出手数",
		"让出的一击", "其余同刻未让", "结论"]))
	out.append(_row(["---", "---", "---", "---", "---", "---", "---", "---", "---", "---", "---", "---"]))
	for row in DETAIL:
		var a := T.attempt(String(row[0]), String(row[1]), String(row[2]), int(row[3]))
		var choice := "%s → %s · %d" % [row[1], row[2], row[3]]
		if int(a["at"]) < 0:
			var tf: Array = a["times"]["first"]
			var ts: Array = a["times"]["second"]
			var both: Array = tf + ts
			out.append(_row([row[0], choice, "—（先 %s 秒、后 %s 秒）" % [T.secs(int(tf[0]), both) if not tf.is_empty() else "—",
				T.secs(int(ts[0]), both) if not ts.is_empty() else "—"], "—", "—", "—", "—", "—", "—", "—", "—", _why(a)]))
			continue
		var d: Dictionary = a["diff"]
		var among := []
		for mode in ["base", "trial"]:
			for x in (a["turns"] as Dictionary)[mode]:
				among.append(int(x[4]))
		var later: PackedStringArray = []
		for p in a["passes"]:
			if int(p[0]) != int(a["at"]):
				later.append("%s 秒 %s" % [T.secs(int(p[0])), String(p[1])])
		out.append(_row([row[0], choice, T.secs(int(a["at"])), _turns(a, "base", among), _turns(a, "trial", among), _pair(d, "left", _num),
			_pair(d, "combo", func(v: int) -> String: return str(v)), "%d/%d · %d/%d" % [int(d["breaks"][0]), int(d["cleared"][0]), int(d["breaks"][1]), int(d["cleared"][1])],
			_pair(d, "fires", func(v: int) -> String: return str(v)), _num(int(a["gave_up"])), "; ".join(later) if not later.is_empty() else "—", _why(a)]))
	out.append("")
	out.append("判定只读两场自己的出手行、连击账与让手行：原样里接手的那件在这一刻缺耐且断连，所选里先手让出（照常进冷却、不付、不出手），接手的那件自己付费出手、这一刻不断连、出手数不多于原样。")
	return "\n".join(out)
#endregion
