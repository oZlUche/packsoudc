## P07-L2-06 skill yield practice (nothing is saved, no real run is touched):
##     godot --path . --script res://tools/p07/p07_skill_yield.gd                      <- open the practice, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_skill_yield.gd -- --replay [--lang=zh|en]
##                                                                                     <- auto replay, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_skill_yield.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                                     <- same replay, one screenshot per step
##     godot --headless --path . --script res://tools/p07/p07_skill_yield.gd -- --table
##                                                                                     <- the comparison tables (markdown) on stdout
## Samples: [P07SkillYieldPractice] (the scheduler's own order, the skill god's real combo from real cards, borrowed
## weapon costs / cooldowns / damage, stamina and foe, fixed seed). Text size: PACKSDC_TEXT_SIZE=small|medium|large.
## Exit 0 = every step matched. Replay also checks the item uid counter, the global random stream and every file under
## user:// (logs and caches left out) are untouched.
extends CliTool

const P := preload("res://core/run/faith/p07_skill_yield_practice.gd")
const C := preload("res://core/run/faith/p07_skill_yield.gd")
const W := preload("res://ui/game/p07_skill_yield_window.gd")
const STEPS: Array[String] = ["start", "a1_five", "a1_seven", "a1_one", "a1_three", "a1_order", "a1_pair", "a1_ready", "a1_steady", "a1_zanshin",
	"a1_clumsy", "a2_third", "a2_step", "a2_second", "a2_same", "a2_swap", "a2_zero", "a2_steady", "a2_zanshin", "a2_preview", "restart", "close_window"]
const SEED := 20261216

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _table := false
var _w: P07SkillYieldWindow = null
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
	_w = P07SkillYieldWindow.open(_host)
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
		var path := "%s/p07_l206_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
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
		if b.focus_mode != Control.FOCUS_NONE:
			b.grab_focus()     # QA-Skill-Yield: the chip held shows its ring in the shots
		b.pressed.emit()
	else:
		_expect("key %s on screen" % str(k), false)


func _fight() -> Dictionary:
	_w.fight_key.pressed.emit()
	for row in _w.table_rows():
		print("     | %s |" % " | ".join(PackedStringArray((row as Array).map(func(c) -> String: return str(c).replace("\n", " / ")))))
	for line in _w.time_lines():
		print("     ", line)
	print("   ", _w.check_line(), " · ", _w.verdict_line(), (" · " + _w.preview_line()) if _w.preview_line() != "" else "")
	return _w.result


func _fp(v: float) -> int:
	return StatMath.from_float(v)


static func kn() -> String:
	return W.weapon("knife")


static func sw() -> String:
	return W.weapon("sword")


## The verdict is [param text] and the report says it
func _verdict(text: String) -> bool:
	return _w.verdict_line() == text and _says(text)


func _not(why: String) -> String:
	return W.tx("v_not") % why


func _account(mode: String) -> Dictionary:
	return P.combo_account(_w.result[mode])


