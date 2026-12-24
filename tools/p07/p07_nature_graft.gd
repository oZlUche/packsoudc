## P07-L2-05 nature graft practice (nothing is saved, no real run is touched):
##     godot --path . --script res://tools/p07/p07_nature_graft.gd                     <- open the practice, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_nature_graft.gd -- --replay [--lang=zh|en]
##                                                                                     <- auto replay, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_nature_graft.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                                     <- same replay, one screenshot per step
##     godot --headless --path . --script res://tools/p07/p07_nature_graft.gd -- --table
##                                                                                     <- the comparison tables (markdown) on stdout
## Samples: [P07NatureGraftPractice] (the nature god's real rule from real cards, real heals, borrowed weapon / heals /
## blows / Health, fixed seed). Text size: PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = every step matched. Replay also
## checks the item uid counter, the global random stream and every file under user:// (logs and caches left out) are
## untouched.
extends CliTool

const P := preload("res://core/run/faith/p07_nature_graft_practice.gd")
const C := preload("res://core/run/faith/p07_nature_graft.gd")
const E := preload("res://core/run/faith/p07_nature_graft_effect.gd")
const W := preload("res://ui/game/p07_nature_graft_window.gd")
const STEPS: Array[String] = ["start", "a1_ten", "a1_one", "a1_full", "a1_five", "a1_later", "a1_regen", "a1_guard", "a1_harvest", "a1_keep",
	"a2_twice", "a2_cycle", "a2_no_guard", "a2_no_target", "a2_end", "a2_immune", "restart", "close_window"]
const SEED := 20261216

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _table := false
var _w: P07NatureGraftWindow = null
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
	_w = P07NatureGraftWindow.open(_host)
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
		var path := "%s/p07_l205_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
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
			b.grab_focus()     # QA-Nature-Graft: the chip held shows its ring in the shots
		b.pressed.emit()
	else:
		_expect("key %s on screen" % str(k), false)


func _fight() -> Dictionary:
	_w.fight_key.pressed.emit()
	for row in _w.table_rows():
		print("     | %s |" % " | ".join(PackedStringArray((row as Array).map(func(c) -> String: return str(c).replace("\n", " / ")))))
	for line in _w.time_lines():
		print("     ", line)
	for extra in [_w.guard_line(), _w.harvest_line()]:
		if String(extra) != "":
			print("     ", extra)
	print("   ", _w.check_line(), " · ", _w.verdict_line())
	return _w.result


func _fp(v: float) -> int:
	return StatMath.from_float(v)


func _g() -> Dictionary:
	return _w.graft_line()


## The grafted line said the way the window says it: at t, restored, given, kept
func _graft_said(t: String, heal: String, move: String, keep: String) -> bool:
	return _says(W.tx("l_graft") % [t, heal, move, W.renewal(), W.wither(), keep])


func _verdict(key: String, args: Array) -> bool:
	var want := W.tx(key) % args if not args.is_empty() else W.tx(key)
	return _w.verdict_line() == want and _says(want)


