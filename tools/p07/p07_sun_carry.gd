## P07-L2-02 sun carry-the-light practice (nothing is saved, no real run is touched):
##     godot --path . --script res://tools/p07/p07_sun_carry.gd                     <- open the practice, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_sun_carry.gd -- --replay [--lang=zh|en]
##                                                                                  <- auto replay, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_sun_carry.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                                  <- same replay, one screenshot per step
##     godot --headless --path . --script res://tools/p07/p07_sun_carry.gd -- --table
##                                                                                  <- the comparison tables (markdown) on stdout
## Samples: [P07SunCarryPractice] (one borrowed 40 / 80 comparison, the rest real weapons with the real sun rule, fixed
## seed). Text size: PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = every step matched. Replay also checks the item uid
## counter, the global random stream and every file under user:// (logs and caches left out) are untouched.
extends CliTool

const P := preload("res://core/run/faith/p07_sun_carry_practice.gd")
const C := preload("res://core/run/faith/p07_sun_carry.gd")
const W := preload("res://ui/game/p07_sun_carry_window.gd")
const STEPS: Array[String] = ["start", "pair_a1", "a1_recv_a", "a1_keep", "p_short", "p_block", "p_guard", "single", "s_short",
	"s_guard", "s_drained", "restart", "close_window"]
const SEED := 20261216

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _table := false
var _w: P07SunCarryWindow = null
var _gone := false
var _opened := false
var _host: Control = null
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
	_shot = String(opts.get("shot", ""))
	_replay = opts.has("replay") or _shot != ""
	_table = opts.has("table")
	_lang = String(opts.get("lang", "zh"))
	UiText.lang = _lang
	if _table:
		print(table())
		finish(0)
		return
	var tier := OS.get_environment("PACKSDC_TEXT_SIZE")
	if tier != "":
		_tier = tier
		UiTheme.pinned_text_size = StringName(tier)
		UiTheme.set_text_size(StringName(tier))
	UiTheme.install()
	root.size = Vector2i(1600, 900)
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_host)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


func _open() -> void:
	_uid0 = ItemInstance._next_uid
	_files0 = user_files()
	if _replay:
		_mute(true)
	seed(SEED)
	_rand0 = randi()
	seed(SEED)
	_w = P07SunCarryWindow.open(_host)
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
		var path := "%s/p07_l202_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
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


## The window's text holds this template's longest fixed piece
func _has(key: String) -> bool:
	var best := ""
	for piece in W.tx(key).split("%"):
		var bit := piece.substr(1) if piece.length() > 0 and piece[0] in ["s", "d"] else piece
		if bit.length() > best.length():
			best = bit
	return (_w.list_text() + "\n" + _w.report_text()).contains(best)


func _says(text: String) -> bool:
	return _w.report_text().contains(text)


func _press(keys: Dictionary, k: Variant) -> void:
	var b: Button = keys.get(k, null)
	if b != null and not b.disabled:
		b.pressed.emit()
	else:
		_expect("key %s on screen" % str(k), false)


func _fight() -> Dictionary:
	_w.fight_key.pressed.emit()
	for side in ["keep", "carry"]:
		var r: Dictionary = _w.result.get(side, {})
		print("   %s: dealt %s · %s" % [side, W.num(int(r.get("dealt", 0))), _w.end_cell(r) if not r.is_empty() else "-"])
	for line in _w.time_lines():
		print("     ", line)
	print("   ", _w.sum_line() if String(_w.result["carry"]["account"]["closed"]) == "" else "-", " · ", _w.check_line(), " · ", _w.verdict_line())
	return _w.result


## The side-by-side row named [param key] ([as is, carried]; [] = none)
func _row_of(key: String) -> Array:
	for row in _w.table_rows():
		if String(row[0]) == W.tx(key):
			return [String(row[1]), String(row[2])]
	return []


func _fp(v: float) -> int:
	return StatMath.from_float(v)


## [param base] with the basic day bonus on top (the real rule's numbers)
func _day(base: float) -> int:
	return StatMath.mul(_fp(base), StatMath.ONE + StatMath.from_percent(int(roundf(C.basic()))))


func _acc() -> Dictionary:
	return _w.result["carry"]["account"]


func _net() -> int:
	return int(_acc()["gain"]) + int(_acc()["loss"])


## The same strikes, the same draws, the preview changed nothing: the window says so
func _same_fight() -> bool:
	var ch: Dictionary = _w.result["checks"]
	return bool(ch["fires_same"]) and bool(ch["rolls_same"]) and bool(ch["same_as_base"]) and _says(_w.check_line()) and _w.check_line() != W.tx("chk_bad")


