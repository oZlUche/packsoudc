## P07-L2-07 astrologer star-change practice (nothing is saved, no real run is touched):
##     godot --path . --script res://tools/p07/p07_star_reroll.gd                      <- open the practice, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_star_reroll.gd -- --replay [--lang=zh|en]
##                                                                                     <- auto replay, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_star_reroll.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                                     <- same replay, one screenshot per step
##     godot --headless --path . --script res://tools/p07/p07_star_reroll.gd -- --table
##                                                                                     <- the tables (markdown) on stdout: targets, chances, the eight cards three ways
## Samples: [P07StarRerollMaps] (three sample maps with the game's node rules, enemies and events; fixed seed).
## Text size: PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = every step matched. Replay also checks the item uid
## counter, the global random stream and every file under user:// (logs and caches left out) are untouched.
extends CliTool

const R := preload("res://core/run/faith/p07_star_reroll.gd")
const M := preload("res://core/run/faith/p07_star_reroll_maps.gd")
const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")
const K := preload("res://core/run/faith/p07_star_reroll_cards.gd")
const W := preload("res://ui/game/p07_star_reroll_window.gd")
const STEPS: Array[String] = ["start", "look_1", "look_6", "change_1", "look_5", "battle_only", "special_only", "fail",
	"trip_a", "far_9", "two_6", "choose_6", "regret_5", "step_3", "step_6", "fight_7",
	"trip_b", "avoid_1", "change_avoid", "arrive_1", "fight_6", "chapter_2", "restart", "close_window"]
const TRIP_A: Array[String] = ["04S2", "04S1", "04S3", "04P1", "04P2"]
const TRIP_B: Array[String] = ["04S4", "04P3", "04P4", "generic", "generic"]
const SEED := 20261216

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _table := false
var _w: P07StarRerollWindow = null
var _gone := false
var _opened := false
var _host: Control = null
var _uid0 := 0
var _frames := 0
var _i := 0
var _bad := 0
var _rand0 := 0
var _files0 := {}
## QA-Star-Reroll: errors the engine logs while replaying (a step that logs one is a mismatch, so the summary matches the log)
var _errors: ErrorTap = null
var _errors_seen := 0


## Counts the errors (not warnings) the engine logs while it is installed: script errors and engine ERROR lines such as
## "String formatting error"
class ErrorTap extends Logger:
	var _lock := Mutex.new()
	var _count := 0
	var _last := ""

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool,
			error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		_lock.lock()
		_count += 1
		_last = "%s (%s:%d %s)" % [rationale if rationale != "" else code, file.get_file(), line, function]
		_lock.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass

	func count() -> int:
		_lock.lock()
		var n := _count
		_lock.unlock()
		return n

	func last() -> String:
		_lock.lock()
		var f := _last
		_lock.unlock()
		return f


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
	if _replay:
		_errors = ErrorTap.new()
		OS.add_logger(_errors)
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
	_w = P07StarRerollWindow.open(_host)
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
		_no_errors(STEPS[_i])
		if _shot == "" or STEPS[_i] == "close_window":
			_i += 1
	elif _shot != "" and _frames % gap == 8 and _i < STEPS.size():
		var path := "%s/p07_l207_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_i += 1
	return false


## A step that logged an error does not pass, whatever its checks said
func _no_errors(step: String) -> void:
	if _errors == null:
		return
	var n := _errors.count()
	if n != _errors_seen:
		_expect("%s logged no error (%d: %s)" % [step, n - _errors_seen, _errors.last()], false)
		_errors_seen = n


func _end() -> void:
	_no_errors("between steps")
	if _errors != null:
		OS.remove_logger(_errors)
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


func _press(keys: Dictionary, k: Variant) -> void:
	var b: Button = keys.get(k, null)
	if b != null and not b.disabled:
		b.grab_focus()     # as a keyboard press would: the shot shows where the focus ring sits (QA-Star-Reroll keyboard focus)
		b.pressed.emit()
	else:
		_expect("key %s on screen" % str(k), false)


func _says(text: String) -> bool:
	return _w.report_text().contains(text)


func _lists(text: String) -> bool:
	return _w.list_text().contains(text)


## QA-Star-Reroll: the left column has exactly one line holding [param head] and it reads [param whole], nothing more,
## nothing less (a right line with extra words before or after it is a different line)
func _line_is(head: String, whole: String) -> bool:
	var hits: Array = []
	for line in _w.list_text().split("\n"):
		if line.contains(head):
			hits.append(line)
	return hits.size() == 1 and String(hits[0]) == whole


func _type(id: int) -> String:
	return String(NodeEvents.effective_type(_w.practice.graph().get_node(id)))


