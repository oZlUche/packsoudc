## P07-L2-03 Andreus's opener practice (nothing is saved, no real run is touched):
##     godot --path . --script res://tools/p07/p07_andreus_opener.gd                     <- open the practice, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_andreus_opener.gd -- --replay [--lang=zh|en]
##                                                                                       <- auto replay, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_andreus_opener.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                                       <- same replay, one screenshot per step
##     godot --headless --path . --script res://tools/p07/p07_andreus_opener.gd -- --table
##                                                                                       <- the comparison tables (markdown) on stdout
## Samples: [P07AndreusOpenerPractice] (Andreus's real ambush and club, borrowed foes, fixed seed). Text size:
## PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = every step matched. Replay also checks the item uid counter, the global
## random stream and every file under user:// (logs and caches left out) are untouched.
extends CliTool

const P := preload("res://core/run/faith/p07_andreus_opener_practice.gd")
const O := preload("res://core/run/faith/p07_andreus_opener.gd")
const E := preload("res://core/run/faith/p07_andreus_opener_effect.gd")
const W := preload("res://ui/game/p07_andreus_opener_window.gd")
const STEPS: Array[String] = ["start", "a1_direct", "a1_side", "a1_rush", "a1_rush_prep", "a2_hide", "a2_full", "a2_edges", "a2_dot",
	"a2_between", "a2_extra", "a2_short", "map_sides", "map_reveal", "map_others", "restart", "close_window"]
const SEED := 20261216

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _table := false
var _w: P07AndreusOpenerWindow = null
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
	_w = P07AndreusOpenerWindow.open(_host)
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
		var path := "%s/p07_l203_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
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


func _fp(v: float) -> int:
	return StatMath.from_float(v)


## The side-by-side row named [param key] ([just fight, your way]; [] = none)
func _row_of(key: String) -> Array:
	for row in _w.table_rows():
		var name := W.tx(key) % W.num(_fp(W.DEALT_SEC)) if key == "row_dealt" else W.tx(key)
		if String(row[0]) == name:
			return [String(row[1]), String(row[2])]
	return []


func _sec(v: float) -> String:
	return W.tx("c_sec") % W.secs(_fp(v))


## Pick a sample and fight both
func _fight(at: String) -> Dictionary:
	if _w.scene != at:
		if not _w.scene_keys.has(at):
			var g := W.group_of(at)
			_press(_w.group_keys, g)
		_press(_w.scene_keys, at)
	_w.go_key.pressed.emit()
	print("   ", W.plan_line(_w.result["mine"]))
	for row in _w.table_rows():
		print("     %s | %s | %s" % [row[0], row[1], row[2]])
	for line in _w.time_lines():
		print("     ", line)
	return _w.result


## Walk a route
func _walk(rid: String) -> Dictionary:
	if _w.group != W.GROUP_MAP:
		_press(_w.group_keys, W.GROUP_MAP)
	_press(_w.scene_keys, rid)
	_w.go_key.pressed.emit()
	for line in _w.view_lines() + _w.walk_lines() + _w.fight_lines():
		print("     ", line)
	return _w.result


func _mine() -> Dictionary:
	return _w.result["mine"]


