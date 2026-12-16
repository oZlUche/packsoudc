## P07-L2-04 brute held-rage practice (nothing is saved, no real run is touched):
##     godot --path . --script res://tools/p07/p07_brute_delay.gd                     <- open the practice, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_brute_delay.gd -- --replay [--lang=zh|en]
##                                                                                    <- auto replay, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_brute_delay.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                                    <- same replay, one screenshot per step
##     godot --headless --path . --script res://tools/p07/p07_brute_delay.gd -- --table
##                                                                                    <- the comparison tables (markdown) on stdout
## Samples: [P07BruteDelayPractice] (the brute god's real rage rule from real cards, borrowed weapon / blows / Health,
## fixed seed). Text size: PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = every step matched. Replay also checks the item
## uid counter, the global random stream and every file under user:// (logs and caches left out) are untouched.
extends CliTool

const P := preload("res://core/run/faith/p07_brute_delay_practice.gd")
const C := preload("res://core/run/faith/p07_brute_delay.gd")
const E := preload("res://core/run/faith/p07_brute_delay_effect.gd")
const W := preload("res://ui/game/p07_brute_delay_window.gd")
const STEPS: Array[String] = ["start", "a1_fast", "a1_slow", "a1_early", "a1_odd", "a1_odd_early", "a1_bare", "a1_keep", "a2_block",
	"a2_one", "a2_second", "a2_overlap", "a2_edge", "a2_dead", "a2_end", "a2_blood", "a2_lasting", "a2_linger", "restart", "close_window"]
const SEED := 20261216

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _table := false
var _w: P07BruteDelayWindow = null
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
	_w = P07BruteDelayWindow.open(_host)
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
		var path := "%s/p07_l204_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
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
		b.grab_focus()     # QA-Brute-Delay: as by keyboard, the ring shows on the chip
		b.pressed.emit()
	else:
		_expect("key %s on screen" % str(k), false)


func _fight() -> Dictionary:
	_w.fight_key.pressed.emit()
	for row in _w.table_rows():
		print("     | %s |" % " | ".join(PackedStringArray((row as Array).map(func(c) -> String: return str(c)))))
	for line in _w.time_lines():
		print("     ", line)
	print("   ", _w.check_line(), " · ", _w.verdict_line())
	return _w.result


func _fp(v: float) -> int:
	return StatMath.from_float(v)


## The stacks of own hits as is / held
func _stacks(side: String) -> Array:
	return (_w.result[side]["hits"] as Array).map(func(h: Dictionary) -> int: return int(h["stacks"]))


func _acc() -> Dictionary:
	return _w.result["held"]["account"]


func _changes() -> Array:
	return _w.hit_rows().map(func(r: Dictionary) -> int: return int(r["change"]))


## The same gains, strikes, free strikes and draws, and the window says so
func _same_fight() -> bool:
	return _w.same_fight() and _says(_w.check_line()) and _w.check_line() != W.tx("chk_bad")


func _verdict(key: String) -> bool:
	return _w.verdict_line() == W.tx(key) and _says(W.tx(key))