func _show() -> void:
	print("     ", _w.status_line())
	if _w.message != "":
		print("     ", _w.message)
	for s in _w.look_lines():
		print("     ", s)
	if _w.pending_line() != "":
		print("     ", _w.pending_line())


## The chances line of a hand-counted table: [[type, weight], ...] over [param total]
func _chances(rows: Array, total: int) -> String:
	var out: Array = []
	for r in rows:
		out.append([StringName(String(r[0])), float(r[1]), float(total)])
	return W.chances_line(out)


func _take(cards: Array[String]) -> void:
	for c in cards:
		_press(_w.card_keys, c)


func _do(step: String) -> void:
	print("STEP %d/%d %s" % [_i + 1, STEPS.size(), step])
	var tn := func(t: String) -> String: return W.type_name(t)
	match step:
		"start":
			_show()
			_expect("opens on the full map: 2 uses, at the start", _w.practice.left() == 2 and _w.practice.here() == 0)
			_expect("the weights read from standard.json: battle 3 search 2 event 2 shop 1 rest 1 chest 1",
				_lists("standard.json") and _w.practice.weights().size() == 6 and int(_w.practice.weights()["battle"]) == 3)
			_expect("only 1, 5 and 6 may be changed", _w.target_keys.keys() == [1, 5, 6])
			_expect("the only shop says why", _says(W.tx("look_why") % [4, tn.call("shop"), W.why_text(R.N_GUARD)]))
			_expect("three edges away says it needs Far Reach", _says(W.tx("look_why") % [9, tn.call("rest"), W.why_text(R.N_NEEDS_FAR)]))
			_expect("the one-way road: 19 is three edges away", _says(W.tx("look_why") % [19, tn.call("battle"), W.why_text(R.N_NEEDS_FAR)]))
			_expect("five slots, none taken; eight cards and the generic fallback offered", _w.card_keys.size() == 9)
		"look_1":
			_press(_w.target_keys, 1)
			_show()
			_expect("1: battle, 1 edge; search 2/7, event 2/7, shop 1/7, rest 1/7, chest 1/7",
				_says(W.tx("look") % [1, tn.call("battle"), 1]) and _says(_chances([["event", 2], ["search", 2], ["chest", 1], ["rest", 1], ["shop", 1]], 7)))
			_expect("looking spends nothing", _w.practice.left() == 2)
		"look_6":
			_press(_w.target_keys, 6)
			_show()
			_expect("6 touches the rest at 9: no rest; 2/6, 2/6, 1/6, 1/6",
				_says(_chances([["event", 2], ["search", 2], ["chest", 1], ["shop", 1]], 6)))
		"change_1":
			_press(_w.target_keys, 1)
			_w.change_key.pressed.emit()
			_show()
			_expect("1 becomes a rest area; 1 use left", _type(1) == "rest" and _w.practice.left() == 1)
			_expect("the message says it", _says(W.tx("m_applied") % [1, tn.call("battle"), tn.call("rest"), 1]))
			_expect("1 is locked this chapter", not _w.target_keys.has(1) and _says(W.tx("look_why") % [1, tn.call("rest"), W.why_text(R.N_CHANGED)]))
		"look_5":
			_press(_w.target_keys, 5)
			_show()
			_expect("5 now touches the new rest at 1: battle 3/7, search 2/7, chest 1/7, shop 1/7",
				_says(_chances([["battle", 3], ["search", 2], ["chest", 1], ["shop", 1]], 7)))
		"battle_only":
			_press(_w.sample_keys, M.BATTLE_ONLY)
			_show()
			# QA-Star-Reroll: the window says the whole line skill_off + the reason; no_target has no placeholder, so it is
			# never formatted on its own (that raised a format error and still passed on the bare substring)
			# the hint line is compared whole: a correct start with extra words after it (or before it) is a mismatch
			_expect("battle-only: nothing to change, the weights from slice_ruins.json", _lists("slice_ruins.json")
				and _w.practice.skill_why() == R.W_NO_TARGET
				and _line_is(W.tx("skill_off").get_slice("%s", 0), W.tx("skill_off") % W.why_text(R.W_NO_TARGET))
				and _w.target_keys.is_empty())
			_expect("1 says nothing else it may become", _says(W.tx("look_why") % [1, tn.call("battle"), W.why_text(R.N_NO_CANDIDATE)]))
			_expect("2 uses", _w.practice.left() == 2)
		"special_only":
			_press(_w.sample_keys, M.SPECIAL_ONLY)
			_show()
			_expect("special points only: nothing to change", _w.target_keys.is_empty() and _w.practice.left() == 2)
		"fail":
			_press(_w.sample_keys, W.FAIL)
			_press(_w.use_keys, "far")
			_press(_w.target_keys, 10)
			_w.change_key.pressed.emit()
			_show()
			_expect("10 would be a battle, no foe can be placed: not changed, nothing spent",
				_type(10) == "chest" and _w.practice.left() == 2 and _says(W.tx("m_fail") % 10))
		"trip_a":
			_press(_w.sample_keys, M.FULL)
			_w.restart_key.pressed.emit()
			_take(TRIP_A)
			_show()
			_expect("five slots: Far Reach, Two Readings, Take Back, Pathfinding, Star Shift", _w.practice.held() == TRIP_A)
			_expect("all five slots taken", _lists(W.tx("slots_full")))
		"far_9":
			_press(_w.use_keys, "far")
			_press(_w.target_keys, 9)
			_show()
			_expect("Far Reach: 9 (three edges) shows battle 3/9, event 2/9, search 2/9, chest 1/9, shop 1/9",
				_says(_chances([["battle", 3], ["event", 2], ["search", 2], ["chest", 1], ["shop", 1]], 9)))
			_press(_w.use_keys, "far")
		"two_6":
			_press(_w.target_keys, 6)
			_press(_w.use_keys, "two")
			_w.change_key.pressed.emit()
			_show()
			_expect("two results: search or shop; one use spent; nothing changed yet",
				_says(W.tx("p_two") % [6, tn.call("search"), tn.call("shop")]) and _w.practice.left() == 1 and _type(6) == "battle")
			_expect("waiting: no keep-the-old key", _w.choice_keys.has(0) and _w.choice_keys.has(1) and not _w.choice_keys.has("keep"))
		"choose_6":
			_press(_w.choice_keys, 1)
			_show()
			_expect("6 becomes a shop", _type(6) == "shop")
			_expect("two edges away: a marker for 6", _w.practice.markers().size() == 1 and int(_w.practice.markers()[0]["target"]) == 6)
		"regret_5":
			_press(_w.target_keys, 5)
			_w.change_key.pressed.emit()
			_show()
			_expect("revealed: search spot, or keep the event", _says(W.tx("p_one") % [5, tn.call("search"), tn.call("event")]))
			_press(_w.choice_keys, "keep")
			_show()
			_expect("5 stays an event; both uses spent; locked", _type(5) == "event" and _w.practice.left() == 0
				and _says(W.tx("m_kept") % [5, tn.call("event")]))
		"step_3":
			_press(_w.step_keys, 3)
			_show()
			_expect("the step closer to 6 uses the marker: no time spent", _w.practice.travel().clock.total == 0
				and _w.practice.markers().is_empty() and _says(W.tx("m_marker")))
		"step_6":
			_press(_w.step_keys, 6)
			_show()
			_expect("6 reached: Pathfinding 1 layer, +4", _w.practice.p1_points() == 1 and _says(W.tx("m_arrive")))
		"fight_7":
			_press(_w.step_keys, 7)
			_show()
			_expect("a fight at 7: first own hit +4, no shield card", _says(W.fight_text(0, 4)))
		"trip_b":
			_w.restart_key.pressed.emit()
			_take(TRIP_B)
			_show()
			_expect("Forbear, Hold Fast, Stargazing and two generic", _w.practice.held() == [K.S4, K.P3, K.P4]
				and _w.practice.picks.size() == 5)
		"avoid_1":
			_press(_w.target_keys, 1)
			_press(_w.avoid_keys, "event")
			_show()
			_expect("event struck: search 2/5, chest 1/5, rest 1/5, shop 1/5", _says(_chances([["search", 2], ["chest", 1], ["rest", 1], ["shop", 1]], 5)))
			_expect("before striking still shown", _says(W.tx("base_was") % _chances([["event", 2], ["search", 2], ["chest", 1], ["rest", 1], ["shop", 1]], 7)))
		"change_avoid":
			_w.change_key.pressed.emit()
			_show()
			_expect("1 becomes a search spot (no event); 1 use left", _type(1) == "search" and _w.practice.left() == 1)
		"arrive_1":
			_press(_w.step_keys, 1)
			_show()
			_expect("1 reached: Stargazing 4 exp", _w.practice.exp_of(1) == 4)
		"fight_6":
			_press(_w.step_keys, 0)
			_press(_w.step_keys, 3)
			_press(_w.step_keys, 6)
			_show()
			_expect("the chapter's first fight with 1 use left: 8 shield", _says(W.fight_text(8, 0)))
		"chapter_2":
			_press({"k": _w.chapter_key}, "k")
			_press(_w.step_keys, 1)
			_show()
			_expect("chapter 2: 2 uses; its first fight: 16 shield", _w.practice.chapter() == 2 and _says(W.fight_text(16, 0)))
		"restart":
			_w.restart_key.pressed.emit()
			_show()
			_expect("back to the full map, no cards, 2 uses", _w.practice.picks.is_empty() and _w.practice.left() == 2)
		"close_window":
			_w.back_key.pressed.emit()
			_expect("back closes the practice", _w.is_closed())