func _do(step: String) -> void:
	print("STEP %d/%d %s" % [_i + 1, STEPS.size(), step])
	match step:
		"start":
			_expect("opens at one weapon, the plain foe, marked as practice; receiver the only weapon, the choice to give",
				_w.title == W.tx("title") and _w._badge.text == W.tx("badge") and _w.group == P.GROUP_SINGLE and _w.scene == "s_even"
				and _w.recv == "a" and _w.choice == W.CARRY and _has("e_none") and _has("r_1") and _has("r_3"))
			_expect("two groups, four samples, one receiver, two choices", _w.group_keys.size() == 2 and _w.scene_keys.size() == 4
				and _w.recv_keys.size() == 1 and _w.choice_keys.size() == 2 and _w.result.is_empty())
		"pair_a1":
			_press(_w.group_keys, P.GROUP_PAIR)
			_expect("two weapons: the borrowed 40 / 80 first, receiver the heavier one, marked as borrowed",
				_w.scene == "p_a1" and _w.recv == "b" and _w.recv_keys.size() == 2 and _has("f_borrowed"))
			_fight()
			var day := _row_of("row_day")
			var night := _row_of("row_night")
			_expect("day's first hit: as is %s, carried %s" % [W.num(_day(40.0)), W.num(_fp(40.0))], day == [W.num(_day(40.0)), W.num(_fp(40.0))])
			_expect("receiver's first night hit: as is %s, carried %s" % [W.num(_fp(80.0)), W.num(_fp(80.0) + _day(40.0) - _fp(40.0))],
				night == [W.num(_fp(80.0)), W.num(_fp(80.0) + _day(40.0) - _fp(40.0))])
			_expect("equal defense: no total made up (%s both ways), said as even" % W.num(int(_w.result["keep"]["dealt"])),
				int(_w.result["keep"]["dealt"]) == int(_w.result["carry"]["dealt"]) and _net() == 0 and _says(W.tx("n_even")))
			_expect("found, same strikes and draws", bool(_acc()["discovered"]) and _says(W.tx("v_found") % W.num(int(_acc()["gain"]))) and _same_fight())
		"a1_recv_a":
			_press(_w.recv_keys, "a")
			_fight()
			_expect("the other weapon hits first at night and does not take it", (_acc()["passes"] as Array).size() > 0 and _has("l_pass"))
			_expect("the light weapon takes it at night: %s → %s" % [W.num(_fp(40.0)), W.num(_day(40.0))], _row_of("row_night") == [W.num(_fp(40.0)), W.num(_day(40.0))])
			_expect("same strikes and draws", _same_fight())
		"a1_keep":
			_press(_w.choice_keys, W.KEEP)
			_expect("the choice clears the fight", _w.result.is_empty() and _has("e_none"))
			_fight()
			_expect("keep as is: said, and the as-is column marked as the choice", _w.choice == W.KEEP and _says(W.tx("v_keep"))
				and _says(W.tx("h_mine") % W.tx("h_keep")) and not _says(W.tx("h_mine") % W.tx("h_carry")))
		"p_short":
			_press(_w.scene_keys, "p_short")
			_fight()
			var keep: Dictionary = _w.result["keep"]
			var carry: Dictionary = _w.result["carry"]
			_expect("over by day: what was given went unused at the fight's end", (_acc()["lapses"] as Array).size() == 1
				and String((_acc()["lapses"] as Array)[0]["why"]) == String(C.L_FIGHT_END) and _has("l_lapse_end") and _says(W.tx("v_lost")))
			_expect("carried, the foe fell later (%s s against %s s)" % [W.secs(int(carry["dead_at"])), W.secs(int(keep["dead_at"]))],
				int(carry["dead_at"]) > int(keep["dead_at"]) and _says(W.tx("o_later") % W.secs(int(carry["dead_at"]) - int(keep["dead_at"]))))
		"p_block":
			_press(_w.scene_keys, "p_block")
			_fight()
			_expect("flat block: one fixed amount clears the block better at night (%s more in all)" % W.num(_net()),
				_net() > 0 and _says(W.tx("n_up") % W.num(_net())) and bool(_acc()["discovered"]) and _same_fight())
		"p_guard":
			_press(_w.scene_keys, "p_guard")
			_expect("the foe's block by day and at night shown", _has("f_night"))
			_fight()
			_expect("higher block at night: less in all (%s), said honestly" % W.num(-_net()), _net() < 0 and _says(W.tx("n_down") % W.num(-_net()))
				and int(_w.result["keep"]["dealt"]) - int(_w.result["carry"]["dealt"]) == -_net() and bool(_acc()["sure"]))
		"single":
			_press(_w.group_keys, P.GROUP_SINGLE)
			_expect("back to one weapon: the plain foe, the only receiver, the choice to give", _w.scene == "s_even" and _w.recv == "a" and _w.choice == W.CARRY)
			_fight()
			_expect("one weapon, plain foe: given by day, taken at night, even", (_acc()["gives"] as Array).size() > 0 and (_acc()["cashes"] as Array).size() > 0
				and _net() == 0 and _says(W.tx("n_even")) and _same_fight())
		"s_short":
			_press(_w.scene_keys, "s_short")
			_fight()
			var keep: Dictionary = _w.result["keep"]
			var carry: Dictionary = _w.result["carry"]
			_expect("could end by day: carried, the foe falls only at night (%s s against %s s)" % [W.secs(int(carry["dead_at"])), W.secs(int(keep["dead_at"]))],
				int(keep["dead_at"]) >= 0 and int(carry["dead_at"]) > int(keep["dead_at"]) and _has("o_later"))
			_expect("taken on the hit that fells it anyway: said as such, not as blocked", _has("l_over") and not _has("l_same") and _says(W.tx("v_over")))
		"s_guard":
			_press(_w.scene_keys, "s_guard")
			_fight()
			_expect("taken at night but blocked: the foe lost the same, not a discovery", (_acc()["cashes"] as Array).size() > 0
				and int(_acc()["gain"]) == 0 and _has("l_same") and not _has("l_over") and _says(W.tx("v_zero")) and not bool(_acc()["discovered"]))
			_expect("what the day lost is still counted (%s)" % W.num(-int(_acc()["loss"])), int(_acc()["loss"]) < 0 and _says(W.tx("n_down") % W.num(-_net())))
		"s_drained":
			_press(_w.scene_keys, "s_drained")
			_expect("your stamina shown", _has("f_stamina"))
			_fight()
			var lapses: Array = _acc()["lapses"]
			_expect("out of stamina: it never struck that night, lost when the day came again",
				not lapses.is_empty() and String(lapses[0]["why"]) == String(C.L_DAY_AGAIN) and int(lapses[0]["seen"]) == 0 and _has("l_idle") and _says(W.tx("v_lost")))
		"restart":
			_w.restart_key.pressed.emit()
			_expect("start over: nothing fought, the receiver and the choice back to the first ones", _w.result.is_empty() and _w.recv == "a"
				and _w.choice == W.CARRY and _has("e_none"))
		"close_window":
			_w.back_key.pressed.emit()
			_expect("back closes the practice", _w.is_closed() and (_gone or _w.is_queued_for_deletion()))


