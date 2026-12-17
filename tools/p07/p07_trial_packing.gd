## P07-T11 trial "swap back to your own bag and keep the same goods" (nothing is saved, no real run is touched):
##     godot --path . --script res://tools/p07/p07_trial_packing.gd                    <- open the trial window, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_packing.gd -- --replay [--lang=zh|en]
##                                                                                     <- auto replay, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_packing.gd -- --replay --shot=<dir> [--lang=zh|en] [--size=1280x1000]
##                                                                                     <- same replay, one screenshot per step; --size sets the
##                                                                                        main window (default 1600x900; 1280x1000 = narrow)
##     godot --headless --path . --script res://tools/p07/p07_trial_packing.gd -- --table
##                                                                                     <- the A1 comparison table (markdown) on stdout
## Every table row is a list of steps from Brutus' start (lent A, B, C; own leather bags 1 and 2 on the rack; the
## shortsword across A and B; the salve in C), run through [P07LoanLayout] on the copy and judged by
## [P07TrialPacking.look]; loan bags are shown as L+n (n above P07LoanLayout.LOAN_UID), the grids for the start and
## every row whose layout differs from it. The replay presses the window's keys step by step (both samples, previews,
## refusals, undo, back to the plan, the trial trip and its ledger) and checks the texts. Text size:
## PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = every row / step matched. Replay also checks the item uid counter,
## the global random stream and every file under user:// (logs and caches left out) are untouched, and that the
## window gives the opener its focus back.
extends CliTool

const P := preload("res://core/run/faith/p07_trial_packing.gd")
const PT := preload("res://core/run/faith/p07_trial_packing_trip.gd")
const L := preload("res://core/run/faith/p07_loan_layout.gd")
const T := preload("res://core/run/faith/p07_loan_layout_trip.gd")
const W := preload("res://ui/game/p07_trial_packing_window.gd")
const STEPS: Array[String] = ["start", "try", "confirm_start", "hint1", "hint2", "pick_a", "swap_a", "undo_a", "preview_b",
	"cancel_b", "swap_b_1", "undo_b", "sword_to_a", "swap_b_2", "sword_back", "restore", "unload_b", "put_back_b", "reset",
	"depart_plan", "depart", "save", "extract", "again", "load_again", "next", "full", "full_unload_c", "full_cancel_c",
	"full_kinds", "full_swap_c", "full_undo_c", "full_swap_b", "fold", "close_window"]
const SEED := 20261217
const OWN1 := 9001
const OWN2 := 9002
const BOUGHT := 9007

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _size := Vector2i(1600, 900)
var _replay := false
var _w: P07TrialPackingWindow = null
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
	if opts.has("table"):
		var bad := 0
		for row in P.A1:
			var out := P.run_steps(row["steps"])
			var r: Dictionary = out["look"]
			if String(out["refused"]) != String(row["refuse"]) or r["gaps"] != row["gaps"] or not bool(r["legal"]) \
					or not bool(r["goods_ok"]):
				bad += 1
				print("A1 MISMATCH ", row["name"], " → ", P.sig(r), " refused ", out["refused"])
		print(table())
		print("TABLE %s · A1 %d rows · %d mismatches" % ["OK" if bad == 0 else "FAIL", P.A1.size(), bad])
		finish(0 if bad == 0 else 1)
		return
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
	_opener.text = "P07-T11"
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
	_w = P07TrialPackingWindow.open(_host)
	_w.tree_exited.connect(func(): _gone = true)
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
		var path := "%s/p07_t11_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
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


func _says(text: String) -> bool:
	return _w.report_text().contains(text)


func _print_right() -> void:
	for line in _w.report_text().split("\n"):
		print("     ", line)


func _confirm() -> Dictionary:
	_press(_w.confirm_key)
	_print_right()
	return _w.result


func _pick(slot: String) -> void:
	if _w.slot != slot:
		_press(_w.slot_keys[slot])


## Preview a swap of [param slot] for own bag [param uid], then [OK]
func _swap(slot: String, uid: int) -> void:
	_pick(slot)
	_press(_w.swap_keys.get(uid, null))
	_press(_w.go_key)


