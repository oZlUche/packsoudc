## MOD-617：初种「继续培育 / 采摘」后同一个窗接着摆下一批牌 —— 真实引擎输入逐帧时间线 + 截图。
## 样例同 MOD-604（tests/ui/test_mod_617_click_through.gd 找）：最后一步之前【直接置位】初种待选，鼠标点地图上的点走过去升级，先摆初种两张。
## 每趟在「继续培育」(keep) 或「采摘」(pick) 上点两下，变的是：
##   位置：center = 牌正中；off = 牌靠外侧 15%（keep 在左、pick 在右）
##   间隔：dbl = 按下、松开、带 double_click 的按下、松开连着四帧；gapN = 一下点完等 N 帧再点一下
##   批次：undrawn = 普通那批升级时还没抽（选完初种当场现抽）；cached = 普通那批先弹、点普通第 1 张后才摆初种
##   guard = 副本：面板换成 G.Guarded（300 ms），再等 40 帧主动点普通第 3 张
## 逐帧记：帧号、毫秒、发的事件、指针、指针下是第几张牌、悬停控件、焦点、「获得」弹窗在不在、这一批、普通次数、picked 信号、新实例。
##
##     xvfb-run -a -s "-screen 0 2560x1600x24" godot --path . --rendering-driver opengl3 --script res://tools/mod_617_click_frames.gd -- --out=目录
extends CliTool

const T := preload("res://tests/ui/test_mod_617_click_through.gd")
const Q := preload("res://core/run/mod_617/mod617_click_through.gd")
const G := preload("res://tools/mod_617_guarded_panel.gd")
const MODES: Array[String] = [
	"undrawn_keep_center_dbl", "undrawn_keep_off_dbl", "undrawn_keep_off_gap6", "undrawn_keep_off_gap30", "undrawn_keep_center_gap6",
	"undrawn_pick_center_dbl", "undrawn_pick_off_dbl", "undrawn_pick_off_gap6", "undrawn_pick_off_gap30",
	"cached_keep_off_dbl", "cached_pick_off_dbl",
	"guard_keep_off_dbl", "guard_keep_off_gap6",
]

var _frames := 0
var _sample := {}
var _mode_i := -1
var _game = null
var _flow: GameFlow = null
var _map = null
var _lv: LevelModule = null
var _guard: G.Guarded = null
## 动作队列：每项 [名字, 参数...]，一帧一项
var _plan: Array = []
var _rows: Array[Dictionary] = []
var _sum: Array[Dictionary] = []
var _out_dir := ""
var _seen: Array[String] = []
var _shots: Array[String] = []
var _items0 := {}
var _picks0 := 0
var _batch_seed: Array = []
var _batch_next: Array = []
var _log_on := false
var _last_ev := ""
var _last_pos := Vector2(-1, -1)
## 副本面板的拦 / 收（面板关窗时会被释放，每帧抄一份）
var _g_refused: Array = []
var _g_accepted := -1


func run() -> void:
	var args: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	_out_dir = str(args.get("out", "user://mod_617"))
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
	if _log_on:
		_row()
	if _plan.is_empty():
		_end_mode()
		return _mode_i >= MODES.size()
	var st: Array = _plan.pop_front()
	call(String(st[0]), st.slice(1))
	return false


func _mode() -> String:
	return MODES[_mode_i]


func _next_mode() -> void:
	_mode_i += 1
	if _mode_i >= MODES.size():
		_write()
		return
	var m := _mode()
	var cached := m.begins_with("cached")
	var got := T.replay(root, _sample, cached)
	_game = got[0]
	_flow = got[1]
	_map = got[2]
	_lv = LevelModule.of(_flow.run)
	_guard = null
	_g_refused = []
	_g_accepted = -1
	_seen = []
	_lv.picked.connect(func(x: StringName) -> void: _seen.append(String(x)))
	_plan = []
	_log_on = false
	_batch_seed = []
	_batch_next = []
	var keep := m.contains("_keep_")
	var i := 0 if keep else 1
	var fx := 0.5 if m.contains("_center_") else (0.15 if keep else 0.85)
	_w(4)
	if cached:
		# 普通那批先弹 → Esc 收起 →【直接置位】→ 点等级格重开（先摆普通）→ 点普通第 1 张 → 接着摆初种
		_plan.append(["_esc"])
		_w(4)
		_plan.append(["_due"])
		_w(2)
		_plan.append(["_click_level"])
		_w(20)
		_plan.append(["_click_card_once", 0, 0.5])
		_w(20)
	else:
		_plan.append(["_due"])
		_w(2)
		_plan.append(["_click_node"])
		_w(120)
		_plan.append(["_settle"])
		_w(20)
	if m.begins_with("guard"):
		_plan.append(["_swap"])
		_w(20)
	_plan.append(["_begin", i])
	_plan.append(["_shot_now", "seed"])
	if m.ends_with("_dbl"):
		_plan.append(["_move", i, fx])
		_plan.append(["_btn", true, false])
		_plan.append(["_btn", false, false])
		_plan.append(["_btn", true, true])
		_plan.append(["_btn", false, false])
	else:
		var gap := int(m.get_slice("_gap", 1))
		_plan.append(["_move", i, fx])
		_plan.append(["_btn", true, false])
		_plan.append(["_btn", false, false])
		_w(gap)
		_plan.append(["_btn", true, false])
		_plan.append(["_btn", false, false])
	_w(8)
	_plan.append(["_shot_now", "after"])
	if m.begins_with("guard"):
		_w(40)
		_plan.append(["_click_card_once", 2, 0.5])
		_w(10)
		_plan.append(["_shot_now", "active"])
	_plan.append(["_finish"])