func _do(step: String) -> void:
	print("STEP %d/%d %s" % [_i + 1, STEPS.size(), step])
	match step:
		"start":
			_expect("opens at one instant, stamina 5, the knife first and giving way, no card, marked as practice",
				_w.title == W.tx("title") and _w._badge.text == W.tx("badge") and _w.group == P.GROUP_A1 and _w.scene == "a1_five"
				and _w.order == P.ORDER_KNIFE and _w.yielder == "knife" and _w.card == P.CARD_NONE and _has("e_none") and _has("r_1") and _has("r_3"))
			_expect("two groups, four samples, two orders, two pairs, five card choices", _w.group_keys.size() == 2 and _w.scene_keys.size() == 4
				and _w.order_keys.size() == 2 and _w.pair_keys.size() == 2 and _w.card_keys.size() == 5 and _w.result.is_empty())
			_expect("the weapons, stamina 5 with no recovery, the real combo; borrowed said", _w.list_text().contains(W.tx("f_weapon") % [kn(), "1", "2", "1.0", "4"])
				and _w.list_text().contains(W.tx("f_weapon") % [sw(), "2", "5", "1.0", "8"]) and _w.list_text().contains(W.tx("f_stamina") % ["5", "0"])
				and _w.list_text().contains(W.tx("f_skill") % W.combo()) and _has("f_no_cards") and _has("f_borrowed"))
		"a1_five":
			_fight()
			var rows: Array = _w.table_rows()
			_expect("1 s as is: the knife strikes for 2 (combo 1), the sword misses for stamina (combo 0, next 1.99 s with the haste of 1 stack); 3 left, 1 cleared",
				String(rows[0][0]) == W.tx("c_time") % "1.0" and String(rows[0][1]) == "\n".join([W.tx("t_fired") % [kn(), "2", W.combo(), "1", "2.0"],
					W.tx("t_skipped") % [sw(), W.combo(), "0", "1.99"], W.tx("t_state") % ["3", W.combo(), "0"] + W.tx("t_break") % "1"]))
			_expect("1 s giving way: the knife lets it go (combo 0, next 2 s), the sword strikes for 5 (combo 1); 0 left", String(rows[0][2]) == "\n".join([W.tx("t_yield") % [kn(), W.combo(), "0", "2.0"],
				W.tx("t_fired") % [sw(), "5", W.combo(), "1", "2.0"], W.tx("t_state") % ["0", W.combo(), "1"]]))
			_expect("said: this time the knife gave way; the sword paid 5, 0 left", _says(W.tx("l_yield") % ["1.0", kn(), sw(), "5", kn(), "2", sw(), "5", kn(), "2.0"])
				and _says(W.tx("l_found") % ["1.0", sw(), "5", "0", W.combo()]))
			_expect("account: damage 4 / 8, combo 0 / 1, one break / none, missed 1 / 0, let go 0 / 1", _account("base")["breaks"] == 1 and _account("yield")["breaks"] == 0
				and int(_w.result["base"]["dealt_total"]) == _fp(4.0) and int(_w.result["yield"]["dealt_total"]) == _fp(8.0)
				and _account("base")["missed"] == 1 and _account("yield")["missed"] == 0 and _account("yield")["yielded"] == 1 and _account("yield")["end"] == 1)
			_expect("the fights part at 1 s; found", _w.check_line() == W.tx("chk_split") % "1.0" and _verdict(W.tx("v_found") % ["1.0", kn(), sw(), sw(), "5"]))
		"a1_seven":
			_press(_w.scene_keys, "a1_seven")
			_fight()
			_expect("stamina 7: both strike, no giving way; the fights the same", _says(W.tx("l_pass") % ["1.0", W.tx("w_both_afford") % "7"])
				and _w.check_line() == W.tx("chk_same") and _verdict(_not(W.tx("w_both_afford") % "7")))
		"a1_one":
			_press(_w.scene_keys, "a1_one")
			_fight()
			_expect("stamina 1: the knife cannot pay even alone", _says(W.tx("l_pass") % ["1.0", W.tx("w_short_yielder") % ["1", kn()]])
				and _w.check_line() == W.tx("chk_same") and _verdict(_not(W.tx("w_short_yielder") % ["1", kn()])))
		"a1_three":
			_press(_w.scene_keys, "a1_three")
			_fight()
			_expect("stamina 3: only the cheaper one; the sword cannot pay alone", _says(W.tx("l_pass") % ["1.0", W.tx("w_short_receiver") % ["3", sw()]])
				and _w.check_line() == W.tx("chk_same") and _verdict(_not(W.tx("w_short_receiver") % ["3", sw()])))
		"a1_order":
			_press(_w.scene_keys, "a1_five")
			_press(_w.order_keys, P.ORDER_SWORD)
			_expect("the sword placed first: said, nothing fought", _w.list_text().contains(W.tx("f_weapon") % [sw(), "1", "5", "1.0", "8"]) and _w.result.is_empty())
			_fight()
			_expect("the knife cannot give way to a sword that goes first: closed, the fights the same",
				_says(W.tx("l_closed") % (W.tx("w_order") % [sw(), kn()])) and _w.check_line() == W.tx("chk_same") and _verdict(_not(W.tx("w_order") % [sw(), kn()])))
		"a1_pair":
			_press(_w.pair_keys, "sword")
			_fight()
			var rows: Array = _w.table_rows()
			_expect("the sword gives way to the knife: the knife strikes for 2, 3 left, the combo goes on", String(rows[0][2]) == "\n".join([W.tx("t_yield") % [sw(), W.combo(), "0", "2.0"],
				W.tx("t_fired") % [kn(), "2", W.combo(), "1", "2.0"], W.tx("t_state") % ["3", W.combo(), "1"]]) and _verdict(W.tx("v_found") % ["1.0", sw(), kn(), kn(), "2"]))
		"a1_ready":
			_press(_w.order_keys, P.ORDER_KNIFE)
			_press(_w.pair_keys, "knife")
			_press(_w.card_keys, "ready")
			_expect("Ready Stance shown by name with its stacks", _w.list_text().contains(W.card_label("ready")) and _has("f_ready"))
			_fight()
			_expect("3 stacks to start: as is 4 cleared, giving way 4 kept", _account("base")["lost"] == 4 and _account("base")["end"] == 0 and _account("yield")["end"] == 4
				and String(_w.table_rows()[0][1]).ends_with(W.tx("t_state") % ["3", W.combo(), "0"] + W.tx("t_break") % "4"))
		"a1_steady":
			_press(_w.card_keys, "steady")
			_fight()
			_expect("Steady Hand alone: the one stack stays as is; nothing cleared either way", _account("base")["lost"] == 0 and _account("base")["kept"] == 1
				and _account("base")["end"] == 1 and _account("yield")["end"] == 1 and _says(W.tx("row_kept") % W.card_label("steady")))
		"a1_zanshin":
			_press(_w.card_keys, "zanshin")
			_fight()
			_expect("Zanshin: as is the break makes one extra strike for free; damage 8 either way", _account("base")["free"] == 1 and _account("yield")["free"] == 0
				and int(_w.result["base"]["dealt_total"]) == int(_w.result["yield"]["dealt_total"]) and _says(W.tx("row_free") % W.card_label("zanshin"))
				and String(_w.table_rows()[0][1]).contains(W.tx("t_free") % [W.weapon(W.short_of(_w.result["base"], int(_w.result["base"]["turns"][2][1]))), W.combo(), "1"]))
		"a1_clumsy":
			_press(_w.card_keys, "clumsy")
			_fight()
			_expect("Artless Art: as is the break deals 0.5 true damage; giving way none", int(_account("base")["pure"]) == _fp(0.5) and int(_account("yield")["pure"]) == 0
				and _says(W.tx("row_pure") % W.card_label("clumsy")))
		"a2_third":
			_press(_w.group_keys, P.GROUP_A2)
			_expect("edge cases: nine samples, no order, pair or card keys", _w.scene == "a2_third" and _w.scene_keys.size() == 9 and _w.order_keys.is_empty()
				and _w.pair_keys.is_empty() and _w.card_keys.is_empty())
			_fight()
			_expect("a third one due too: no giving way, the third strikes in its place", _says(W.tx("l_pass") % ["1.0", W.tx("w_third")])
				and String(_w.table_rows()[0][1]).contains(W.tx("t_fired").split(",")[0].split("，")[0] % W.weapon("third")) and _verdict(_not(W.tx("w_third"))))
		"a2_step":
			_press(_w.scene_keys, "a2_step")
			_fight()
			var rows: Array = _w.table_rows()
			_expect("due a step later: the sword at 1.0001 s on its own row, never together, nothing lined up", String(rows[0][0]) == W.tx("c_time") % "1.0"
				and String(rows[1][0]) == W.tx("c_time") % "1.0001" and _says(W.tx("l_not_together")) and _w.check_line() == W.tx("chk_same")
				and _verdict(_not(W.tx("w_not_together"))))
		"a2_second":
			_press(_w.scene_keys, "a2_second")
			_fight()
			_expect("given way at 1 s; together again at 2 s: already given way, as usual", _says(W.tx("l_yield") % ["1.0", kn(), sw(), "5", kn(), "2", sw(), "5", kn(), "2.0"])
				and _says(W.tx("l_pass") % ["2.0", W.tx("w_used")]) and _account("yield")["breaks"] == 1 and _verdict(W.tx("v_found") % ["1.0", kn(), sw(), sw(), "5"]))
		"a2_same":
			_press(_w.scene_keys, "a2_same")
			_fight()
			_expect("the same one named twice: closed", _says(W.tx("l_closed") % W.tx("w_same_item")) and _verdict(_not(W.tx("w_same_item"))))
		"a2_swap":
			_press(_w.scene_keys, "a2_swap")
			_expect("the swap said", _has("f_swapped"))
			_fight()
			_expect("a named weapon no longer there: closed", _says(W.tx("l_closed") % W.tx("w_missing")) and _verdict(_not(W.tx("w_missing"))))
		"a2_zero":
			_press(_w.scene_keys, "a2_zero")
			_fight()
			_expect("costs nothing: no giving way", _says(W.tx("l_pass") % ["1.0", W.tx("w_zero_cost")]) and _verdict(_not(W.tx("w_zero_cost"))))
		"a2_steady":
			_press(_w.scene_keys, "a2_steady")
			_fight()
			_expect("Ready Stance + Steady Hand: as is 4 → 2 kept, giving way 4", _account("base")["kept"] == 2 and _account("base")["end"] == 2
				and _account("yield")["end"] == 4 and _verdict(W.tx("v_found") % ["1.0", kn(), sw(), sw(), "5"]))
		"a2_zanshin":
			_press(_w.scene_keys, "a2_zanshin")
			_fight()
			_expect("Ready Stance + Zanshin: as is 4 cleared, one free strike, 1 again; giving way 4", _account("base")["free"] == 1 and _account("base")["end"] == 1
				and _account("yield")["end"] == 4)
		"a2_preview":
			_press(_w.scene_keys, "a2_preview")
			_fight()
			_expect("practise first, then as is: the as-is fight unchanged, the yield still once", bool(_w.result.get("preview_same", false)) and _says(W.tx("chk_preview"))
				and int(_w.result["yield"]["account"]["yield_at"]) == _fp(1.0) and _verdict(W.tx("v_found") % ["1.0", kn(), sw(), sw(), "5"]))
		"restart":
			_w.restart_key.pressed.emit()
			_expect("start over: same sample, nothing fought", _w.result.is_empty() and _w.scene == "a2_preview" and _has("e_none"))
		"close_window":
			_w.back_key.pressed.emit()
			_expect("back closes the practice", _w.is_closed() and (_gone or _w.is_queued_for_deletion()))


