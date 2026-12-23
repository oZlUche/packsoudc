extends SceneTree
## P07-T07 A2 键盘、鼠标各走一轮（真实输入事件，逐帧跑；隔离存档 `user://p07_pantheon_trials_rounds_*`，候选开关只在本工具里打开）：
## keys：目录中段 → Tab 到「想试什么？」→ 回车开选单 → 回车展开大地、Tab、回车去试试 → Esc 回选单 → Tab 到狩猎、回车、Tab、回车 →
##       Tab 到「打一场对照」回车 → Esc 回选单 → Esc 回目录；
## mouse：点组键「无信角色」、滚轮滚到中段 → 点「想试什么？」→ 点狩猎行、点去试试 → 点第二目标、点「打一场对照」→ 点返回 →
##       点大地行、点去试试 → 点「返回目标选单」→ 点选单【返回】。
## 每步记滚动前后值、选单的可见区、目录末行是否在可见区内、固定【返回】的位置，写到 <outdir>/rounds_<lang>_<tier>_<wide>_<mode>.txt，
## 关键步截图。只有开目录（L1-06 的入口）与把目录滚到末行核可见区用程序调用，单列在记录里。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_pantheon_trials_rounds.gd -- <outdir> [zh|en] [keys|mouse] [narrow]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Formal := preload("res://tests/run/p04_formal.gd")
const PREFIX := "p07_pantheon_trials_rounds"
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
var _lines: Array[String] = []
var _fails := 0
var _started := false
var _shots := 0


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
		_g = Formal.game(root, PREFIX + "_" + mode)
		_flow = _g.flow
		UiText.lang = lang
		_flow.settings.p07_faith_runs = true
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
	if _screen != null:
		for n in _screen.find_children("*", "CoachOverlay", true, false):
			n.free()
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
	var p := "%s/p07_t07_a2_%s_%s_%s_%s_%02d_%s.png" % [out, lang, tier, wide, mode, _shots, n]
	root.get_texture().get_image().save_png(p)


func _key(code: Key, shift := false) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.shift_pressed = shift
		ev.pressed = down
		Input.parse_input_event(ev)
	await _wait(2)


## 控件中心在游戏窗口像素里的位置（内嵌窗的偏移 + 画面拉伸）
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


## Tab 往前走到 [param target] 拿到焦点（最多 [param most] 下）。返回按了几下（-1 = 没走到）
func _tab_to(target: Control, most := 40) -> int:
	for i in most:
		if target.has_focus():
			return i
		await _key(KEY_TAB)
	return most if target.has_focus() else -1


## 选单的可见区：滚动值、各行在不在可见区、【返回】的位置
func _picker_area() -> String:
	if _p == null:
		return "-"
	var view := _p.scroll.get_global_rect()
	var rows := []
	for id in _p.listed:
		var r := ((_p.row_keys[id] as Control).get_parent() as Control).get_global_rect()
		rows.append("%s:%s" % [id, "in" if view.encloses(r) else ("part" if view.intersects(r) else "out")])
	return "scroll=%d view=%s rows=%s back=%s" % [_p.scroll.scroll_vertical, view, rows, _p.back_key.get_global_rect().position]


func _catalog_area() -> String:
	var sc := _dir.scroll()
	return "group=%s scroll=%d/%d view_h=%d back=%s focus=%s" % [_dir.group, sc.scroll_vertical, int(sc.get_v_scroll_bar().max_value - sc.get_v_scroll_bar().page), int(sc.size.y), _dir.back_key.get_global_rect().position, _focus_name()]


func _focus_name() -> String:
	var f := root.gui_get_focus_owner()
	for w in [_p, _dir]:
		if w != null and is_instance_valid(w) and w.visible:
			f = w.gui_get_focus_owner()
			break
	return String(f.name) + " " + (f.text if f is Button else "") if f != null else "none"


