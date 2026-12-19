## MOD-601：收起普通升级选牌后，经背包把最后一件武器移走，再从等级栏重开、点原候选 —— 全程真实引擎输入。
## 先按 tests/ui/test_mod_601_offer_reopen.gd 的搜索找到自然样例（开局屏挑免费「进攻」那套，种子 + 路径），再分四趟重走到选牌弹出那一刻：
##   main：选牌开着按 B（看背包让不让开）→ Esc 收起 → B 开包 → 逐件双击武器丢地上 → B 关包 → 鼠标点等级格重开 → 鼠标点原候选 → B 开包 → 地上逐件双击捡回
##   move：只在棋盘里拖动最后一件武器（按下、拖、松开）
##   keep：只丢第一件、留第二件
##   back：全丢后确认前再从地上捡回，然后点
## 每步记：选牌开没开、背包开没开、棋盘 / 地上武器、这批候选（合格与否）、选牌次数、picked 信号、武器编译数值；关键步截图。
##
##     xvfb-run -a -s "-screen 0 2560x1600x24" godot --path . --rendering-driver opengl3 --script res://tools/mod_601_offer_frames.gd -- --out=目录 [--lang=zh|en]
extends CliTool

const T := preload("res://tests/ui/test_mod_601_offer_reopen.gd")
const C := preload("res://core/run/mod_601/mod601_offer_check.gd")
const MODES := ["main", "move", "keep", "back"]
const GAP := 4

var _frames := 0
var _sample := {}
var _mode_i := -1
var _game = null
var _flow: GameFlow = null
var _map = null
var _lv: LevelModule = null
var _steps: Array = []
var _step_i := 0
var _wait := 0
var _rows: Array[Dictionary] = []
var _out_dir := ""
var _card := -1
var _cid := ""
var _ws: Array[int] = []
var _stats0 := {}
var _seen: Array[String] = []
var _shots: Array[String] = []
var _judge := {}
var _queue: Array[InputEvent] = []


func run() -> void:
	var args: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	_out_dir = str(args.get("out", "user://mod_601"))
	if args.has("lang"):
		TranslationServer.set_locale(str(args["lang"]))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out_dir))


func tick(_delta: float) -> bool:
	_frames += 1
	if _frames == 2:
		_sample = T.search(root)["found"]
		if _sample.is_empty():
			_write()
			return true
		_next_mode()
		return false
	if _frames < 2 or _game == null:
		return _frames > 2
	if not _queue.is_empty():
		_send(_queue.pop_front())     # 一帧一个输入事件：同一帧塞进按下、松开、再按下，拖动层会把第一下当成「抓起」
		return false
	if _wait > 0:
		_wait -= 1
		return false
	if _step_i >= _steps.size():
		_end_mode()
		return _mode_i >= MODES.size()
	var st: Array = _steps[_step_i]
	_step_i += 1
	call(String(st[0]), st.slice(1))
	_wait = GAP
	return false


func _next_mode() -> void:
	_mode_i += 1
	if _mode_i >= MODES.size():
		_write()
		return
	var got := T.replay(root, _sample)
	_game = got[0]
	_flow = got[1]
	_map = got[2]
	if _map == null:
		_rows.append({"mode": MODES[_mode_i], "step": "重走没到同一刻"})
		_end_mode()
		return
	_lv = LevelModule.of(_flow.run)
	_card = C.weapon_card(_lv)
	_cid = String(_lv.offer_ids[_card])
	_ws = C.weapons(_flow.run)
	_stats0 = C.weapon_stats(_flow.run)
	_seen = []
	_lv.picked.connect(func(x: StringName) -> void: _seen.append(String(x)))
	_steps = []
	_step_i = 0
	_wait = GAP
	var m: String = MODES[_mode_i]
	_steps.append(["_record", "选牌弹出", "open"])
	if m == "main":
		_steps.append(["_key", KEY_B, "选牌开着按 B"])
		_steps.append(["_record", "按 B 之后", "b_on_pick"])
		_steps.append(["_close_bag_if_open"])
	_steps.append(["_key", KEY_ESCAPE, "Esc 收起"])
	_steps.append(["_record", "收起", ""])
	_steps.append(["_key", KEY_B, "B 开包"])
	_steps.append(["_record", "背包开着", "bag"])
	match m:
		"main", "back":
			for uid in _ws:
				_steps.append(["_double_board", uid])
				_steps.append(["_record", "双击 %d" % uid, "drop_%d" % uid if m == "main" else ""])
			if m == "back":
				for uid in _ws:
					_steps.append(["_double_ground", uid])
					_steps.append(["_record", "地上双击 %d 捡回" % uid, ""])
		"move":
			_steps.append(["_drag", _ws[-1]])
			_steps.append(["_record", "拖动 %d" % _ws[-1], "moved"])
		"keep":
			_steps.append(["_double_board", _ws[0]])
			_steps.append(["_record", "双击 %d（留 %s）" % [_ws[0], _ws.slice(1)], "kept"])
	_steps.append(["_key", KEY_B, "B 关包"])
	_steps.append(["_record", "关包", ""])
	_steps.append(["_click_level"])
	_steps.append(["_judge_now"])
	_steps.append(["_record", "点等级格重开", "reopen" if m == "main" else ""])
	_steps.append(["_click_card"])
	_steps.append(["_record", "点原候选 %s" % _cid, "picked" if m == "main" else "picked_" + m])
	if m == "main":
		_steps.append(["_key", KEY_B, "B 开包"])
		for uid in _ws:
			_steps.append(["_double_ground", uid])
			_steps.append(["_record", "地上双击 %d 捡回" % uid, ""])
		_steps.append(["_record", "全捡回", "back_on"])


