## MOD-604：初种「继续培育 / 采摘」与普通升级共用选牌窗 —— 真实引擎输入逐步记录 + 截图。
## 先按 tests/ui/test_mod_604_seed_queue.gd 找自然样例（老玩家存档、自然之神、开局拿到初种、第一次普通升级弹窗），再分趟重走：
##   cached_keep / cached_pick：普通那批已抽 → Esc 收起 →【直接置位】初种待选 → 鼠标点等级格重开 → 点普通第 1 张 → 鼠标点重选 / 跳过 / 禁用（应按不动）
##                              → Esc → 点等级格重开 → 点「继续培育」或「采摘」→ 往后走几步看下一战初种点数
##   undrawn：停在最后一步前 →【直接置位】→ 鼠标点地图上的点走过去升级 → 先摆初种 → Esc → 重开 → 点继续 → 点普通第 1 张
##   double：同 undrawn，但在「采摘」上真双击（按下、松开、带 double_click 的按下、松开，一帧一个）
## 每步记：选牌开没开、这一批、current_pick、欠几次、普通选牌次数、初种阶段 / 点数 / 待选、重选 / 跳过 / 禁用（用过 / 剩）、picked 信号、新多出来的物品实例。
##
##     xvfb-run -a -s "-screen 0 2560x1600x24" godot --path . --rendering-driver opengl3 --script res://tools/mod_604_seed_frames.gd -- --out=目录
extends CliTool

const T := preload("res://tests/ui/test_mod_604_seed_queue.gd")
const Q := preload("res://core/run/mod_604/mod604_seed_queue.gd")
const MODES := ["cached_keep", "cached_pick", "undrawn", "double"]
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
var _seen: Array[String] = []
var _shots: Array[String] = []
var _queue: Array[InputEvent] = []
var _items0 := {}
var _note_s := ""


func run() -> void:
	var args: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	_out_dir = str(args.get("out", "user://mod_604"))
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
		_send(_queue.pop_front())     # 一帧一个输入事件
		return false
	if _wait > 0:
		_wait -= 1
		return false
	if _step_i >= _steps.size():
		_end_mode()
		return _mode_i >= MODES.size()
	var st: Array = _steps[_step_i]
	_step_i += 1
	_wait = GAP
	call(String(st[0]), st.slice(1))
	return false


func _next_mode() -> void:
	_mode_i += 1
	if _mode_i >= MODES.size():
		_write()
		return
	var m: String = MODES[_mode_i]
	var cached := m.begins_with("cached")
	var got := T.replay(root, _sample, cached)
	_game = got[0]
	_flow = got[1]
	_map = got[2]
	_lv = LevelModule.of(_flow.run)
	_seen = []
	_lv.picked.connect(func(x: StringName) -> void: _seen.append(String(x)))
	_items0 = Q.items(_flow.run)
	_steps = []
	_step_i = 0
	_wait = GAP
	if cached:
		_steps.append(["_record", "普通选牌弹出", "open"])
		_steps.append(["_key", KEY_ESCAPE, "Esc"])
		_steps.append(["_record", "收起", ""])
		_steps.append(["_due"])
		_steps.append(["_record", "【直接置位】初种待选", ""])
		_steps.append(["_click_level"])
		_steps.append(["_record", "点等级格重开", "reopen"])
		_steps.append(["_click_card", 0, false])
		_steps.append(["_record", "点普通第 1 张", "seed_batch"])
		for b in ["Reroll", "Skip", "Remove"]:
			_steps.append(["_click_key", b])
			_steps.append(["_record", "点 %s 键" % b, ""])
		_steps.append(["_key", KEY_ESCAPE, "Esc"])
		_steps.append(["_click_level"])
		_steps.append(["_record", "收起再重开", "seed_reopen"])
		_steps.append(["_click_card", 0 if m == "cached_keep" else 1, false])
		_steps.append(["_record", "点「%s」" % ("继续培育" if m == "cached_keep" else "采摘"), "done"])
		_steps.append(["_walk_on"])
		_steps.append(["_record", "往后走（方法调用）", ""])
	else:
		_steps.append(["_record", "最后一步之前", ""])
		_steps.append(["_due"])
		_steps.append(["_click_node"])
		_steps.append(["_wait_frames", 120])
		_steps.append(["_settle"])
		_steps.append(["_record", "点地图上的点走过去", "seed_first"])
		if m == "undrawn":
			_steps.append(["_key", KEY_ESCAPE, "Esc"])
			_steps.append(["_click_level"])
			_steps.append(["_record", "收起再重开", ""])
			_steps.append(["_click_card", 0, false])
			_steps.append(["_record", "点「继续培育」", "normal_after"])
			_steps.append(["_click_card", 0, false])
			_steps.append(["_record", "点普通第 1 张", "done"])
		else:
			_steps.append(["_click_card", 1, true])
			_steps.append(["_record", "「采摘」上双击", "double"])


func _end_mode() -> void:
	if _game != null:
		_game.queue_free()
	_game = null
	_next_mode()


# ---- 输入 ----

func _send(ev: InputEvent) -> void:
	if ev is InputEventMouse:
		var m := ev as InputEventMouse
		m.position = root.get_final_transform() * m.position
		m.global_position = m.position
		Input.warp_mouse(m.position)     # 真指针跟着挪：只发事件不挪指针，松手判定按屏幕中央
	Input.parse_input_event(ev)


func _mouse(p: Vector2, down: bool, double: bool = false) -> void:
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_LEFT
	b.pressed = down
	b.double_click = double
	b.position = p
	if down:
		b.button_mask = MOUSE_BUTTON_MASK_LEFT
	_queue.append(b)