func _do(step: String) -> void:
	print("STEP %d/%d %s" % [_i + 1, STEPS.size(), step])
	match step:
		"start":
			_expect("opens at the rhythm group, 8 stacks, fast, full, marked as practice; the choice to hold",
				_w.title == W.tx("title") and _w._badge.text == W.tx("badge") and _w.group == P.GROUP_A1 and _w.scene == "a1_fast"
				and _w.rhythm == P.RHYTHM_FAST and _w.length == P.LENGTH_FULL and _w.choice == W.HOLD and _has("e_none") and _has("r_1") and _has("r_3"))
			_expect("two groups, three samples, two rhythms, two lengths, two choices", _w.group_keys.size() == 2 and _w.scene_keys.size() == 3
				and _w.rhythm_keys.size() == 2 and _w.length_keys.size() == 2 and _w.choice_keys.size() == 2 and _w.result.is_empty())
			_expect("the real rage shown: 1 stack per 2 Health, 4 s, +0.5% a stack, the boon by name", _has("f_rage") and _has("f_per")
				and _w.list_text().contains(W.card("temper")) and _has("f_borrowed"))
		"a1_fast":
			_fight()
			_expect("2, 4, 6 s: 8, 8, 0 as is → 4, 8, 4 held", _stacks("base").slice(0, 3) == [8, 8, 0] and _stacks("held").slice(0, 3) == [4, 8, 4])
			_expect("change -0.8, 0, +0.8 by hit", _changes().slice(0, 3) == [-_fp(0.8), 0, _fp(0.8)] and _w.table_rows()[0][3] == "-0.8" and _w.table_rows()[2][3] == "+0.8")
			_expect("the 2 s hit shows the 4 held back", String(_w.table_rows()[0][2]).contains(W.tx("c_wait") % "4"))
			_expect("split, in at 3 s, as-is rage faded at 5 s before the 6 s hit", _says(W.tx("l_split") % ["1.0", "4", "5.0", "4", "3.0"])
				and _says(W.tx("l_enter") % ["3.0", "4", "7.0"]) and _says(W.tx("l_plain") % ["5.0", "6.0"]))
			_expect("found at 6 s, +0.8; same gains, strikes and draws", _says(W.tx("v_found") % ["6.0", W.really({"lost": _fp(0.8)})]) and _same_fight())
			_expect("sum: 0.8 less held back, 0.8 more once in, even", _says(W.tx("sum") % ["0.8", "0.8", W.tx("n_even")]))
		"a1_slow":
			_press(_w.rhythm_keys, P.RHYTHM_SLOW)
			_expect("slow: the weapon strikes every 2.6 s", _w.list_text().contains("2.6") and _w.result.is_empty())
			_fight()
			_expect("2.6, 5.2 s: 8, 0 → 4, 4; found at 5.2 s", _stacks("base") == [8, 0, 0] and _stacks("held") == [4, 4, 0]
				and _says(W.tx("v_found") % ["5.2", W.really({"lost": _fp(0.8)})]))
		"a1_early":
			_press(_w.rhythm_keys, P.RHYTHM_FAST)
			_press(_w.length_keys, P.LENGTH_EARLY)
			_fight()
			_expect("over at 4.5 s: 8, 8 → 4, 8; the held stacks came in but never paid", _stacks("base") == [8, 8] and _stacks("held") == [4, 8]
				and _verdict("v_no_hit"))
			_expect("a real cost said honestly: 0.8 less in all; ran the full 4.5 s picked", _says(W.tx("n_down") % "0.8") and String(_w.table_rows()[2][3]) == "-0.8"
				and String(_w.table_rows()[3][1]) == W.tx("c_full") % "4.5")
		"a1_odd":
			_press(_w.scene_keys, "a1_odd")
			_expect("a new sample: fast, full again", _w.rhythm == P.RHYTHM_FAST and _w.length == P.LENGTH_FULL)
			_fight()
			_expect("5 stacks: 3 at once, 2 held; 5, 5, 0 → 3, 5, 2", _says(W.tx("l_split") % ["1.0", "3", "5.0", "2", "3.0"])
				and _stacks("base").slice(0, 3) == [5, 5, 0] and _stacks("held").slice(0, 3) == [3, 5, 2] and _says(W.tx("v_found") % ["6.0", W.really({"lost": _fp(0.4)})]))
		"a1_odd_early":
			_press(_w.length_keys, P.LENGTH_EARLY)
			_fight()
			_expect("no time to strike: 3, 5; the held 2 unused; 0.4 less", _stacks("held") == [3, 5] and _verdict("v_no_hit") and _says(W.tx("n_down") % "0.4"))
		"a1_bare":
			_press(_w.scene_keys, "a1_bare")
			_expect("no boon named", _has("f_no_cards") and not _has("f_per"))
			_fight()
			_expect("stacks still 4, 8, 4; no damage change claimed", _stacks("held").slice(0, 3) == [4, 8, 4] and _changes().filter(func(x: int) -> bool: return x != 0).is_empty()
				and String(_w.table_rows()[0][3]) == W.tx("c_none") and not _has("sum") and _verdict("v_bare"))
		"a1_keep":
			_press(_w.scene_keys, "a1_fast")
			_press(_w.choice_keys, W.KEEP)
			_expect("the choice clears the fight", _w.result.is_empty() and _has("e_none"))
			_fight()
			_expect("keep as is: said, and the as-is column marked as the choice", _w.choice == W.KEEP and _says(W.tx("v_keep"))
				and _says(W.tx("h_mine") % W.tx("h_keep")) and not _says(W.tx("h_mine") % W.tx("h_held")))
		"a2_block":
			_press(_w.group_keys, P.GROUP_A2)
			_expect("edge cases: ten samples, no rhythm keys", _w.scene == "a2_block" and _w.scene_keys.size() == 10 and _w.rhythm_keys.is_empty()
				and _w.length_keys.is_empty() and _has("f_block"))
			_fight()
			var first: Dictionary = (_w.result["held"]["blows"] as Array)[0]
			_expect("the 1 s blow fully blocked gives nothing; the 1.4 s one gives 10, split 5 / 5", int(first["lost"]) == 0
				and _w.result["held"]["gains"] == [[_fp(1.4), 10]] and _says(W.tx("l_split") % ["1.4", "5", "5.4", "5", "3.4"]))
		"a2_one":
			_press(_w.scene_keys, "a2_one")
			_fight()
			_expect("one stack: not held, nothing split", _says(W.tx("l_skip_one") % ["1.0", "1"]) and _verdict("v_no_split") and _same_fight())
		"a2_second":
			_press(_w.scene_keys, "a2_second")
			_fight()
			_expect("one stack at 1 s not held, the 6 at 1.4 s split 3 / 3", _says(W.tx("l_skip_one") % ["1.0", "1"])
				and _says(W.tx("l_split") % ["1.4", "3", "5.4", "3", "3.4"]))
		"a2_overlap":
			_press(_w.scene_keys, "a2_overlap")
			_fight()
			_expect("the second gain keeps its own clock: 8, 12, 4, 0 → 4, 12, 8, 0", _says(W.tx("l_gain") % ["2.0", "4"])
				and _stacks("base") == [8, 12, 4, 0] and _stacks("held") == [4, 12, 8, 0] and _same_fight())
		"a2_edge":
			_press(_w.scene_keys, "a2_edge")
			_fight()
			_expect("hits right at the entry and the ends see the stacks before: 0,8,8,8,8,0,0,0 → 0,4,4,8,8,4,4,0",
				_stacks("base") == [0, 8, 8, 8, 8, 0, 0, 0] and _stacks("held") == [0, 4, 4, 8, 8, 4, 4, 0] and _says(W.tx("v_found") % ["6.0", W.really(_acc()["found"])]))
		"a2_dead":
			_press(_w.scene_keys, "a2_dead")
			_fight()
			_expect("down at 2.4 s before the held 4 come in", _says(W.tx("l_lapse_dead") % ["2.4", "4"]) and _says(W.tx("c_me_down") % "2.4") and _verdict("v_not_in"))
		"a2_end":
			_press(_w.scene_keys, "a2_end")
			_fight()
			_expect("the foe falls at 2 s: the held 4 never come in, nothing carried over", _says(W.tx("l_lapse_end") % ["2.0", "4"])
				and _says(W.tx("c_foe_down") % "2.0") and _verdict("v_not_in"))
		"a2_blood":
			_press(_w.scene_keys, "a2_blood")
			_expect("blood for blood shown by name", _w.list_text().contains(W.card("blood")) and _has("f_strike"))
			_fight()
			_expect("30 stacks split 15 / 15; blood for blood struck once in both", _says(W.tx("l_split") % ["1.0", "15", "5.0", "15", "3.0"])
				and int(_w.result["base"]["strikes"]) == 1 and int(_w.result["held"]["strikes"]) == 1 and _says(W.tx("chk_strikes") % [W.card("blood"), "1"]))
		"a2_lasting":
			_press(_w.scene_keys, "a2_lasting")
			_fight()
			_expect("a boon that restarts the clock: not this fight, both fights the same", _says(W.tx("l_closed") % (W.tx("x_refresh") % W.card("lasting")))
				and _says(W.tx("chk_same")) and _w.verdict_line() == "")
		"a2_linger":
			_press(_w.scene_keys, "a2_linger")
			_fight()
			_expect("a boon that brings rage back: not this fight, both fights the same", _says(W.tx("l_closed") % (W.tx("x_linger") % W.card("linger")))
				and _says(W.tx("chk_same")))
		"restart":
			_w.restart_key.pressed.emit()
			_expect("start over: same sample, nothing fought, the choice to hold", _w.result.is_empty() and _w.scene == "a2_linger" and _w.choice == W.HOLD and _has("e_none"))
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