func _do(step: String) -> void:
	print("STEP %d/%d %s" % [_i + 1, STEPS.size(), step])
	match step:
		"start":
			_expect("opens at one heal, heals 10, a potion, no card, marked as practice; the choice to give",
				_w.title == W.tx("title") and _w._badge.text == W.tx("badge") and _w.group == P.GROUP_A1 and _w.scene == "a1_ten"
				and _w.source == P.SOURCE_POTION and _w.situation == P.SIT_NONE and _w.choice == W.GRAFT and _has("e_none") and _has("r_1") and _has("r_3"))
			_expect("two groups, five samples, two sources, three situations, two choices", _w.group_keys.size() == 2 and _w.scene_keys.size() == 5
				and _w.source_keys.size() == 2 and _w.situation_keys.size() == 3 and _w.choice_keys.size() == 2 and _w.result.is_empty())
			_expect("the real nature rule shown: 1 renewal per Health restored, 1 wither per Health lost; no boon; borrowed said", _has("f_nature") and _has("f_no_cards")
				and _has("f_borrowed") and _w.list_text().contains(W.renewal()) and _w.list_text().contains(W.wither()))
		"a1_ten":
			_fight()
			var r0: Array = _w.table_rows()[0]
			_expect("1 s potion restores 10: kept 10 as is, 5 kept + 5 given", r0[1] == "10" and String(r0[2]) == W.tx("c_renewal") % [W.status(NatureCycle.RENEWAL), "10"]
				and String(r0[3]).begins_with(W.tx("c_renewal") % [W.status(NatureCycle.RENEWAL), "5"]) and String(r0[3]).contains("\n"))
			_expect("said as restored 10, 5 renewal turned to wither, 5 stay; 5 really landed", _graft_said("1.0", "10", "5", "5")
				and _says(W.tx("l_landed") % ["1.0", "5", W.wither()]))
			_expect("no guard said; the fights the same; found", _says(W.tx("n_no_guard") % [W.card("guard"), W.renewal()]) and _w.check_line() == W.tx("chk_ok") % W.wither()
				and _verdict("v_found", ["1.0", "10", "5", W.renewal(), W.wither(), "5"]))
		"a1_one":
			_press(_w.scene_keys, "a1_one")
			_fight()
			_expect("missing only 1: one stack, not given, the chance kept", _says(W.tx("l_one") % ["1.0", "1", "1", W.renewal()]) and _g().is_empty()
				and _verdict("v_one", [W.renewal()]))
		"a1_full":
			_press(_w.scene_keys, "a1_full")
			_fight()
			_expect("full: the potion is used, nothing restored, no heal row", (_w.result["graft"]["heals"] as Array).is_empty() and int(_w.result["graft"]["fired"]) == 1
				and String(_w.table_rows()[0][0]) == W.tx("row_renewal") % W.status(NatureCycle.RENEWAL) and _verdict("v_full", [W.renewal()]))
		"a1_five":
			_press(_w.scene_keys, "a1_five")
			_fight()
			_expect("restores 5: 3 stay, 2 given and landed", _graft_said("1.0", "5", "2", "3") and _verdict("v_found", ["1.0", "5", "2", W.renewal(), W.wither(), "2"]))
		"a1_later":
			_press(_w.scene_keys, "a1_later")
			_fight()
			_expect("1 s one stack not given; 3 s 10 → 5 and 5", _says(W.tx("l_one") % ["1.0", "1", "1", W.renewal()]) and _graft_said("3.0", "10", "5", "5")
				and _verdict("v_found", ["3.0", "10", "5", W.renewal(), W.wither(), "5"]))
		"a1_regen":
			_press(_w.scene_keys, "a1_ten")
			_press(_w.source_keys, P.SOURCE_REGEN)
			_expect("regeneration said; nothing fought", _has("f_regen") and _w.result.is_empty())
			_fight()
			var g := _g()
			var rows: Array = _w.heal_rows()
			_expect("every heal row is regeneration; the first of two or more is split in half", not rows.is_empty() and rows.all(func(h: Dictionary) -> bool: return String(h["reason"]) == String(BattleEvent.REASON_REGEN))
				and String(g.get("reason", "")) == String(BattleEvent.REASON_REGEN) and int(g["move"]) == int(C.split(int(g["n"]))["move"]) and int(g["n"]) >= C.MIN_GAIN)
			_expect("said the way the potion is; the fights the same; found", _graft_said(W.secs(int(g["t"])), W.num(int(g["heal"])), str(int(g["move"])), str(int(g["keep"])))
				and _w.check_line() == W.tx("chk_ok") % W.wither() and _w.verdict_line().begins_with(W.tx("v_found").split("%")[0]))
		"a1_guard":
			_press(_w.source_keys, P.SOURCE_POTION)
			_press(_w.situation_keys, P.SIT_GUARD)
			_expect("Sheltering Bark shown by name", _w.list_text().contains(W.card("guard")) and _has("f_guard"))
			_fight()
			_expect("the 10 s guard: 10 stacks into 5 armour as is, 5 into 2.5 given", _says(W.tx("c_guard") % ["10.0", "10", "5"]) and _says(W.tx("c_guard") % ["10.0", "5", "2.5"])
				and _says(W.tx("n_guard") % [W.card("guard"), "10.0", "5", W.renewal(), "2.5"]))
			_expect("the 11 s blow costs 2.5 more; the fights part at 10 s", _w.table_rows()[-2][3] == W.num(int(_w.result["graft"]["lost"]))
				and int(_w.result["graft"]["lost"]) - int(_w.result["base"]["lost"]) == _fp(2.5) and _w.parted_at() == _fp(10.0)
				and _w.check_line() == W.tx("chk_split") % ["10.0", W.renewal()])
		"a1_harvest":
			_press(_w.situation_keys, P.SIT_HARVEST)
			_fight()
			_expect("5 more wither at 10 s: reaping 50 → 52, the foe taken at 10 s (12 s as is)", _says(W.tx("n_harvest") % [W.card("reap"), "10.0", "5", W.wither(), "50", "52"])
				and _says(W.tx("l_reap") % ["10.0", W.card("reap")]) and _says(W.tx("c_foe_down") % "10.0") and _says(W.tx("c_foe_down") % "12.0"))
		"a1_keep":
			_press(_w.situation_keys, P.SIT_NONE)
			_press(_w.choice_keys, W.KEEP)
			_expect("the choice clears the fight", _w.result.is_empty() and _has("e_none"))
			_fight()
			_expect("keep: said, and the kept column marked as the choice", _w.choice == W.KEEP and _says(W.tx("v_keep"))
				and _says(W.tx("h_mine") % W.tx("h_keep")) and not _says(W.tx("h_mine") % W.tx("h_graft")))
		"a2_twice":
			_press(_w.group_keys, P.GROUP_A2)
			_expect("edge cases: six samples, no source or situation keys", _w.scene == "a2_twice" and _w.scene_keys.size() == 6 and _w.source_keys.is_empty()
				and _w.situation_keys.is_empty() and _w.choice == W.GRAFT)
			_fight()
			var rows: Array = _w.heal_rows()
			_expect("two heals of 10: only the first given, the second 10 and 10", P.lines(_w.result["graft"], E.A_GRAFT).size() == 1 and _graft_said("1.0", "10", "5", "5")
				and rows.size() == 2 and int(rows[1]["base"]) == 10 and int(rows[1]["kept"]) == 10 and int(rows[1]["moved"]) == 0)
		"a2_cycle":
			_press(_w.scene_keys, "a2_cycle")
			_expect("Cycle shown by name", _w.list_text().contains(W.sample_name("a2_cycle")) and _has("f_cycle"))
			_fight()
			_expect("given once, no recursion: renewal after 1 s the same as is, the fights the same", P.lines(_w.result["graft"], E.A_GRAFT).size() == 1
				and P.lines(_w.result["graft"], E.A_UNDO).is_empty() and _w.check_line() == W.tx("chk_ok") % W.wither()
				and _verdict("v_found", ["1.0", "10", "5", W.renewal(), W.wither(), "5"]))
		"a2_no_guard":
			_press(_w.scene_keys, "a2_no_guard")
			_fight()
			_expect("no guard: said, the 11 s blow the same, found", _says(W.tx("n_no_guard") % [W.card("guard"), W.renewal()]) and _w.check_line() == W.tx("chk_ok") % W.wither()
				and _verdict("v_found", ["1.0", "10", "5", W.renewal(), W.wither(), "5"]))
		"a2_no_target":
			_press(_w.scene_keys, "a2_no_target")
			_expect("the drain said", _has("f_drain"))
			_fight()
			var sk := P.line(_w.result["graft"], E.A_SKIP)
			_expect("the killing blow's drain: the foe is gone, the renewal stays", String(sk.get("why", "")) == C.G_NO_TARGET
				and _says(W.tx("l_no_target") % [W.secs(int(sk["t"])), W.num(int(sk["heal"])), str(int(sk["n"])), W.renewal()]) and _verdict("v_no_target", [W.renewal()]))
		"a2_end":
			_press(_w.scene_keys, "a2_end")
			_fight()
			_expect("the foe falls at 6 s before the guard: never came, found", _says(W.tx("c_foe_down") % "6.0") and _says(W.tx("c_guard_none"))
				and _says(W.tx("n_guard_late") % [W.card("guard"), W.renewal()]) and _verdict("v_found", ["1.0", "10", "5", W.renewal(), W.wither(), "5"]))
		"a2_immune":
			_press(_w.scene_keys, "a2_immune")
			_expect("the immunity said", _has("f_immune"))
			_fight()
			var im := P.line(_w.result["graft"], E.A_SKIP)
			_expect("QA-Nature-Graft: immune, so nothing given, the 10 stay: not found", String(im.get("why", "")) == C.G_IMMUNE
				and _says(W.tx("l_immune") % ["1.0", "10", W.wither(), "10", W.renewal()]) and _verdict("v_immune", [W.wither(), W.renewal()])
				and P.lines(_w.result["graft"], E.A_GRAFT).is_empty() and P.lines(_w.result["graft"], E.A_FOUND).is_empty())
		"restart":
			_w.restart_key.pressed.emit()
			_expect("start over: same sample, nothing fought, the choice to give", _w.result.is_empty() and _w.scene == "a2_immune" and _w.choice == W.GRAFT and _has("e_none"))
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