#region tables
func _row(cells: Array) -> String:
	return "| " + " | ".join(PackedStringArray(cells.map(func(c) -> String: return str(c)))) + " |"


func _n(fp: int) -> String:
	return W.num(fp)


func _s(fp: int) -> String:
	return W.secs(fp)


func _key(r: Dictionary, uid: int) -> String:
	var k := P.key_of(r, uid)
	return k if k != "" else str(uid)


## A fight's own lines, by time, short
func _lines_text(r: Dictionary) -> String:
	var parts: PackedStringArray = []
	var landed := {}
	for raw in r["lines"]:
		var l := raw as Dictionary
		if String(l["act"]) == String(C.A_LANDED):
			landed["%s/%d" % [String(l["of"]), int(l["t"])]] = l
	for raw in r["lines"]:
		var l := raw as Dictionary
		var t := _s(int(l["t"]))
		match StringName(String(l["act"])):
			C.A_CLOSED:
				parts.append("关闭 %s" % String(l["why"]))
			C.A_GIVE, C.A_CASH:
				var eff: Dictionary = landed.get("%s/%d" % [String(l["act"]), int(l["t"])], {})
				parts.append("%ss %s %s %s %s→%s%s · 目标 %s%s" % [t, _key(r, int(l["uid"])), "让" if String(l["act"]) == String(C.A_GIVE) else "取",
					_n(int(l["diff"])), _n(int(l["raw_before"])), _n(int(l["raw_after"])), " 暴击" if bool(l.get("crit", false)) else "",
					_signed(int(eff["change"])) if not eff.is_empty() else "?", "" if eff.is_empty() or bool(eff["sure"]) else "（不确定）"])
			C.A_PASS:
				parts.append("%ss %s 放过" % [t, _key(r, int(l["uid"]))])
			C.A_SKIP:
				parts.append("%ss %s 不让（%s）" % [t, _key(r, int(l["uid"])), String(l["why"])])
			C.A_LAPSE:
				parts.append("%ss 作废 %s（%s，夜里出手 %d）" % [_s(int(l["at"])), _n(int(l["diff"])), String(l["why"]), int(l["seen"])])
			C.A_UNDO:
				parts.append("%ss 撤回 %s" % [t, String(l["of"])])
	return "<br>".join(parts) if not parts.is_empty() else "—"