static func _signed(fp: int) -> String:
	return W.signed(fp)


## A fight's own lines (and gains), by time, short
func _lines_text(r: Dictionary) -> String:
	var parts: PackedStringArray = []
	for raw in r["log"]:
		var e := raw as BattleEvent
		if e == null or e.name != BattleEvent.EFFECT_RESOLVED:
			continue
		var p := e.payload
		var t := _s(e.time)
		if e.side == 0 and String(p.get("key", "")) == "brute_strike":
			parts.append("%ss 得 %d" % [t, int(p.get("count", 0))])
			continue
		if String(p.get("effect", "")) != C.KEY:
			continue
		match String(p.get("act", "")):
			E.A_CLOSED:
				parts.append("关闭 %s" % String(p["why"]))
			E.A_SPLIT:
				parts.append("%ss 拆 %d→%d+%d（进 %ss，止 %ss；即用止 %ss；%s）" % [t, int(p["n"]), int(p["now"]), int(p["later"]), _s(int(p["due"])), _s(int(p["end"])),
					_s(int(p["now_end"])), String(p["src"])])
			E.A_SKIP:
				parts.append("%ss 不压 %d（%s）" % [t, int(p["n"]), String(p["why"])])
			E.A_ENTER:
				parts.append("%ss 进 %d（晚 %ss）" % [t, int(p["n"]), _s(int(p["late"]))])
			E.A_NOW_END:
				parts.append("%ss 即用散" % t)
			E.A_HELD_END:
				parts.append("%ss 暂存散" % t)
			E.A_FOUND:
				parts.append("%ss 发现 %s 实多 血 %s 甲 %s 落 %s" % [_s(int(p["at"])), _signed(int(p["delta"])), _n(int(p.get("lost", 0))),
					_n(int(p.get("shield", 0))), _n(int(p["amount"]))])
			E.A_NO_EFFECT:
				parts.append("%ss 不算 %s（%s）" % [_s(int(p["at"])), _signed(int(p.get("delta", 0))), String(p["why"])])
			E.A_LAPSE:
				parts.append("%ss 作废 %d（%s）" % [t, int(p["later"]), String(p["why"])])
			E.A_END:
				parts.append("终：%s" % String(p["why"]))
	return "<br>".join(parts) if not parts.is_empty() else "—"