func _end_mode() -> void:
	if _game != null:
		_game.queue_free()
	_game = null
	_next_mode()


# ---- 真实输入 ----

func _send(ev: InputEvent) -> void:
	if ev is InputEventMouse:
		var m := ev as InputEventMouse
		m.position = root.get_final_transform() * m.position
		m.global_position = m.position
		Input.warp_mouse(m.position)     # 拖动层松手按「鼠标现在在哪」落：光发事件不挪真指针，松手会落在屏幕中央
	Input.parse_input_event(ev)


func _mouse_to(p: Vector2, held: bool = false) -> void:
	var mv := InputEventMouseMotion.new()
	mv.position = p
	if held:
		mv.button_mask = MOUSE_BUTTON_MASK_LEFT
	_queue.append(mv)


func _mouse_button(p: Vector2, down: bool, double: bool = false) -> void:
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_LEFT
	b.pressed = down
	b.double_click = double
	b.position = p
	if down:
		b.button_mask = MOUSE_BUTTON_MASK_LEFT
	_queue.append(b)


func _key(a: Array) -> void:
	for down in [true, false]:
		var k := InputEventKey.new()
		k.keycode = a[0]
		k.physical_keycode = a[0]
		k.pressed = down
		Input.parse_input_event(k)
	_note("按键 %s" % a[1])


func _close_bag_if_open(_a: Array) -> void:
	if _map._bag != null:
		_key([KEY_B, "B 关包（选牌开着时按 B 打开的）"])


func _click(p: Vector2, double: bool = false) -> void:
	_mouse_to(p)
	_mouse_button(p, true)
	_mouse_button(p, false)
	if double:
		_mouse_button(p, true, true)
		_mouse_button(p, false)


## 棋盘上这件真占着的一格的中心（L 形的包围盒中心可能落在底下的包上）；at = 这件落点挪到哪（默认原地）
func _cell_pos(view: Control, inst: ItemInstance, at: Vector2i) -> Vector2:
	var c: Vector2i = inst.cells()[0]
	return view.get_global_transform_with_canvas() * (view.cell_origin_px(at + c) + Vector2.ONE * view.cell_px * 0.5)


func _double_board(a: Array) -> void:
	var pan = _game.base().bag_panel()
	if pan == null:
		_note("背包没开")
		return
	var inst := _flow.run.board.get_item(a[0])
	_click(_cell_pos(pan.board_view, inst, inst.origin), true)


func _double_ground(a: Array) -> void:
	var pan = _game.base().bag_panel()
	if pan == null or pan.ground == null:
		_note("背包或地上那层不在")
		return
	var g = pan.ground
	var r: Rect2 = g.item_rect(a[0])
	var hit := r.get_center()
	for k in 64:     # 包围盒中心可能落在 L 形的空处：在框里找一个真打得中这件的点
		var q := r.position + Vector2((k % 8 + 0.5) / 8.0 * r.size.x, (floorf(k / 8.0) + 0.5) / 8.0 * r.size.y)
		if g.uid_at_local(q) == a[0]:
			hit = q
			break
	_click(g.get_global_transform_with_canvas() * hit, true)