func _gaps() -> Array:
	return _w.result["look"]["gaps"] if not _w.result.is_empty() else []


func _sig() -> String:
	return P.sig(_w.live())


func _clean() -> bool:
	return _w.result.is_empty() and _w.hint_level == 0 and _w.hint_lines().is_empty() and _w.pending.is_empty()


## One lent bag's number and destination as the ledger contrast writes it
func _loan_to(slot: String, id: StringName, to: String) -> String:
	return W.tx("x_loan_to") % [W.tx("x_off") % [_w.item_name(id), "t1:" + slot], L.LOAN_UID + {"A": 1, "B": 2, "C": 3}[slot], W.tx("to_" + to)]


func _loans_to(b_to: String) -> String:
	return W.tx("x_semi").join(PackedStringArray([_loan_to("A", &"bag_leather", T.TO_RECOVER), _loan_to("B", &"bag_leather", b_to),
		_loan_to("C", &"bag_small", T.TO_RECOVER)]))


## The part of a text before its first field ("%")
static func _head(text: String) -> String:
	return text.split("%")[0]


func _do(step: String) -> void:
	print("STEP %d/%d %s" % [_i + 1, STEPS.size(), step])
	var bag := _w.item_name(&"bag_leather")
	var small := _w.item_name(&"bag_small")
	match step:
		"start":
			_expect("opens on the swap sample, trip 1's preparation page; marked as practice; goal folded; nothing confirmed",
				_w.title == W.tx("title") and _w._badge.text == W.tx("badge") and String(_w.state["sample"]) == P.S_SWAP
				and _w.phase() == T.PREP and PT.trip_no(_w.state) == 1 and not _w.goal_open and _clean())
			_expect("built for the trial, said so: the warehouse's shortsword across A and B, the salve in C",
				_w.list_text().contains(W.tx("f_made_swap") % [_w.item_name(P.SWORD), P.SWORD_UID, _w.item_name(P.SALVE), P.SALVE_UID]))
			_expect("three lent bags, two own leather bags on the rack, 18 free cells by hand and on the real board",
				_sig() == "A=loan B=loan C=loan sword=A+B free=18 b_loan" and _says(W.tx("l_room") % [18, 18])
				and _says(W.tx("l_rack") % (W.tx("x_rack") % [1, bag] + W.tx("x_and") + W.tx("x_rack") % [2, bag])))
			_expect("the board: A A, the shortsword over three cells, B, the salve, C on the first bag row",
				_w.board_rows() == [".".repeat(9), "AA***B*C.", "AAABBBCC.", "AAABBB...", ".".repeat(9), ".".repeat(9)])
			_expect("undo and hint off; focus on [Confirm]", _w.undo_key.disabled and _w.hint_key.disabled and _w.gui_get_focus_owner() == _w.confirm_key)
			var box := Rect2i(_w.position, _w.size)
			var seen := root.get_visible_rect()
			_expect("main window %s, seen as %s; the window (%s) sits inside what is seen" % [root.size, seen.size, box],
				root.size == _size and seen.encloses(Rect2(box)))
		"try":
			_press(_w.try_key)
			_expect("the goal line opens (at least 18 free); nothing changes", _w.goal_open and _w.list_text().contains(W.tx("goal") % 18) and _clean())
		"confirm_start":
			var r := _confirm()
			_expect("the start: B is still lent; the same two goods; 18 → 18", _gaps() == [P.G_B_LOAN] and not r.is_empty()
				and _w.verdict_line() == W.tx("v_miss") % W.tx("gap_b_loan") and _says(W.tx("c_same") % 2) and _says(W.tx("c_free") % [18, 18]))
		"hint1":
			_press(_w.hint_key)
			_expect("hint 1: look at B", _w.hint_lines() == [W.tx("h_n") % [1, 2] + W.tx("h_b_loan")])
		"hint2":
			_press(_w.hint_key)
			for line in _w.hint_lines():
				print("     ", line)
			_expect("hint 2: in place against taking off; the choice unchanged; no third level",
				_w.hint_lines().size() == 3 and _w.hint_lines()[1].contains(W.tx("h_in_place")) and _w.hint_lines()[2].contains(W.tx("h_unload"))
				and P.same(_w.state, P.fresh()) and _w.hint_key.disabled)
		"pick_a":
			_press(_w.slot_keys["A"])
			_expect("A picked: the shortsword lights up (B holds it too); both own bags offered; nothing changed; the result stays",
				_w.board_rows()[1] == "AA###B*C." and _w.swap_keys.has(OWN1) and _w.swap_keys.has(OWN2) and P.same(_w.state, P.fresh())
				and not _w.result.is_empty())
		"swap_a":
			_press(_w.swap_keys[OWN1])
			_expect("preview first: nothing changed yet", P.same(_w.state, P.fresh()) and _w.preview_lines().size() == 1)
			_press(_w.go_key)
			_confirm()
			_expect("A is own 1: B still lent, A should stay lent", _gaps() == [P.G_B_LOAN, P.G_KEEP]
				and _w.slot_keys["A"].text == W.tx("b_own") % ["A", 1])
		"undo_a":
			_press(_w.undo_key)
			_expect("undo: A is the same lent bag again, own 1 back on the rack, nothing confirmed",
				P.same(_w.state, P.fresh()) and _w.result.is_empty() and _w.undo_key.disabled)
		"preview_b":
			_press(_w.slot_keys["B"])
			_press(_w.swap_keys[OWN1])
			_print_right()
			_expect("preview of B → own 1: the shortsword stays, A holds it too, lent B back to the preparation page; nothing changed",
				_w.preview_lines()[0].contains(W.tx("p_also") % "A") and P.same(_w.state, P.fresh()) and _w.go_key != null)
		"cancel_b":
			_press(_w.cancel_key)
			_expect("cancel: no preview, nothing changed", _w.pending.is_empty() and P.same(_w.state, P.fresh()))
		"swap_b_1":
			_swap("B", OWN1)
			_confirm()
			_expect("B is own 1: done; lent B back to the preparation page, not taken back on leaving; the same goods",
				bool(_w.result["look"]["met"]) and _w.verdict_line() == W.tx("v_met") % [1, 18]
				and _says(W.tx("c_back") % [bag, "t1:B"]) and _says(W.tx("c_own") % [1, bag, "B"])
				and _says(W.tx("c_same") % 2) and _w.hint_key.disabled)
		"undo_b":
			_press(_w.undo_key)
			_expect("undo: B lent again", P.same(_w.state, P.fresh()) and _w.result.is_empty())
		"sword_to_a":
			_press(_w.good_keys[P.SWORD_UID])
			_press(_w.nudge_keys["left"])
			_press(_w.nudge_keys["left"])
			_expect("the shortsword two cells left: only in A now", _sig() == "A=loan B=loan C=loan sword=A free=18 b_loan,sword"
				and _w.board_rows()[1] == "###BBB*C.")
		"swap_b_2":
			_swap("B", OWN2)
			_confirm()
			_expect("an empty B swapped for own 2: only the shortsword misses", _gaps() == [P.G_SWORD]
				and _w.verdict_line() == W.tx("v_miss") % W.tx("gap_sword"))
		"sword_back":
			_press(_w.nudge_keys["right"])
			_press(_w.nudge_keys["right"])
			_confirm()
			_expect("the shortsword across A and B again: done with own 2", bool(_w.result["look"]["met"]) and _w.verdict_line() == W.tx("v_met") % [2, 18])
		"restore":
			_press(_w.restore_key)
			_expect("back to the plan: three lent bags, both own bags offered again, goods where they were",
				_sig() == "A=loan B=loan C=loan sword=A+B free=18 b_loan" and PT.offered(_w.state) == PT.offered(P.fresh()))
		"unload_b":
			_pick("B")
			_press(_w.unload_key)
			_print_right()
			_expect("preview: the shortsword would move into A", _w.preview_lines()[0].contains(W.tx("p_move") % [_w.item_name(P.SWORD), 0, 1])
				and _w.go_key != null)
			_press(_w.go_key)
			_confirm()
			_expect("B taken off: no bag on B, the shortsword only in A, 9 free (B's own 9 cells left the board)", _gaps() == [P.G_B_OFF, P.G_SWORD, P.G_ROOM]
				and _says(W.tx("c_lost") % ["B", 9, 9])
				and _says(W.tx("l_off") % (W.tx("x_off") % [bag, "B"])) and _w.put_key != null)
		"put_back_b":
			_press(_w.put_key)
			_expect("B put back: the same lent bag on its spot; the shortsword stays in A", _sig() == "A=loan B=loan C=loan sword=A free=18 b_loan,sword"
				and PT.offered(_w.state) == PT.offered(P.fresh()))
		"reset":
			_press(_w.reset_key)
			_expect("start over: the sample's start, nothing to undo", P.same(_w.state, P.fresh()) and _w.undo_key.disabled and _clean()
				and _w.slot == "" and _w.good == 0)
		"depart_plan":
			_swap("B", OWN1)
			_press(_w.trip_keys["depart"])
			_print_right()
			_expect("before setting out: A lent, B own 1, C lent go; lent B stays on the preparation page; own 2 stays on the rack",
				_says(W.tx("p_carry") % (W.tx("x_carry_loan") % ["A", bag] + W.tx("x_and") + W.tx("x_carry_own") % ["B", 1, bag]
				+ W.tx("x_and") + W.tx("x_carry_loan") % ["C", small])) and _says(W.tx("p_left") % (W.tx("x_carry_loan") % ["B", bag]))
				and _says(W.tx("p_rack") % (W.tx("x_rack") % [2, bag])) and _w.phase() == T.PREP)
		"depart":
			_press(_w.go_key)
			_expect("set out on the copy: under way; no confirm, no undo", _w.phase() == T.RUN and _w.confirm_key.disabled and _w.undo_key.disabled
				and _w.list_text().contains(W.tx("f_run") % 1) and _w.trip_keys.has("extract"))
		"save":
			_press(_w.trip_keys["save"])
			_expect("saved and read back: the same bags", _says(W.tx("t_saved")) and _w.phase() == T.RUN)
		"extract":
			_press(_w.trip_keys["extract"])
			_print_right()
			_expect("leaving: the goods first, then A and C taken back, B returned on setting out, own 1 back on the rack; all accounted for",
				_says(W.tx("t_ok")) and _says(W.tx("t_start") % _loans_to(T.TO_RECOVER)) and _says(W.tx("t_chosen") % _loans_to(T.TO_LEFT))
				and _says(W.tx("to_left")) and _w.phase() == T.OVER and PT.check_empty(PT.check(_w.state)))
		"again":
			var was := _w.state.duplicate(true)
			_press(_w.trip_keys["again"])
			_expect("settle again: refused, nothing changes", _w.notice == W.tx("n_refused") % T.text(T.WHY_SETTLED, _lang) and _w.state == was)
		"load_again":
			var was := _w.state.duplicate(true)
			_press(_w.trip_keys["load"])
			_expect("read back after settling: refused, nothing changes", _w.notice == W.tx("n_refused") % T.text(T.WHY_SETTLED, _lang) and _w.state == was)
		"next":
			_press(_w.trip_keys["next"])
			_print_right()
			_expect("the next trip: new lent bags t2, both own bags offered, the goal is about trip 1 only",
				PT.trip_no(_w.state) == 2 and _says("t2:A") and _w.confirm_key.disabled and _w.try_key == null)
		"full":
			_press(_w.sample_keys[P.S_FULL])
			_expect("the full sample: every bag cell taken, a bought small bag on the rack as own 3",
				_sig() == "A=loan B=loan C=loan sword=A+B free=0 b_loan" and _w.board_rows()[1] == "********." and _w.board_rows()[3] == "******..."
				and _w.list_text().contains(W.tx("f_made_full") % [8, 4]))
		"full_unload_c":
			_pick("C")
			_press(_w.unload_key)
			_print_right()
			_expect("taking C off: the preview says three goods have no room; only [Cancel]", _w.go_key == null
				and _w.preview_lines()[0].contains(_head(W.tx("p_stuck"))) and P.same(_w.state, P.fresh(P.S_FULL)))
		"full_cancel_c":
			_press(_w.cancel_key)
			_expect("cancel: nothing lost, nothing changed", P.same(_w.state, P.fresh(P.S_FULL)) and _w.pending.is_empty())
		"full_kinds":
			_pick("B")
			_press(_w.swap_keys[BOUGHT])
			_expect("B for the small own 3: refused at once, the board unchanged", _w.notice == W.tx("n_refused") % L.text(L.WHY_OTHER_DEF, _lang)
				and P.same(_w.state, P.fresh(P.S_FULL)))
		"full_swap_c":
			_swap("C", BOUGHT)
			_expect("C for own 3 in place: the three goods in C stay", P.slot_row(_w.live(), "C")["holds"] == [9004, 9005, 9011]
				and String(P.slot_row(_w.live(), "C")["kind"]) == L.OWN)
		"full_undo_c":
			_press(_w.undo_key)
			_expect("undo: C lent again", P.same(_w.state, P.fresh(P.S_FULL)))
		"full_swap_b":
			_swap("B", OWN1)
			_confirm()
			_expect("B for own 1 in place with every cell taken: done (0 free, as at the start)", bool(_w.result["look"]["met"])
				and _w.verdict_line() == W.tx("v_met") % [1, 0])
		"fold":
			_press(_w.try_key)
			_expect("goal folded: the comparison stays, no verdict, no hints", not _w.goal_open and not _w.result.is_empty()
				and _w.verdict_line() == W.tx("v_free") and _w.hint_key.disabled)
		"close_window":
			_press(_w.back_key)
			_expect("back closes the trial and gives the opener its focus back", _w.is_closed() and (_gone or _w.is_queued_for_deletion()) and _opener.has_focus())