## Per hit: time as-is-stacks/raw → held-stacks(+held back)/raw delta
func _hits_text(c: Dictionary) -> String:
	var bh: Array = c["base"]["hits"]
	var hh: Array = c["held"]["hits"]
	var hl := P.lines(c["held"], E.A_HIT)
	var parts: PackedStringArray = []
	for i in maxi(bh.size(), hh.size()):
		var b: Dictionary = bh[i] if i < bh.size() else {}
		var h: Dictionary = hh[i] if i < hh.size() else {}
		var wait := int(hl[i].get("held", 0)) if i < hl.size() else 0
		var cell := "%ss %s→%s" % [_s(int(h.get("t", b.get("t", 0)))), ("%d/%s" % [int(b["stacks"]), _n(int(b["raw"]))]) if not b.is_empty() else "—",
			("%d%s/%s" % [int(h["stacks"]), ("（暂存 %d）" % wait) if wait > 0 else "", _n(int(h["raw"]))]) if not h.is_empty() else "—"]
		if not b.is_empty() and not h.is_empty():
			cell += " %s" % _signed(int(h["raw"]) - int(b["raw"]))
		parts.append(cell)
	return "<br>".join(parts) if not parts.is_empty() else "—"


func _end_text(r: Dictionary) -> String:
	match int(r["winner"]):
		0:
			return "对手 %ss 倒" % _s(int(r["end"]))
		1:
			return "你 %ss 倒" % _s(int(r["end"]))
	return "未分胜负（末拍 %ss）" % _s(int(r["end"]))