#region tables
static func _row(cells: Array) -> String:
	return "| " + " | ".join(PackedStringArray(cells.map(func(c) -> String: return str(c)))) + " |"


static func table() -> String:
	var out: Array = []
	out.append("## 样图与合法点（站在出生点，无牌 / 带远引）\n")
	for key in M.ALL:
		var p := P.open(key, [K.S2])
		out.append("### %s · 权重来自 %s\n" % [key, M.SOURCE_FILE % String(M.SOURCE[key])])
		out.append(_row(["点", "类型", "来源", "边数", "无牌", "远引"]))
		out.append(_row(["---", "---", "---", "---", "---", "---"]))
		var far := {}
		for r in p.rows(true):
			far[int(r["id"])] = String(r["why"])
		for r in p.rows(false):
			out.append(_row([r["id"], r["type"], r["origin"], r["dist"], String(r["why"]) if String(r["why"]) != "" else "可选",
				far[int(r["id"])] if far[int(r["id"])] != "" else "可选"]))
		out.append("")
	out.append("## 替代概率（全池样图，站在出生点）\n")
	out.append(_row(["点", "原类", "边数", "可变成（权重/合计）"]))
	out.append(_row(["---", "---", "---", "---"]))
	var f := P.open(M.FULL, [K.S2])
	for id in [1, 5, 6, 9, 10, 19]:
		var pv := f.preview(id, {"far": true})
		var parts: Array = []
		for c in pv["chances"]:
			parts.append("%s %d/%d" % [c[0], int(c[1]), int(c[2])])
		out.append(_row([id, pv["from"], pv["dist"], " · ".join(parts)]))
	out.append("\n## 八张牌：无牌 / 持牌未用 / 使用\n")
	out.append(_row(["牌", "无牌", "持牌未用", "使用"]))
	out.append(_row(["---", "---", "---", "---"]))
	for c in K.ALL:
		var three := three_way(c)
		out.append(_row([c, three[0], three[1], three[2]]))
	return "\n".join(out)