#region tables
func _row(cells: Array) -> String:
	return "| " + " | ".join(PackedStringArray(cells.map(func(c) -> String: return str(c)))) + " |"


static func _turns_text(out: Dictionary) -> String:
	var parts: PackedStringArray = []
	for x in out["turns"]:
		var who := P07SkillYieldWindow.short_of(out, int(x[1]))
		match String(x[2]):
			"fired":
				parts.append("%ss %s %s" % [W.secs(int(x[0])), who, "额外" if String(x[3]) == "free" else "出手付%s" % W.num(int(x[4]))])
			"skipped":
				parts.append("%ss %s 缺耐" % [W.secs(int(x[0])), who])
			"yield":
				parts.append("%ss %s 让出" % [W.secs(int(x[0])), who])
	return "<br>".join(parts) if not parts.is_empty() else "—"


static func _lines_text(out: Dictionary) -> String:
	var parts: PackedStringArray = []
	for l in out["lines"]:
		var p := l as Dictionary
		var t := W.secs(int(p["t"]))
		match String(p.get("act", "")):
			C.A_CLOSED:
				parts.append("关闭 %s" % String(p["why"]))
			C.A_PASS:
				parts.append("%ss 不让 %s（有 %s，要 %s+%s）" % [t, String(p["why"]), W.num(int(p["have"])), W.num(int(p["ny"])), W.num(int(p["nr"]))])
			C.A_YIELD:
				parts.append("%ss 让（有 %s，要 %s+%s），下次 %ss" % [t, W.num(int(p["have"])), W.num(int(p["ny"])), W.num(int(p["nr"])), W.secs(int(p["next"]))])
			C.A_FOUND:
				parts.append("%ss 发现 付 %s 剩 %s" % [t, W.num(int(p["paid"])), W.num(int(p["left"]))])
			C.A_MISSED:
				parts.append("%ss 没出手" % t)
			C.A_END:
				parts.append("终：%s" % String(p["why"]))
	return "<br>".join(parts) if not parts.is_empty() else "—"