func _do(step: String) -> void:
	print("STEP %d/%d %s" % [_i + 1, STEPS.size(), step])
	match step:
		"start":
			_expect("opens on the two-sides sample, marked as practice, the ambush chosen, nothing fought, the four cards written",
				_w.title == W.tx("title") and _w._badge.text == W.tx("badge") and _w.group == P.GROUP_A1 and _w.scene == "a1_side"
				and _w.want == O.C_AMBUSH and _w.result.is_empty() and _has("e_none") and _has("r_01P1") and _has("r_01P4") and _has("r_01S1")
				and _has("r_01S4"))
			_expect("three groups, five samples, three choices; the feint is written 假退", _w.group_keys.size() == 3 and _w.scene_keys.size() == 5
				and _w.want_keys.size() == 3 and (W.tx("c_01S4") == "假退" or _lang != "zh"))
		"a1_direct":
			_fight("a1_direct")
			_expect("straight in: the foe 200 → 140, one use spent", _row_of("row_foe") == [W.num(_fp(200.0)), W.num(_fp(140.0))]
				and _row_of("row_use") == [W.tx("c_times") % 0, W.tx("c_times") % 1])
			_expect("club first fires at 2.4 both ways", _row_of("row_first") == [_sec(2.4), _sec(2.4)])
		"a1_side":
			_fight("a1_side")
			_expect("both sides, two marks: the foe 200 → 120 (cut 40%)", _row_of("row_foe") == [W.num(_fp(200.0)), W.num(_fp(120.0))]
				and _says(W.tx("v_plan") % (W.tx("v_ambush") % [40, 2])))
		"a1_rush":
			_fight("a1_rush")
			_expect("rush with two marks: the foe 200 → 140 (20% + 10%), club's first fire 2.4 → 0.9",
				_row_of("row_foe") == [W.num(_fp(200.0)), W.num(_fp(140.0))] and _row_of("row_first") == [_sec(2.4), _sec(0.9)])
			_expect("the timeline says the rush", _says(W.tx("l_rush") % [W.tx("l_start"), _w.item_name("a"), W.secs(_fp(2.4)), W.secs(_fp(0.9))]))
			_press(_w.want_keys, O.C_AMBUSH)
			_expect("a change of choice clears the fight", _w.result.is_empty() and _has("e_none"))
			_w.go_key.pressed.emit()
			_expect("the same sample as a plain ambush: 120, first fire 2.4", _row_of("row_foe")[1] == W.num(_fp(120.0)) and _row_of("row_first")[1] == _sec(2.4))
			_press(_w.want_keys, O.C_RUSH)
			_w.go_key.pressed.emit()
			_expect("back to the rush (the step's picture shows it)", _row_of("row_foe")[1] == W.num(_fp(140.0)) and _row_of("row_first")[1] == _sec(0.9))
		"a1_rush_prep":
			_fight("a1_rush_prep")
			var preps := P.lines(_mine(), E.A_PREP)
			_expect("rush + first strike: +3 on the club's hit at 0.9", not preps.is_empty() and int(preps[0]["bonus"]) == 3
				and int(preps[0]["t"]) == _fp(0.9) and _says(W.tx("l_prep") % [1, 3]))
		"a2_hide":
			_press(_w.group_keys, P.GROUP_A2)
			_expect("room or full opens on the hide sample, the feint chosen, two choices", _w.scene == "a2_hide" and _w.want == O.C_FEINT and _w.want_keys.size() == 2)
			_fight("a2_hide")
			_expect("hide stops the 15: no Health lost; the club goes at 1.2 with 17 + 20 + 3 = 40", _row_of("row_hit")[1] == W.num(_fp(40.0))
				and _row_of("row_taken")[1] == W.tx("c_nolost") % W.num(_fp(15.0)) and _says(W.tx("l_go_safe") % [W.secs(_fp(1.2)), _w.item_name("a")]))
			_expect("first strike kept: +3 both ways", _row_of("row_prep") == ["+3", "+3 +6"] or _row_of("row_prep")[1].begins_with("+3"))
		"a2_full":
			_fight("a2_full")
			_expect("full pack: the 15 takes Health; the club goes at 1.2 with 17 + 12 = 29, first strike ended",
				_row_of("row_hit")[1] == W.num(_fp(29.0)) and _says(W.tx("l_go_hurt") % [W.secs(_fp(1.2)), _w.item_name("a")])
				and _says(W.tx("l_prep_end") % [W.secs(_fp(1.2)), W.tx("y_hit"), 3]) and _row_of("row_prep")[1] == W.tx("c_dash"))
		"a2_edges":
			_fight("a2_edge_29")
			_expect("the blow at 2.9: released by the hit, +20", _says(W.tx("l_go_safe") % [W.secs(_fp(2.9)), _w.item_name("a")]) and _says(W.tx("l_feint_hit") % 20))
			_fight("a2_edge_30")
			_expect("exactly 3 s: your club goes first, on time out: +12", _says(W.tx("l_feint_late") % 12) and not _has("l_go_safe"))
			_fight("a2_timeout")
			_expect("nothing by 3 s: on time out at 3.0, +12 and +3", _row_of("row_first")[1] == _sec(3.0) and _row_of("row_hit")[1] == W.num(_fp(32.0)))
		"a2_dot":
			_fight("a2_dot")
			_expect("bleeding takes Health: first strike ends on it", _has("l_dot") and _says(W.tx("y_dot")))
		"a2_between":
			_fight("a2_between")
			var b := P.hits_of(_mine(), "b")
			_expect("the club goes between the two blows at 1.2 (40), the second weapon after them gets no first strike (8)",
				_row_of("row_hit")[1] == W.num(_fp(40.0)) and not b.is_empty() and int(b[0]["raw"]) == _fp(8.0))
			_fight("a2_between_ref")
			var ref := P.hits_of(_mine(), "b")
			_expect("compare, one blow: the second weapon keeps first strike (14)", not ref.is_empty() and int(ref[0]["raw"]) == _fp(14.0))
		"a2_extra":
			_fight("a2_extra")
			var fires: Array = _mine()["fires"]
			_expect("an extra fire at 0.5 does not use the hold and takes no first strike (17)", _has("l_extra")
				and String(fires[0][2]) == String(RuleEngine.KIND_EXTRA) and int(P.hits_of(_mine(), "a")[0]["raw"]) == _fp(17.0))
		"a2_short":
			_fight("a2_short")
			_expect("short of stamina at the release: fails as usual, no bonus, said in red", _says(W.tx("l_fail_short") % [W.secs(_fp(1.2)), W.tx("x_stamina")])
				and P.line(_mine(), E.A_HIT).is_empty())
		"map_sides":
			_walk("r_sides")
			var vb := {}
			for v in _w.result["view"]:
				if int((v as Dictionary)["at"]) == P.B:
					vb = v
			_expect("event and shop mark the battle point from two sides; the map shows −40% (rush 30%)", not vb.is_empty() and int(vb["pct"]) == 40
				and int(vb["rush_pct"]) == 30 and _w.map_view != null and _w.map_view.get_node_or_null("Cut%d" % P.B) != null
				and _says(W.tx("w_view") % [W.point_name(P.B), 2, 40, 30]))
			_expect("the ambush there: 200 → 120, two marks used, then dropped", _says(W.tx("w_fight") % [W.point_name(P.B), W.num(_fp(200.0)), W.num(_fp(120.0)), 40, 2]))
		"map_reveal":
			_walk("r_reveal")
			_expect("an unrevealed point is not marked", _says(W.tx("w_skip_unknown") % W.point_name(P.U)))
			_walk("r_back")
			_expect("coming back to the same point marks nothing new", _says(W.tx("w_seen") % W.point_name(P.L)))
		"map_others":
			_walk("r_junction")
			_expect("a junction marks nothing", _says(W.tx("w_structure") % W.point_name(P.J)))
			_walk("r_core")
			_expect("the core does not use marks", _says(W.tx("w_no_marks") % W.point_name(P.C)))
			_walk("r_hunter")
			_expect("a hunter first: neither uses nor drops the marks", _says(W.tx("w_hunter")))
			_walk("r_chapter")
			_expect("a new chapter drops every mark", _has("w_chapter") and _says(W.tx("w_view_none")))
		"restart":
			_w.restart_key.pressed.emit()
			_expect("start over: nothing walked, the same route", _w.result.is_empty() and _w.scene == "r_chapter" and _has("e_walk"))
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