## One card, three ways on the full map (the route of each is the card's own sample)
static func three_way(card: String) -> Array:
	var out: Array = []
	for mode in ["none", "idle", "used"]:
		var cards: Array = [] if mode == "none" else [card]
		var p := P.open(M.FULL, cards)
		var used: bool = mode == "used"
		match card:
			K.S1:
				var r := p.confirm(6, {"two": used})
				out.append("6 号 → %s%s，剩 %d" % ["/".join(PackedStringArray(r["types"])), "（待选）" if not bool(r["applied"]) else "", p.left()])
			K.S2:
				var r := p.confirm(9, {"far": true}) if used else p.confirm(9)
				out.append("9 号：%s，剩 %d" % [String(r["why"]) if String(r["why"]) != "" else "改成 " + _t(p, 9), p.left()])
			K.S3:
				p.confirm(1)
				if p.holds(K.S3):
					if used:
						p.keep()
					else:
						p.adopt()
				out.append("1 号 → %s，剩 %d，锁 %s" % [_t(p, 1), p.left(), str(R.changed_at(p.record, 1))])
			K.S4:
				var pv := p.preview(1, {"avoid": "event" if used else ""})
				var r := p.confirm(1, {"avoid": "event" if used else ""})
				out.append("表 %d 项 → %s" % [(pv["chances"] as Array).size(), _t(p, 1) if String(r["why"]) == "" else String(r["why"])])
			K.P1:
				p.confirm(1)
				if mode != "idle":
					p.step_to(1)
				else:
					p.step_to(2)
				out.append("%d 层，首次自主命中 +%d" % [p.p1_points(), p.hit_bonus()])
			K.P2:
				p.confirm(6 if mode != "idle" else 1)
				var s := p.step_to(3)
				out.append("路标 %d → 0→3 花 %d" % [int(p.record["p2"]["got"]), int(s["time"])])
			K.P3:
				if mode == "idle":
					p.confirm(5)
					p.confirm(6)
				p.step_to(1)
				out.append("首战剩 %d 次，盾 %d" % [int(p.record["battles"][0]["left"]), int(p.record["battles"][0]["shield"])])
			K.P4:
				p.confirm(1)
				if mode != "idle":
					p.step_to(1)
				out.append("本章经验 %d" % p.exp_of(1))
	return out


static func _t(p: P, id: int) -> String:
	return String(NodeEvents.effective_type(p.graph().get_node(id)))
#endregion