## A fight's own lines, by time, short
func _lines_text(r: Dictionary) -> String:
	var parts: PackedStringArray = []
	for l in r["lines"]:
		var p := l as Dictionary
		var t := _s(int(p["t"]))
		match String(p.get("act", "")):
			E.A_CLOSED:
				parts.append("关闭 %s" % String(p["why"]))
			E.A_SKIP:
				parts.append("%ss 不转 %d 层（实回 %s，%s）" % [t, int(p["n"]), _n(int(p["heal"])), String(p["why"])])
			E.A_GRAFT:
				parts.append("%ss 实回 %s（%s）得 %d：留 %d 转 %d 落 %d（%d→%d）" % [t, _n(int(p["heal"])), String(p["reason"]), int(p["n"]), int(p["keep"]), int(p["move"]),
					int(p["landed"]), int(p["before"]), int(p["after"])])
			E.A_FOUND:
				parts.append("%ss 发现 落 %d" % [t, int(p["landed"])])
			E.A_NOT_TAKEN:
				parts.append("%ss 没落下 %d" % [t, int(p["move"])])
			E.A_UNDO:
				parts.append("%ss 退回 %d" % [t, int(p["move"])])
			E.A_END:
				parts.append("终：%s" % String(p["why"]))
	return "<br>".join(parts) if not parts.is_empty() else "—"