func _w(n: int) -> void:
	for k in n:
		_plan.append(["_noop"])


func _end_mode() -> void:
	if _game != null:
		_game.queue_free()
	_game = null
	_next_mode()


# ---- 动作 ----

func _noop(_a: Array) -> void:
	pass


func _send(ev: InputEvent) -> void:
	if ev is InputEventMouse:
		var m := ev as InputEventMouse
		m.position = root.get_final_transform() * m.position
		m.global_position = m.position
		Input.warp_mouse(m.position)     # 真指针跟着挪：只发事件不挪指针，松手判定按屏幕中央
	Input.parse_input_event(ev)
	_prev_ms = Time.get_ticks_msec()


func _move(a: Array) -> void:
	var pan: LevelPickPanel = _map.level_pick_panel()
	var rects := G.card_rects(pan)
	if int(a[0]) >= rects.size():
		_last_ev = "找不到第 %d 张" % (int(a[0]) + 1)
		return
	_last_pos = G.point_in(rects[int(a[0])], float(a[1]), 0.5)
	var mv := InputEventMouseMotion.new()
	mv.position = _last_pos
	_send(mv)
	_last_ev = "移到第 %d 张（%.0f%%）" % [int(a[0]) + 1, float(a[1]) * 100.0]


func _btn(a: Array) -> void:
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_LEFT
	b.pressed = bool(a[0])
	b.double_click = bool(a[1])
	b.position = _last_pos
	if bool(a[0]):
		b.button_mask = MOUSE_BUTTON_MASK_LEFT
	_send(b)
	_last_ev = ("按下" + ("（双击）" if bool(a[1]) else "")) if bool(a[0]) else "松开"


## 单独点一下（移、按、松三帧排进队列最前面）
func _click_card_once(a: Array) -> void:
	_plan.push_front(["_btn", false, false])
	_plan.push_front(["_btn", true, false])
	_plan.push_front(["_move", int(a[0]), float(a[1])])


func _esc(_a: Array) -> void:
	for down in [true, false]:
		var k := InputEventKey.new()
		k.keycode = KEY_ESCAPE
		k.physical_keycode = KEY_ESCAPE
		k.pressed = down
		Input.parse_input_event(k)


func _click_level(_a: Array) -> void:
	var w: Control = _map._hud_host.widget(&"level")
	if w == null:
		return
	_last_pos = w.get_global_rect().get_center()
	_plan.push_front(["_btn", false, false])
	_plan.push_front(["_btn", true, false])
	var mv := InputEventMouseMotion.new()
	mv.position = _last_pos
	_send(mv)


func _click_node(_a: Array) -> void:
	var to := int((_sample["path"] as Array)[-1])
	var view = _map._view
	_last_pos = view.get_global_transform_with_canvas() * view.to_screen(view.positions()[to])
	_plan.push_front(["_btn", false, false])
	_plan.push_front(["_btn", true, false])
	var mv := InputEventMouseMotion.new()
	mv.position = _last_pos
	_send(mv)


## 走完那一步的界面（战斗、战利品、事件）按测试里的同样收尾（方法调用），回到地图
func _settle(_a: Array) -> void:
	if _flow.screen != GameFlow.Screen.MAP:
		T.back_to_map(_game, _flow, _map)


func _due(_a: Array) -> void:
	T.make_due(_lv)


func _swap(_a: Array) -> void:
	_guard = G.swap_in(_map, 300)


func _begin(_a: Array) -> void:
	_items0 = Q.items(_flow.run)
	_picks0 = _lv.picks_done
	_batch_seed = _lv.offer_ids.duplicate()
	_seen.clear()
	_log_on = true
	_last_ev = "开始（这一批 %s）" % ", ".join(_batch_seed)


func _shot_now(a: Array) -> void:
	_shot("%s_%s" % [_mode(), a[0]])


func _finish(_a: Array) -> void:
	_log_on = false
	var gift := Q.gained(_items0, Q.items(_flow.run))
	var t_switch := -1
	var t_down := -1
	for r in _rows:
		if r["mode"] != _mode():
			continue
		if t_switch < 0 and String(r["offer"]) != ", ".join(_batch_seed):
			t_switch = int(r["ms_prev"])
		elif t_switch >= 0 and t_down < 0 and String(r["ev"]).begins_with("按下"):
			t_down = int(r["ms_prev"])
	_sum.append({"mode": _mode(), "gap_ms": t_down - t_switch if t_switch >= 0 and t_down >= 0 else -1,
		"refused": _g_refused.duplicate(), "accepted": _g_accepted, "seed_batch": Q.is_seed_batch(_batch_seed), "next": ", ".join(_batch_next), "seen": _seen.duplicate(),
		"normal": _lv.picks_done - _picks0, "gift": gift.size(), "open": _map.level_pick_open(), "now": ", ".join(_lv.offer_ids)})