func _run() -> void:
	_log("P07-T07 A2 %s 一轮 · %s %s %s" % [mode, lang, tier, wide])
	_log("程序调用（单列）：开目录 open_play（L1-06 入口）；核末行时把目录滚到底")
	_dir = _panel.open_play() as P07PantheonGroupsWindow
	await _wait(4)
	if _dir == null or _dir.trials_key == null:
		_check(false, "开出目录与「想试什么？」")
		_finish()
		return
	var back_at := _dir.back_key.get_global_rect().position
	var sc := _dir.scroll()
	if mode == "mouse":
		await _click(_dir.group_key(P07PantheonGroups.ROLES))
		_check(_dir.group == P07PantheonGroups.ROLES, "鼠标点组键：换到无信角色组")
		await _wheel(sc, 2)
		_check(sc.scroll_vertical > 0, "鼠标滚轮：目录往下滚到 %d" % sc.scroll_vertical)
	else:
		var g := await _tab_to(_dir.group_key(P07PantheonGroups.ROLES))
		await _key(KEY_ENTER)
		_check(g >= 0 and _dir.group == P07PantheonGroups.ROLES, "Tab %d 下到组键、回车：换到无信角色组" % g)
		sc.scroll_vertical = int((sc.get_v_scroll_bar().max_value - sc.get_v_scroll_bar().page) / 2)     # 程序调用（单列）：键盘没有滚动键位，滚到中段
		await _wait(2)
	_log("目录（开选单前）：" + _catalog_area())
	shot("catalog")
	var before := sc.scroll_vertical
	if mode == "mouse":
		await _click(_dir.trials_key)
	else:
		var n := await _tab_to(_dir.trials_key)
		_check(n >= 0, "Tab %d 下走到「想试什么？」" % n)
		before = sc.scroll_vertical
		await _key(KEY_ENTER)
	_p = _dir.practice as P07TrialPickerWindow
	_check(_p != null and not _dir.visible, "开出目标选单，目录让开")
	if _p == null:
		_finish()
		return
	await _wait(3)
	_log("选单：" + _picker_area() + " focus=" + _focus_name())
	shot("picker")
	if mode == "mouse":
		await _mouse_round()
	else:
		await _keys_round()
	await _wait(4)
	_check(_dir.visible and _dir.practice == null, "回到目录")
	_check(_dir.group == P07PantheonGroups.ROLES, "目录原组（无信角色）")
	_check(sc.scroll_vertical == before, "目录原滚动 %d → %d" % [before, sc.scroll_vertical])
	_check(_dir.trials_key.has_focus(), "焦点回「想试什么？」")
	_log("目录（回来后）：" + _catalog_area())
	shot("back")
	sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)     # 程序调用（单列）：滚到底核末行与固定【返回】
	await _wait(3)
	var keys := _dir.shown()
	var last := _dir.row(keys[keys.size() - 1]) if not keys.is_empty() else null
	_check(last != null and sc.get_global_rect().encloses(last.get_global_rect()), "目录滚到底：末行整行在可见区")
	_check(_dir.back_key.get_global_rect().position == back_at, "固定【返回】位置不随滚动变 %s" % back_at)
	_log("目录（滚到底）：" + _catalog_area())
	_finish()


func _keys_round() -> void:
	var earth := P07PantheonTrials.EARTH
	var hunt := P07PantheonTrials.HUNT
	_check((_p.row_keys[earth] as Button).has_focus(), "焦点在第一行大地")
	await _key(KEY_ENTER)
	_check(_p.selected == earth and _p.child == null, "回车：大地展开，不开窗")
	var n := await _tab_to(_p.go_keys[earth])
	await _key(KEY_ENTER)
	var e := _p.child as P07EarthDemoWindow
	_check(n >= 0 and e != null and e.title == P07PantheonTrials.tx("earth_tag"), "Tab %d 下到去试试、回车：开出「大地 · 双盾试摆」" % n)
	await _wait(3)
	shot("earth")
	await _key(KEY_ESCAPE)
	await _wait(3)
	_check(_p.visible and _p.child == null and _p.selected == earth and (_p.go_keys[earth] as Button).has_focus(), "Esc：回选单大地那一行，焦点在它的去试试")
	_log("选单（大地回来）：" + _picker_area())
	n = await _tab_to(_p.row_keys[hunt])
	await _key(KEY_ENTER)
	_check(n >= 0 and _p.selected == hunt, "Tab %d 下到狩猎、回车：展开狩猎" % n)
	n = await _tab_to(_p.go_keys[hunt])
	await _key(KEY_ENTER)
	var h := _p.child as P07TrialHuntWindow
	_check(n >= 0 and h != null, "Tab %d 下到去试试、回车：开出狩猎试题" % n)
	if h != null:
		await _wait(3)
		var m := await _tab_to(h.fight_key, 60)
		await _key(KEY_ENTER)
		_check(m >= 0 and not h.result.is_empty(), "Tab %d 下到「打一场对照」、回车：打出对照" % m)
		shot("hunt")
		await _key(KEY_ESCAPE)
		await _wait(3)
	_check(_p.visible and _p.child == null and _p.selected == hunt and (_p.go_keys[hunt] as Button).has_focus(), "Esc：回选单狩猎那一行，焦点在它的去试试")
	_log("选单（狩猎回来）：" + _picker_area())
	shot("picker_back")
	await _key(KEY_ESCAPE)
	await _wait(3)