func _drag(a: Array) -> void:
	var pan = _game.base().bag_panel()
	var view: Control = pan.board_view
	var rs := _flow.run
	var inst := rs.board.get_item(a[0])
	var target := Vector2i(-1, -1)
	for y in rs.board.size.y:
		for x in rs.board.size.x:
			var at := Vector2i(x, y)
			if target.x < 0 and at != inst.origin and rs.board.can_place_item(inst, at, inst.rotation):
				target = at
	if target.x < 0:
		_note("棋盘里没地方挪")
		return
	var from := _cell_pos(view, inst, inst.origin)
	var to := _cell_pos(view, inst, target)
	_mouse_to(from)
	_mouse_button(from, true)
	for k in range(1, 9):
		_mouse_to(from.lerp(to, k / 8.0), true)
	_mouse_button(to, false)
	_note("从 %s 拖向 %s" % [inst.origin, target])


func _click_level(_a: Array) -> void:
	var w: Control = _map._hud_host.widget(&"level")
	if w == null:
		_note("等级格不在")
		return
	_click(w.get_global_rect().get_center())


func _click_card(_a: Array) -> void:
	var pan: LevelPickPanel = _map.level_pick_panel()
	if pan == null:
		_note("选牌没开")
		return
	var btn := pan.find_child("Card%d" % _card, true, false) as Control
	if btn == null:
		_note("找不到第 %d 张牌" % _card)
		return
	_click(btn.get_global_rect().get_center())


func _judge_now(_a: Array) -> void:
	if MODES[_mode_i] == "main":
		_judge = C.judge(_flow.run, _lv, _card)


# ---- 记录 ----

var _pending_note := ""


func _note(s: String) -> void:
	_pending_note += ("；" if _pending_note != "" else "") + s


func _record(a: Array) -> void:
	var rs := _flow.run
	var rows := C.offer_rows(_lv)
	var offer := ", ".join(rows.map(func(r: Dictionary) -> String: return "%s%s" % [r["id"], "" if bool(r["eligible"]) else "✗"]))
	var stats := C.weapon_stats(rs)
	_rows.append({"mode": MODES[_mode_i], "step": a[0], "note": _pending_note, "pick": _map.level_pick_open(), "bag": _map._bag != null,
		"board": ", ".join(C.weapons(rs).map(func(u: int) -> String: return "%d@%d,%d" % [u, rs.board.get_item(u).origin.x, rs.board.get_item(u).origin.y])), "ground": C.ground_weapons(rs), "offer": offer, "picks": _lv.picks_done, "count": _lv.count_of(StringName(_cid)),
		"seen": _seen.duplicate(), "stats": stats})
	_pending_note = ""
	if String(a[1]) != "":
		_shot("%s_%s" % [MODES[_mode_i], a[1]])


func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var img := root.get_texture().get_image()
	if img == null:
		return
	if img.get_width() > 1600:
		img.resize(1600, int(img.get_height() * 1600.0 / img.get_width()), Image.INTERPOLATE_LANCZOS)
	var p := "%s/%s.jpg" % [_out_dir, name]
	img.save_jpg(ProjectSettings.globalize_path(p), 0.85)
	_shots.append(name)


func _write() -> void:
	var lines: Array[String] = []
	lines.append("# MOD-601 真实输入逐步记录")
	lines.append("")
	if _sample.is_empty():
		lines.append("种子 1–%d 里没有自然样例。" % T.SEEDS)
	else:
		lines.append("自然样例：开局屏挑「%s」，种子 %d，路径 %s。原候选第 %d 张 %s，棋盘武器 %s。" % [T.PRESET, int(_sample["seed"]), str(_sample["path"]), _card, _cid, str(_ws)])
		lines.append("")
		lines.append("main 趟等级格重开后、点牌前的只读复核：%s" % str(_judge))
		lines.append("")
		lines.append("选牌前武器数值（定点）：%s" % str(_stats0))
		lines.append("")
		lines.append("| 趟 | 步 | 说明 | 选牌开 | 背包开 | 棋盘武器（uid@格） | 地上武器 | 候选（✗ 不合格） | 普通选牌次数 | 这张层数 | picked 信号 | 武器数值（定点） |")
		lines.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
		for r in _rows:
			lines.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [r["mode"], r["step"], r.get("note", ""), r.get("pick", ""), r.get("bag", ""),
				r.get("board", ""), r.get("ground", ""), r.get("offer", ""), r.get("picks", ""), r.get("count", ""), r.get("seen", ""), str(r.get("stats", "")).replace("|", "/")])
		lines.append("")
		lines.append("截图：%s" % ", ".join(_shots))
	var text := "\n".join(lines) + "\n"
	var f := FileAccess.open("%s/a1_frames.md" % _out_dir, FileAccess.WRITE)
	if f != null:
		f.store_string(text)
	print(text)
	finish(0)