## Per heal: time restored: as-is renewal → kept (+given)
static func _heals_text(c: Dictionary) -> String:
	var g := P.line(c["graft"], E.A_GRAFT)
	var parts: PackedStringArray = []
	var seen := {}
	for h in c["graft"]["heals"]:
		var t := int(h[0])
		if seen.has(t):
			continue
		seen[t] = true
		var moved := int(g.get("move", 0)) if not g.is_empty() and int(g["t"]) == t else 0
		parts.append("%ss %s %s：%d→%d%s" % [W.secs(t), "回复" if String(h[2]) == String(BattleEvent.REASON_REGEN) else "治疗", W.num(int(h[1])),
			P.gained_at(c["base"], "renewal", t), P.gained_at(c["graft"], "renewal", t), ("+转 %d" % moved) if moved > 0 else ""])
	return "<br>".join(parts) if not parts.is_empty() else "—"


static func _guards_text(r: Dictionary) -> String:
	var parts: PackedStringArray = []
	var armor: Array = r["armor"]
	for i in (r["guards"] as Array).size():
		parts.append("%ss %d 层→%s" % [W.secs(int(r["guards"][i][0])), int(r["guards"][i][1]), W.num(int(armor[i][1]) if i < armor.size() else 0)])
	return " ".join(parts) if not parts.is_empty() else "—"