## A fight's own lines and hits, by time, short
func _fight_text(r: Dictionary, until: float = W.SHOW_SEC) -> String:
	var parts: PackedStringArray = []
	for raw in r["order"]:
		var o := raw as Dictionary
		if int(o["t"]) > _fp(until):
			break
		var t := _s(int(o["t"]))
		match String(o["what"]):
			"fire":
				if int(o["side"]) == 0:
					parts.append("%s %s%s" % [t, String(o["key"]), "" if String(o["kind"]) == String(RuleEngine.KIND_AUTO) else "(" + String(o["kind"]) + ")"])
			"skip":
				if int(o["side"]) == 0:
					parts.append("%s %s 缺%s" % [t, String(o["key"]), String(o["short"])])
			"hit":
				if int(o["side"]) == 0:
					parts.append("→%s" % _n(int(o["raw"])))
				else:
					parts.append("%s 挨%s %s 掉%s" % [t, String(o["key"]), _n(int(o["raw"])), _n(int(o["amount"]))])
			"line":
				match String(o["act"]):
					E.A_PREP:
						parts.append("先手+%d" % int(o["bonus"]))
					E.A_PREP_END:
						parts.append("%s 先手断(%s)" % [t, String(o["why"])])
					E.A_RUSH:
						parts.append("抢先 %s→%s" % [_s(int(o["from"])), _s(int(o["to"]))])
					E.A_HOLD:
						parts.append("扣住至 %s" % _s(int(o["until"])))
					E.A_GO:
						parts.append("%s 放手(%s)" % [t, "无伤" if bool(o["safe"]) else "掉血"])
					E.A_HIT:
						parts.append("假退+%d(%s)" % [int(o["bonus"]), String(o["by"])])
					E.A_FAIL:
						parts.append("%s 假退失败(%s)" % [t, String(o["why"])])
					E.A_CLOSED:
						parts.append("关闭 %s(%s)" % [String(o["card"]), String(o["why"])])
					E.A_UNDO:
						parts.append("撤回")
	return "<br>".join(parts) if not parts.is_empty() else "—"


func _dealt(r: Dictionary) -> String:
	return _n(W.dealt(r))