static func _acc_text(out: Dictionary) -> String:
	var a := P.combo_account(out)
	return "伤 %s · 连击 %d · 断 %d 清 %d 留 %d · 额外 %d · 真伤 %s · 缺耐 %d · 让 %d · 耐力 %s" % [W.num(int(out["dealt_total"])), int(a["end"]), int(a["breaks"]),
		int(a["lost"]), int(a["kept"]), int(a["free"]), W.num(int(a["pure"])), int(a["missed"]), int(a["yielded"]), W.num(P.stamina_at(out, int(out["end"])))]


## The comparison tables: every A1 stamina, the 5-stamina sample with every order, pair and card, and the edge cases
func table() -> String:
	var out: PackedStringArray = []
	out.append("## 数字（真实技巧之神规则）")
	out.append("")
	out.append("借样：匕首耐力 2、制式短剑 5、淬火匕首 3，冷却都 %s 秒、不暴击；开战耐力 = 上限；种子 %d；默认 %s 秒（末拍 1.4 秒）" % [str(P.COOLDOWN), P.SEED, str(P.SECONDS)])
	out.append("")
	out.append("## 全部样本")
	out.append("")
	out.append(_row(["样本", "摆放 / 让手 / 牌", "照常（出手）", "让手（出手）", "让手这一场（行）", "照常账目", "让手账目", "签名相同"]))
	out.append(_row(["---", "---", "---", "---", "---", "---", "---", "---"]))
	var runs: Array = []
	for sc in P.A1_SCENES:
		runs.append([sc, P.ORDER_KNIFE, "knife", P.CARD_NONE])
	for o in [P.ORDER_KNIFE, P.ORDER_SWORD]:
		for y in ["knife", "sword"]:
			for c in P.CARD_CHOICES:
				if o == P.ORDER_KNIFE and y == "knife" and c == P.CARD_NONE:
					continue
				runs.append(["a1_five", o, y, c])
	for sc in P.A2_SCENES:
		runs.append([sc, "", "", ""])
	for row in runs:
		var tune := P.tune_of(String(row[0]), String(row[1]), String(row[2]), String(row[3])) if String(row[1]) != "" else {}
		var c := P.play(String(row[0]), P.SEED, tune)
		var b: Dictionary = c["base"]
		var y: Dictionary = c["yield"]
		out.append(_row([row[0], ("%s / %s / %s" % [row[1], row[2], row[3]]) if String(row[1]) != "" else "—", _turns_text(b), _turns_text(y), _lines_text(y),
			_acc_text(b), _acc_text(y), String(b["sig"]) == String(y["sig"])]))
	out.append("")
	out.append("签名 = 除让手自己的行外，全部出手、缺耐、受伤、资源变化、状态与效果行。不让的样例两场签名相同；让了的从让手那一刻起不同。")
	return "\n".join(out)
#endregion
