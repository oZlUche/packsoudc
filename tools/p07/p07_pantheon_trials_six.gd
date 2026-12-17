extends SceneTree
## P07-T17 六项试题截图与键鼠两轮（真实输入事件，逐帧跑；隔离存档 `user://p07_pantheon_trials_six_*`，候选开关只在本工具里打开，不改设置文件）：
## 营地万神院页 → 目录「无信角色」组、滚到中段 → 开目标选单（六行）→ 选中技巧、选单滚到底 → 技巧去试试 → 打一场 → 退回技巧行 →
## 日神去试试 → 打一场 → 退回 → 自然 → 打一场 → 退回 → 蛮神 → 打一场 → 退回 → 选单返回：目录原组、原滚动，焦点回「想试什么？」。
## keys：开题 = 焦点放到「去试试」按回车；打一场 = 焦点放到打一场键按回车；退回 = 键盘 Esc。
## mouse：点行、点去试试、点打一场、点返回键；选单返回点【返回】。
## 每题打一场前用程序调用把选择换到达标的一组（同 test_p07_pantheon_trials_six 的正例），单列在记录里。
## 每步核对写到 <outdir>/six_<lang>_<tier>_<wide>_<mode>.txt，每步截图。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_pantheon_trials_six.gd -- <outdir> [zh|en] [keys|mouse] [narrow]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large；窄屏：xvfb 屏幕 1280x1000 且第四个参数给 narrow（只用于文件名）
const Formal := preload("res://tests/run/p04_formal.gd")
const PREFIX := "p07_pantheon_trials_six"
const ORDER: Array[String] = ["skill.yield", "sun.carry", "nature.graft", "brute.delay"]
var out := ""
var lang := "zh"
var mode := "keys"
var tier := "medium"
var wide := "wide"
var _f := 0
var _g: Node
var _flow: GameFlow
var _screen: Control
var _panel
var _dir: P07PantheonGroupsWindow = null
var _p: P07TrialPickerWindow = null
var _kept := 0
var _started := false
var _shots := 0
var _fails := 0
var _lines: Array[String] = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	if args.size() > 1: lang = args[1]
	if args.size() > 2: mode = args[2]
	if args.size() > 3: wide = args[3]
	DirAccess.make_dir_recursive_absolute(out)
	GameDirector.fades_allowed = false
	var t := OS.get_environment("PACKSDC_TEXT_SIZE")
	if t != "":
		tier = t
		UiTheme.pinned_text_size = StringName(t)
		UiTheme.set_text_size(StringName(t))


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		root.gui_embed_subwindows = true
		_g = Formal.game(root, PREFIX)
		_flow = _g.flow
		UiText.lang = lang
		_flow.settings.earth_trial = true
		Formal.open_temple(_flow, &"sun")
		for fl in [&"arrival_seen_pantheon", &"guide_commission_story", &"guide_commission_regular"]:
			_flow.meta.set_flag(fl)
		_screen = load("res://ui/game/meta_screen.gd").new()
		_screen.flow = _flow
		_screen.font = UiPalette.cjk_font()
		_screen.screen = GameFlow.Screen.META
		_g.add_child(_screen)
		_screen.open({})
		_screen.show_tab("pantheon")
		_panel = _screen.pantheon_panel()
	_no_coach()
	if _f == 24 and not _started:
		_started = true
		_run()
	return false


func _wait(n := 4) -> void:
	for i in n:
		await process_frame


func _log(s: String) -> void:
	_lines.append(s)
	print(s)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
	_log(("OK   " if ok else "FAIL ") + what)


func shot(n: String) -> void:
	_shots += 1
	var p := "%s/p07_t17_%s_%s_%s_%s_%02d_%s.png" % [out, lang, tier, wide, mode, _shots, n]
	root.get_texture().get_image().save_png(p)


func _key(code: Key) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)
	await _wait(2)


func _at(c: Control) -> Vector2:
	return root.get_final_transform() * (c.get_screen_transform() * (c.size * 0.5))


func _click(c: Control) -> void:
	var at := _at(c)
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	Input.parse_input_event(mv)
	await _wait(1)
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = at
		ev.global_position = at
		ev.pressed = down
		Input.parse_input_event(ev)
		await _wait(1)
	await _wait(2)


func _wheel(c: Control, steps: int, up := false) -> void:
	var at := _at(c)
	for i in steps:
		for down in [true, false]:
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN
			ev.position = at
			ev.global_position = at
			ev.pressed = down
			ev.factor = 1.0
			Input.parse_input_event(ev)
		await _wait(1)
	await _wait(2)