func _mouse_round() -> void:
	var earth := P07PantheonTrials.EARTH
	var hunt := P07PantheonTrials.HUNT
	await _click(_p.row_keys[hunt])
	_check(_p.selected == hunt and _p.child == null, "点狩猎行：展开，不开窗")
	await _wait(3)
	_log("选单（展开狩猎）：" + _picker_area())
	var n := await _wheel_to(_p.go_keys[hunt])
	_check(n >= 0, "「去试试」在可见区（滚轮 %d 下）" % n)
	await _click(_p.go_keys[hunt])
	var h := _p.child as P07TrialHuntWindow
	_check(h != null, "点去试试：开出狩猎试题")
	if h != null:
		await _wait(3)
		var second: StringName = h.targets().filter(func(x: StringName) -> bool: return x != h.primary)[0]
		var w2 := await _wheel_to(h.second_keys[second])
		_check(w2 >= 0, "狩猎试题：第二目标键在可见区（滚轮 %d 下）" % w2)
		await _click(h.second_keys[second])
		_check(h.secondary == second, "点第二目标：%s" % second)
		await _wheel_to(h.fight_key)
		await _click(h.fight_key)
		_check(not h.result.is_empty() and h.result == P07TrialHunt.attempt(h.sample, h.primary, second, h.length), "点「打一场对照」：结果就是原计算")
		shot("hunt")
		await _click(h.back_key)
	await _wait(3)
	_check(_p.visible and _p.child == null and _p.selected == hunt, "点返回：回选单狩猎那一行")
	await _wheel_to(_p.row_keys[earth])
	await _click(_p.row_keys[earth])
	await _wait(3)
	n = await _wheel_to(_p.go_keys[earth])
	_check(n >= 0, "大地「去试试」在可见区（滚轮 %d 下）" % n)
	await _click(_p.go_keys[earth])
	var e := _p.child as P07EarthDemoWindow
	_check(e != null and e.title == P07PantheonTrials.tx("earth_tag"), "点大地行、点去试试：开出「大地 · 双盾试摆」")
	if e != null:
		await _wait(3)
		shot("earth")
		var back: Button = null
		for c in e.controls.get_children():
			if c is Button and (c as Button).text == P07PantheonTrials.tx("back_picker"):
				back = c
		_check(back != null, "有「返回目标选单」")
		if back != null:
			await _click(back)
	await _wait(3)
	_check(_p.visible and _p.child == null and _p.selected == earth, "点「返回目标选单」：回选单大地那一行")
	_log("选单（大地回来）：" + _picker_area())
	shot("picker_back")
	await _click(_p.back_key)
	await _wait(3)


func _finish() -> void:
	_log("RESULT %s fails=%d" % [mode, _fails])
	var f := FileAccess.open("%s/rounds_%s_%s_%s_%s.txt" % [out, lang, tier, wide, mode], FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(_lines) + "\n")
		f.close()
	if _dir != null and is_instance_valid(_dir):
		_dir.close_window()
	quit(0 if _fails == 0 else 1)