# ---- 记录 ----

func _row() -> void:
	if _guard != null and is_instance_valid(_guard):
		_g_refused = _guard.refused.duplicate()
		_g_accepted = _guard.accepted.size()
	var pan: LevelPickPanel = _map.level_pick_panel()
	var ids := _lv.offer_ids.duplicate()
	if _batch_next.is_empty() and not _batch_seed.is_empty() and str(ids) != str(_batch_seed) and not ids.is_empty():
		_batch_next = ids
	var hov: Control = root.gui_get_hovered_control()
	var foc: Control = root.gui_get_focus_owner()
	var gp = _map.get("_gift_popup")
	_rows.append({"mode": _mode(), "f": _frames, "ms": Time.get_ticks_msec(), "ms_prev": _prev_ms, "ev": _last_ev, "pos": _last_pos,
		"card": G.card_at(pan, _last_pos) if pan != null else -2, "hover": String(hov.name) if hov != null else "-",
		"hover_path": _short(hov), "focus": String(foc.name) if foc != null else "-",
		"gift": gp != null and is_instance_valid(gp) and (gp as Control).is_visible_in_tree(), "offer": ", ".join(ids), "picks": _lv.picks_done - _picks0,
		"seen": _seen.duplicate(), "open": _map.level_pick_open()})
	_last_ev = ""


var _prev_ms := 0


func _short(c: Control) -> String:
	if c == null:
		return "-"
	var parts: Array[String] = []
	var n: Node = c
	for k in 3:
		if n == null:
			break
		parts.push_front(String(n.name))
		n = n.get_parent()
	return "/".join(parts)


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
	var lines: Array[String] = ["# MOD-617 真实输入逐帧记录", ""]
	if _sample.is_empty():
		lines.append("没有自然样例。")
	else:
		lines.append("自然样例：老玩家存档（万神院、自然之神、声望 %d、【禁用】1 级），开局屏「%s」，种子 %d，开局质变拿【初种】，路径 %s。" % [T.REP, T.PRESET, int(_sample["seed"]), str(_sample["path"])])
		lines.append("「【直接置位】」= 初种阶段 1 + 待选（自然路线每场新生 0 层，长不到）；走到那一步后的战斗 / 事件界面用测试里的同样收尾（方法调用）；其余全是引擎输入。")
		lines.append("")
		lines.append("## 各趟结果")
		lines.append("")
		lines.append("「换批→再按下」= 换成下一批的那一下松开，到第二次按下发出之间的毫秒数（xvfb 下一帧约 100 ms）。")
		lines.append("")
		lines.append("| 趟 | 先摆初种 | 下一批 | 换批→再按下 ms | picked 信号 | 普通 +N | 新实例 | 窗开 | 末了这一批 | 副本拦下 / 收下 |")
		lines.append("|---|---|---|---|---|---|---|---|---|---|")
		for s in _sum:
			var ref: Array[String] = []
			for r: Dictionary in s["refused"]:
				ref.append("%s（%d ms）" % [r["why"], int(r["since"])])
			lines.append("| %s | %s | %s | %d | %s | %d | %d | %s | %s | %s |" % [s["mode"], s["seed_batch"], s["next"], int(s["gap_ms"]), s["seen"], int(s["normal"]), int(s["gift"]), s["open"], s["now"],
				("%s / %d" % ["；".join(ref) if not ref.is_empty() else "无", int(s["accepted"])]) if int(s["accepted"]) >= 0 else "—"])
		lines.append("")
		lines.append("## 逐帧时间线")
		lines.append("")
		lines.append("「第几张」= 这一帧指针落在当前这一批的第几张（-1 = 牌缝或牌外）。行是这一帧开头读的状态（上一帧发的事件已处理）。")
		lines.append("")
		lines.append("| 趟 | 帧 | ms | 事件 | 指针 | 第几张 | 悬停 | 焦点 | 获得弹窗 | 这一批 | 普通 +N | picked |")
		lines.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
		for r in _rows:
			lines.append("| %s | %d | %d | %s | (%.0f, %.0f) | %d | %s | %s | %s | %s | %d | %s |" % [r["mode"], int(r["f"]), int(r["ms"]), r["ev"], r["pos"].x, r["pos"].y, int(r["card"]),
				r["hover_path"], r["focus"], r["gift"], r["offer"], int(r["picks"]), r["seen"]])
		lines.append("")
		lines.append("截图：%s" % ", ".join(_shots))
	var text := "\n".join(lines) + "\n"
	var f := FileAccess.open("%s/a1_frames.md" % _out_dir, FileAccess.WRITE)
	if f != null:
		f.store_string(text)
	print("\n".join(lines.slice(0, 30)))
	finish(0)