#region tables
static func _step_text(st: Array) -> String:
	match String(st[0]):
		"swap":
			return "换 %s ← 自有 %d" % [st[1], int(st[2])]
		"move":
			return "%s → (%d,%d) 转 %d" % ["短剑" if String(st[1]) == "sword" else String(st[1]), (st[2] as Vector2i).x,
				(st[2] as Vector2i).y, int(st[3])]
		"unload":
			return "卸下 %s" % st[1]
		"put_back":
			return "放回 %s" % st[1]
	return String(st[0])


static func _slots_text(r: Dictionary) -> String:
	var parts := PackedStringArray()
	for row in r["slots"]:
		var k := String(row["kind"])
		if k == L.LOAN:
			parts.append("%s 借 L+%d（%s）" % [row["slot"], int(row["uid"]) - L.LOAN_UID, row["loan"]])
		elif k == L.OWN:
			parts.append("%s 自有 %d 号 %d" % [row["slot"], int(row["no"]), int(row["uid"])])
		else:
			parts.append("%s 空" % row["slot"])
	return "；".join(parts)


static func table() -> String:
	var out := PackedStringArray()
	out.append("| 行 | 步骤（从起点） | 拒绝 | 三个槽位 | 短剑压在 | 空格（手算 / 真实） | 差距 | 达成 |")
	out.append("|---|---|---|---|---|---|---|---|")
	var grids := PackedStringArray()
	var start := "\n".join(L.diagram(P.lay_of(P.fresh()), P.db()))
	grids.append("**起点**（大写 = 包的空格，小写 = 有货的格，`.` = 没有包）\n\n```text\n%s\n```" % start)
	for row in P.A1:
		var res := P.run_steps(row["steps"])
		var r: Dictionary = res["look"]
		var steps := PackedStringArray()
		for st in row["steps"]:
			steps.append(_step_text(st))
		out.append("| %s | %s | %s | %s | %s | %d / %d | %s | %s |" % [row["name"], "，".join(steps) if steps.size() > 0 else "（原样）",
			String(res["refused"]) if String(res["refused"]) != "" else "—", _slots_text(r), r["sword_on"],
			int(r["room"]["free"]), int(r["room"]["real_free"]), ", ".join(PackedStringArray(r["gaps"])) if not (r["gaps"] as Array).is_empty() else "—",
			"是" if bool(r["met"]) else "否"])
		var grid := "\n".join(L.diagram(P.lay_of(res["state"]), P.db()))
		if grid != start:
			grids.append("**%s**\n\n```text\n%s\n```" % [row["name"], grid])
	return "\n".join(out) + "\n\n" + "\n\n".join(grids)
#endregion