func _click(p: Vector2, double: bool = false) -> void:
	var mv := InputEventMouseMotion.new()
	mv.position = p
	_queue.append(mv)
	_mouse(p, true)
	_mouse(p, false)
	if double:
		_mouse(p, true, true)
		_mouse(p, false)


func _key(a: Array) -> void:
	for down in [true, false]:
		var k := InputEventKey.new()
		k.keycode = a[0]
		k.physical_keycode = a[0]
		k.pressed = down
		Input.parse_input_event(k)
	_note("按键 %s" % a[1])


func _click_level(_a: Array) -> void:
	var w: Control = _map._hud_host.widget(&"level")
	if w == null:
		_note("等级格不在")
		return
	_click(w.get_global_rect().get_center())
	_note("鼠标点等级格")


func _click_card(a: Array) -> void:
	var pan: LevelPickPanel = _map.level_pick_panel()
	if pan == null:
		_note("选牌没开")
		return
	var btn := pan.find_child("Card%d" % int(a[0]), true, false) as Control
	if btn == null:
		_note("找不到第 %d 张" % int(a[0]))
		return
	_note("鼠标%s第 %d 张（%s）" % ["双击" if bool(a[1]) else "点", int(a[0]) + 1, _lv.offer_ids[int(a[0])] if int(a[0]) < _lv.offer_ids.size() else "?"])
	_click(btn.get_global_rect().get_center(), bool(a[1]))


func _click_key(a: Array) -> void:
	var pan: LevelPickPanel = _map.level_pick_panel()
	var b := pan.find_child(String(a[0]), true, false) as Button if pan != null else null
	if b == null or not b.is_visible_in_tree():
		_note("%s 键不在（visible %s）" % [a[0], str(b.visible) if b != null else "无"])
		return
	_note("%s 键 disabled=%s" % [a[0], b.disabled])
	_click(b.get_global_rect().get_center())


func _click_node(_a: Array) -> void:
	var path: Array = _sample["path"]
	var to := int(path[-1])
	var view = _map._view
	_click(view.get_global_transform_with_canvas() * view.to_screen(view.positions()[to]))
	_note("鼠标点地图上的点 %d" % to)


## 走完那一步的界面（战斗、战利品、事件）按测试里的同样收尾（方法调用），回到地图
func _settle(_a: Array) -> void:
	_note("走到后：选牌%s开着，屏 %s" % ["" if _map.level_pick_open() else "没", GameFlow.Screen.find_key(_flow.screen)])
	_shot("%s_arrive" % MODES[_mode_i])
	if _flow.screen != GameFlow.Screen.MAP:
		T.back_to_map(_game, _flow, _map)
		_note("界面收尾（方法调用，事件选第一个能选的）")


func _wait_frames(a: Array) -> void:
	_wait = int(a[0])     # 棋子走过去的动画


func _due(_a: Array) -> void:
	T.make_due(_lv)
	_note("【直接置位】阶段 1 + 待选")


func _walk_on(_a: Array) -> void:
	_note("往后 4 步（方法调用）：%s" % str(T.next_battles(_game, _flow, _map, 4)))


# ---- 记录 ----

func _note(s: String) -> void:
	_note_s += ("；" if _note_s != "" else "") + s


func _record(a: Array) -> void:
	var s := Q.snap(_lv)
	_rows.append({"mode": MODES[_mode_i], "step": a[0], "note": _note_s, "open": _map.level_pick_open(), "offer": ", ".join(s["offer"]),
		"current": s["current"], "pending": s["pending"], "picks": s["picks_done"], "seed": "%d / %d / %s" % [s["stage"], s["pts"], s["due"]],
		"aids": "%s %s %s" % [s["rerolls"], s["skips"], s["removals"]], "seen": _seen.duplicate(), "gift": Q.gained(_items0, Q.items(_flow.run))})
	_note_s = ""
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
	img.save_jpg(ProjectSettings.globalize_path("%s/%s.jpg" % [_out_dir, name]), 0.85)
	_shots.append(name)


func _write() -> void:
	var lines: Array[String] = ["# MOD-604 真实输入逐步记录", ""]
	if _sample.is_empty():
		lines.append("没有自然样例。")
	else:
		lines.append("自然样例：老玩家存档（万神院、自然之神、声望 %d、【禁用】1 级），开局屏「%s」，种子 %d，开局质变拿【初种】，路径 %s。" % [T.REP, T.PRESET, int(_sample["seed"]), str(_sample["path"])])
		lines.append("「【直接置位】」= 初种阶段 1 + 待选（自然路线这套出装每场新生 0 层，长不到）；「方法调用」= 不是引擎输入。重选 / 跳过 / 禁用列 = [用过, 剩]。")
		lines.append("")
		lines.append("| 趟 | 步 | 输入与说明 | 窗开 | 这一批 | current | 欠 | 普通次数 | 初种 阶段/点数/待选 | 重选 跳过 禁用 | picked 信号 | 新实例 |")
		lines.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
		for r in _rows:
			lines.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [r["mode"], r["step"], r["note"], r["open"], r["offer"], r["current"], r["pending"], r["picks"], r["seed"], r["aids"], r["seen"], str(r["gift"]).replace("|", "/")])
		lines.append("")
		lines.append("截图：%s" % ", ".join(_shots))
	var text := "\n".join(lines) + "\n"
	var f := FileAccess.open("%s/a1_frames.md" % _out_dir, FileAccess.WRITE)
	if f != null:
		f.store_string(text)
	print(text)
	finish(0)