## The comparison tables: every sample both ways, every route
func table() -> String:
	var out: PackedStringArray = []
	out.append("## 数字")
	out.append("")
	out.append("偷袭底数 %d%%（安德烈乌斯真实技能），抢先 %d%%，每个暗记 +%d%%，最多 %d 向 · 先手 %s · 假退等待 %s 秒、+%d / 无伤 +%d · 种子 %d · %s 秒" % [O.ambush_pct(),
		O.RUSH_PCT, O.MARK_PCT, O.MARK_DIRS, str(O.PREP_BONUS), str(O.FEINT_WAIT), O.FEINT_HIT, O.FEINT_SAFE, P.SEED, str(P.SECONDS)])
	out.append("")
	out.append("## 全部样本：直接开战 / 你的选择（前 %s 秒）" % str(W.SHOW_SEC))
	out.append("")
	out.append(_row(["样本", "做法", "对手开战生命", "用掉偷袭", "棍棒首动", "前 6 秒打出", "你的选择这一场（时间 出手 → 打出，挨打，牌的记录）"]))
	out.append(_row(["---", "---", "---", "---", "---", "---", "---"]))
	for scene in P.A1_SCENES + P.A2_SCENES:
		var row := P.row_of(scene)
		var held := P.held_of(scene)
		var mine := P.play(scene, P.SEED, {"want": String(row["want"]), "held": held})
		var plain := P.play(scene, P.SEED, {"want": O.C_FIGHT, "held": held})
		out.append(_row([scene, String(row["want"]), "%s / %s" % [_n(int(plain["foe_max"])), _n(int(mine["foe_max"]))],
			"%d / %d" % [int(plain["plan"]["use"]), int(mine["plan"]["use"])],
			"%s / %s" % [_s(int((plain["first"] as Dictionary).get("a", -1))), _s(int((mine["first"] as Dictionary).get("a", -1)))],
			"%s / %s" % [_dealt(plain), _dealt(mine)], _fight_text(mine)]))
	out.append("")
	out.append("## 暗记路线（拿着暗记，走完在终点开战）")
	out.append("")
	out.append(_row(["路线", "走法", "每一步（到点：标了谁 / 不标原因）", "清除", "终点前地图", "终点一战"]))
	out.append(_row(["---", "---", "---", "---", "---", "---"]))
	for rid in P.ROUTE_IDS:
		var r := P.route(rid)
		var steps: PackedStringArray = []
		for raw in r["steps"]:
			var s := raw as Dictionary
			var bits: PackedStringArray = []
			for a in s["added"]:
				bits.append("+%d←%d" % [int((a as Array)[0]), int((a as Array)[1])])
			for k in s["skipped"]:
				bits.append("×%d(%s)" % [int((k as Array)[0]), String((k as Array)[1])])
			steps.append("%d%s%s%s" % [int(s["at"]), "" if String(s["why"]) == "" else "(" + String(s["why"]) + ")", ":" + " ".join(bits) if not bits.is_empty() else "",
				" 换章清%d" % int(s["chapter_cleared"]) if s.has("chapter_cleared") else ""])
		var cleared: PackedStringArray = []
		for c in r["cleared"]:
			cleared.append("%d(%s)" % [int((c as Array)[0]), String((c as Array)[1])])
		var view: PackedStringArray = []
		for v in r["view"]:
			view.append("%d ← %s −%d%%（抢先 −%d%%）" % [int(v["at"]), str(v["from"]), int(v["pct"]), int(v["rush_pct"])])
		var f: Dictionary = r["fight"]
		var fight := "—"
		if not f.is_empty():
			var p: Dictionary = f["plan"]
			fight = "%d %s %s：%s %s→%s，削 %d%%，用记 %d，清 %d，剩 %d%s" % [int(f["at"]), String(f["kind"]), String(f["want"]),
				"拒绝 " + String(p["why"]) if String(p["why"]) != "" else ("偷袭" if bool(p["ambush"]) else "不偷袭"), _n(int(f["foe_full"])),
				_n(int(f["foe_max"])), int(p["pct"]), int(f["enter"]["used"]), int(f["enter"]["cleared"]), int(f["marks_left"]),
				"，猎手先到" if f.has("hunter") else ""]
		out.append(_row([rid, str(P.ROUTES[rid]["walk"]), " · ".join(steps), " ".join(cleared) if not cleared.is_empty() else "—",
			"<br>".join(view) if not view.is_empty() else "—", fight]))
	out.append("")
	out.append("点位：S=0 出生 L=1 事件 R=2 商店 B=3 战点 J=4 岔路 C=5 核心 E=6 精英 U=7 战点 V=8 打过的战点 K=9 搜索")
	return "\n".join(out)
#endregion