func _signed(fp: int) -> String:
	return ("+" if fp >= 0 else "-") + _n(absi(fp))


func _end_text(r: Dictionary) -> String:
	return ("%ss 倒下" % _s(int(r["dead_at"]))) if int(r["dead_at"]) >= 0 else ("打满 %ss" % _s(int(r["end"])))


## The comparison tables: every sample and receiver, the refusals in a real fight, the noon card
func table() -> String:
	var out: PackedStringArray = []
	var sun := P.sun_effect(P.sun_rule())
	out.append("## 数字（真实日神恩赐第 0 部分）")
	out.append("")
	out.append("白昼 %s 秒 · 黑夜 %s 秒 · 白昼增伤 %s%%（基础 %s%%）· 黑夜急速 %s%% · 种子 %d · %s 秒" % [str(sun.day_sec), str(sun.night_sec), str(sun.day_damage),
		str(C.basic()), str(sun.night_haste), P.SEED, str(P.SECONDS)])
	out.append("")
	out.append("## 全部样本 × 接收者（原样 = 只预览；借明 = 真让出）")
	out.append("")
	out.append(_row(["样本", "接收者", "借明这一场（时间 件 让/取 差额 前→后 · 对目标）", "共打出 原样 / 借明", "结局 原样 / 借明", "少打 / 多打 / 净", "出手 / 抽取（窗口内）", "预览不改", "发现"]))
	out.append(_row(["---", "---", "---", "---", "---", "---", "---", "---", "---"]))
	for scene in P.SINGLE_SCENES + P.PAIR_SCENES:
		for k in P.keys_of(scene):
			var c := P.compare(scene, k)
			var keep: Dictionary = c["keep"]
			var carry: Dictionary = c["carry"]
			var acc: Dictionary = carry["account"]
			var ch: Dictionary = c["checks"]
			out.append(_row([scene, k, _lines_text(carry), "%s / %s" % [_n(int(keep["dealt"])), _n(int(carry["dealt"]))],
				"%s / %s" % [_end_text(keep), _end_text(carry)], "%s / %s / %s" % [_n(-int(acc["loss"])), _n(int(acc["gain"])), _n(int(acc["gain"]) + int(acc["loss"]))],
				"%s %d/%d · %s %d/%d" % ["同" if bool(ch["fires_same"]) else "异", ch["fires"][0], ch["fires"][1], "同" if bool(ch["rolls_same"]) else "异", ch["rolls"][0], ch["rolls"][1]],
				String(keep["sig"]) == String(c["base"]["sig"]), acc["discovered"]]))
	out.append("")
	out.append("## 拒绝（真实一战，s_even，接收者 a）")
	out.append("")
	out.append(_row(["条件", "关闭原因", "与无演练一模一样"]))
	out.append(_row(["---", "---", "---"]))
	var base_sig := String(P.run("s_even", "a", P.MODE_BASE)["sig"])
	for row in [["日蚀", {"eclipse_sun": true}, -1], ["月蚀", {"eclipse_moon": true}, -1], ["黄昏尾巴 2 秒", {"dusk_sec": 2.0}, -1],
			["黎明尾巴 2 秒", {"dawn_sec": 2.0}, -1], ["日落当息", {"rest_heal": 2.0}, -1], ["永昼", {"eternal_day": 1.0, "night_sec": 0.0}, -1],
			["没有黑夜", {"night_sec": 0.0}, -1], ["昼增量低于基础", {"day_damage": 10.0}, -1], ["接收者不在", {}, 999], ["没选接收者", {}, 0]]:
		var tuned := P.run("s_even", "a", P.MODE_CARRY, P.SEED, row[1], int(row[2]))
		var same := String(tuned["sig"]) == String(P.run("s_even", "a", P.MODE_BASE, P.SEED, row[1])["sig"])
		out.append(_row([row[0], String(tuned["account"]["closed"]), same]))
	out.append("")
	out.append("## 正午（白昼增伤 25%%：只让基础 %s%%，多出的留着）" % str(C.basic()))
	out.append("")
	var noon := P.run("s_even", "a", P.MODE_CARRY, P.SEED, {"day_damage": 25.0})
	out.append(_row(["样本", "借明这一场"]))
	out.append(_row(["---", "---"]))
	out.append(_row(["s_even a，day_damage 25", _lines_text(noon)]))
	out.append("")
	out.append("原样一场（无演练）签名 %s；同一样本重复跑签名一致：%s" % [base_sig, base_sig == String(P.run("s_even", "a", P.MODE_BASE)["sig"])])
	return "\n".join(out)
#endregion