static func _harvest_text(r: Dictionary) -> String:
	var hv: Array = r["harvest"]
	return ("%ss %d" % [W.secs(int(hv[0])), int(hv[1])]) if not hv.is_empty() else "—"


func _end_text(r: Dictionary) -> String:
	match int(r["winner"]):
		0:
			return "对手 %ss 倒" % _s(int(r["end"]))
		1:
			return "你 %ss 倒" % _s(int(r["end"]))
	return "未分胜负（末拍 %ss）" % _s(int(r["end"]))


## The comparison tables: every sample (A1 with every source and situation), real cards
func table() -> String:
	var out: PackedStringArray = []
	var fx := P.nature_in(P.nature_rule({"guard": 1, "reap": 1, "cycle": 1}))
	out.append("## 数字（真实自然之神规则）")
	out.append("")
	out.append("每实回 1 点生命 1 层新生 · 对手每失 1 点生命 1 层枯萎 · 护佑每 %s 秒、每层 %s 护甲 · 收割第 %s 秒、%s%% · 轮回每 %d 层给 %d · 种子 %d · 默认 %s 秒 · 门槛 %d 层" % [
		str(fx.guard_every), str(fx.guard_per if fx.guard_per > 0.0 else fx.guard_percent / 100.0), str(fx.harvest_at), str(fx.harvest_percent), fx.cycle_every,
		fx.cycle_stacks, P.SEED, str(P.SECONDS), C.MIN_GAIN])
	out.append("")
	out.append("## 全部样本（逐笔：时刻 来源 实回：原样新生 → 接枝留下 + 转出）")
	out.append("")
	out.append(_row(["样本", "治疗 / 局面", "逐笔", "接枝这一场（时间线）", "新生共得 原样 / 接枝", "对手枯萎 原样 / 接枝", "护佑 原样 / 接枝", "收割 原样 / 接枝",
		"失血 原样 / 接枝", "结局 原样 / 接枝", "签名相同"]))
	out.append(_row(["---", "---", "---", "---", "---", "---", "---", "---", "---", "---", "---"]))
	var runs: Array = []
	for sc in P.A1_SCENES:
		for src in P.SOURCES:
			for sit in P.SITUATIONS:
				runs.append([sc, src, sit])
	for sc in P.A2_SCENES:
		runs.append([sc, "", ""])
	for row in runs:
		var tune := P.tune_of(String(row[0]), String(row[1]), String(row[2]))
		var c := P.play(String(row[0]), P.SEED, tune)
		var b: Dictionary = c["base"]
		var g: Dictionary = c["graft"]
		var landed := int(P.line(g, E.A_GRAFT).get("landed", 0))
		out.append(_row([row[0], ("%s / %s" % [row[1], row[2]]) if String(row[1]) != "" else "—", _heals_text(c), _lines_text(g),
			"%d / %d" % [W.gained(b, "renewal"), W.gained(g, "renewal")], "%d / %d%s" % [W.gained(b, "wither"), W.gained(g, "wither"), ("（转来 %d）" % landed) if landed > 0 else ""],
			"%s / %s" % [_guards_text(b), _guards_text(g)], "%s / %s" % [_harvest_text(b), _harvest_text(g)], "%s / %s" % [_n(int(b["lost"])), _n(int(g["lost"]))],
			"%s / %s" % [_end_text(b), _end_text(g)], String(b["sig"]) == String(g["sig"])]))
	out.append("")
	out.append("签名 = 除接枝自己的行与状态行外，全部受伤、出手、资源变化、效果与结束行。转出之后，护佑局面因换的护甲不同、收割局面在提早收下时不同，其余两场签名相同。持续回复按每次结算的一笔计。")
	return "\n".join(out)
#endregion