## [param c] 不整个在选单可见区里：像玩家一样在列表上滚轮（在上面就往上，否则往下；最多 6 下）。返回滚了几下
func _wheel_to(c: Control) -> int:
	var box: Control = c.get_parent_control()
	while box != null and not (box is ScrollContainer):
		box = box.get_parent_control()
	if box == null:
		return 0
	for i in 7:
		if box.get_global_rect().encloses(c.get_global_rect()):
			return i
		if i < 6:
			await _wheel(box, 1, c.get_global_rect().position.y < box.get_global_rect().position.y)
	return -1


## 按一个键：keys = 焦点放上去按回车，mouse = 点它
func _press(b: Button) -> void:
	if mode == "mouse":
		var n := await _wheel_to(b)
		if n > 0:
			_log("WHEEL %d 下让「%s」整个露出" % [n, b.text])
		await _click(b)
	else:
		b.grab_focus()
		await _wait(1)
		await _key(KEY_ENTER)


## 达标的一组（程序调用，同测试正例）
func _setup(id: String, w: Window) -> void:
	match id:
		"brute.delay":
			w.call("pick_rhythm", P07TrialBrute.R_SLOW)
		"nature.graft":
			w.call("pick_heal", P07TrialNature.H_FIVE)
		"skill.yield":
			w.call("step_stamina", -2)
	_log("CALL %s 改到达标的一组" % id)


func _run() -> void:
	_dir = _panel.open_play() as P07PantheonGroupsWindow
	await _wait(3)
	_dir.group_key(P07PantheonGroups.ROLES).pressed.emit()
	await _wait(1)
	_dir.scroll().scroll_vertical = int(_dir.scroll().get_v_scroll_bar().max_value / 2)
	_kept = _dir.scroll().scroll_vertical
	_dir.trials_key.grab_focus()
	_log("CALL 开目录、切角色组、滚到中段 %d" % _kept)
	await _wait()
	shot("catalog")
	await _press(_dir.trials_key)
	await _wait()
	_p = _dir.practice as P07TrialPickerWindow
	_check(_p != null and _p.listed.size() == 6, "选单六行 %s" % str(_p.listed if _p != null else []))
	if _p == null:
		_finish()
		return
	shot("picker")
	for i in ORDER.size():
		var id := ORDER[i]
		await _press(_p.row_keys[id] as Button)
		if i == 0:
			_p.scroll.scroll_vertical = int(_p.scroll.get_v_scroll_bar().max_value)
			_log("CALL 选单滚到底 %d" % _p.scroll.scroll_vertical)
		await _wait()
		var at := _p.scroll.scroll_vertical
		shot("row_" + id.split(".")[0])
		await _press(_p.go_keys[id] as Button)
		await _wait()
		var w := _p.child
		_check(w != null and w.visible, "%s 开出原试题窗 %s" % [id, w.title if w != null else "none"])
		if w == null:
			continue
		shot("open_" + id.split(".")[0])
		_setup(id, w)
		await _press(w.get("fight_key") as Button)
		await _wait()
		var met := bool((w.get("result") as Dictionary).get("met", false))
		_check(met, "%s 打一场达标" % id)
		shot("fight_" + id.split(".")[0])
		if mode == "mouse":
			await _click(w.get("back_key") as Button)
		else:
			await _key(KEY_ESCAPE)
		await _wait(5)
		_check(_p.visible and _p.child == null and _p.selected == id and (_p.go_keys[id] as Button).has_focus(), "%s 退回选单原行，焦点在它的「去试试」" % id)
		_check(_p.scroll.scroll_vertical == at, "%s 选单滚动 %d/%d" % [id, _p.scroll.scroll_vertical, at])
		shot("back_" + id.split(".")[0])
	if mode == "mouse":
		await _click(_p.back_key)
	else:
		await _key(KEY_ESCAPE)
	await _wait(5)
	_check(_dir.visible and _dir.practice == null and _dir.group == P07PantheonGroups.ROLES and _dir.scroll().scroll_vertical == _kept and _dir.trials_key.has_focus(),
		"选单返回：目录原组、原滚动 %d/%d，焦点回「想试什么？」" % [_dir.scroll().scroll_vertical, _kept])
	shot("catalog_back")
	_finish()


func _finish() -> void:
	_log("DONE %s %s %s %s fails %d shots %d" % [lang, tier, wide, mode, _fails, _shots])
	var f := FileAccess.open("%s/six_%s_%s_%s_%s.txt" % [out, lang, tier, wide, mode], FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(_lines) + "\n")
		f.close()
	if _dir != null and is_instance_valid(_dir):
		_dir.close_window()
	quit(1 if _fails > 0 else 0)


func _no_coach() -> void:
	if _screen == null:
		return
	for n in _screen.find_children("*", "CoachOverlay", true, false):
		n.free()