## The comparison tables: every sample (A1 with every rhythm and length), real cards
func table() -> String:
	var out: PackedStringArray = []
	var fx := P.rage_in(P.rage_rule({"temper": 1}))
	out.append("## 数字（真实蛮神怒气，恩赐【急躁】×1）")
	out.append("")
	out.append("每掉 %s 点生命 1 层 · 持续 %s 秒 · 每层伤害 +%s%% · 节拍 %s 秒 · 种子 %d · 默认 %s 秒" % [str(fx.hp_per_stack), str(fx.duration_sec), str(fx.damage_per),
		str(BruteRage.STEP), P.SEED, str(P.SECONDS)])
	out.append("")
	out.append("## 全部样本（逐击：时刻 原样层/伤害 → 压怒层（暂存）/伤害 增量）")
	out.append("")
	out.append(_row(["样本", "出手 / 时长", "逐击", "压怒这一场（时间线）", "共打出 原样 / 压怒", "结局 原样 / 压怒", "得层 / 出手 / 免费 / 抽取", "无演练签名相同"]))
	out.append(_row(["---", "---", "---", "---", "---", "---", "---", "---"]))
	var runs: Array = []
	for sc in P.PICK_A1:
		for rh in [P.RHYTHM_FAST, P.RHYTHM_SLOW]:
			for ln in [P.LENGTH_FULL, P.LENGTH_EARLY]:
				runs.append([sc, rh, ln])
	for sc in P.A2_SCENES:
		runs.append([sc, "", ""])
	for row in runs:
		var tune := P.tune_of(String(row[0]), String(row[1]), String(row[2]))
		var c := P.play(String(row[0]), P.SEED, tune)
		var b: Dictionary = c["base"]
		var h: Dictionary = c["held"]
		var tb: Array = (b["hits"] as Array).map(func(x: Dictionary) -> int: return int(x["t"]))
		var th: Array = (h["hits"] as Array).map(func(x: Dictionary) -> int: return int(x["t"]))
		out.append(_row([row[0], ("%s / %s" % [row[1], row[2]]) if String(row[1]) != "" else "—", _hits_text(c), _lines_text(h),
			"%s / %s" % [_n(W.dealt(b)), _n(W.dealt(h))], "%s / %s" % [_end_text(b), _end_text(h)],
			"%s / %s / %s %d / %s" % ["同" if b["gains"] == h["gains"] else "异", "同" if tb == th else "异", "同" if int(b["strikes"]) == int(h["strikes"]) else "异",
				int(h["strikes"]), "同" if b["rolls"] == h["rolls"] else "异"],
			String(b["sig"]) == String(h["sig"])]))
	out.append("")
	out.append("签名 = 除压怒自己的行与观察行外，全部受伤、出手、效果与结束行。只有关闭（怒意延绵、余怒）与没有增伤来源时两场签名相同；其余因层数不同而伤害不同。")
	return "\n".join(out)
#endregion
