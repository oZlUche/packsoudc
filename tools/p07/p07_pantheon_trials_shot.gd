extends SceneTree
## P07-T07 截图（隔离存档 `user://p07_pantheon_trials_shot_*`，候选开关在本工具里打开，不改设置文件）：
## 营地万神院页 → 1 分组目录看「无信角色」组、滚到中段，焦点在「想试什么？」→ 2 开目标选单 → 3 选中狩猎（只展开）→
## 4 大地「去试试」：「大地 · 双盾试摆」「返回目标选单」→ 5 挪一面盾 → 6 键盘 Esc：回选单大地那一行 →
## 7 狩猎「去试试」→ 8 换第二目标、打一场对照 → 9 返回：回选单狩猎那一行 → 10 选单 Esc：目录回原组、原滚动，焦点回「想试什么？」。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_pantheon_trials_shot.gd -- <outdir> [zh|en] [narrow]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large；窄屏：xvfb 屏幕 1280x1000 且第三个参数给 narrow（只用于文件名）
const Formal := preload("res://tests/run/p04_formal.gd")
const PREFIX := "p07_pantheon_trials_shot"
const STEPS := ["catalog", "picker", "pick_hunt", "earth", "move", "esc_earth", "hunt", "fight", "back_hunt", "esc_picker"]
var out := ""
var lang := "zh"
var tier := "medium"
var wide := "wide"
var _f := 0
var _g: Node
var _flow: GameFlow
var _screen: Control
var _panel
var _dir: P07PantheonGroupsWindow = null
var _p: P07TrialPickerWindow = null
var _step := 0
var _kept := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	if args.size() > 1: lang = args[1]
	if args.size() > 2: wide = args[2]
	DirAccess.make_dir_recursive_absolute(out)
	GameDirector.fades_allowed = false
	var t := OS.get_environment("PACKSDC_TEXT_SIZE")
	if t != "":
		tier = t
		UiTheme.pinned_text_size = StringName(t)
		UiTheme.set_text_size(StringName(t))


func shot(n: String) -> void:
	var p := "%s/p07_t07_%s_%s_%s_%s.png" % [out, lang, tier, wide, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		root.gui_embed_subwindows = true
		_g = Formal.game(root, PREFIX)
		_flow = _g.flow
		UiText.lang = lang
		_flow.settings.p07_faith_runs = true
		Formal.open_temple(_flow, &"sun")     # 万神院页要先开（同 L1-13 截图）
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
	if _f < 20 or _f % 12 != 0:
		return false
	if _step >= STEPS.size():
		print("DONE ", lang, " ", tier, " ", wide)
		return true
	var s: String = STEPS[_step]
	_step += 1
	_do(s, _step)
	return false


func _esc() -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.pressed = true
	Input.parse_input_event(ev)
	var up := InputEventKey.new()
	up.keycode = KEY_ESCAPE
	up.pressed = false
	Input.parse_input_event(up)


func _do(s: String, n: int) -> void:
	match s:
		"catalog":
			_dir = _panel.open_play() as P07PantheonGroupsWindow
			for i in 3:
				await process_frame
			_dir.group_key(P07PantheonGroups.ROLES).pressed.emit()
			await process_frame
			_dir.scroll().scroll_vertical = int(_dir.scroll().get_v_scroll_bar().max_value / 2)
			_kept = _dir.scroll().scroll_vertical
			_dir.trials_key.grab_focus()
			print("CATALOG group ", _dir.group, " scroll ", _kept)
		"picker":
			_dir.trials_key.pressed.emit()
			_p = _dir.practice as P07TrialPickerWindow
			print("PICKER ", _p.listed if _p != null else [])
		"pick_hunt":
			(_p.row_keys[P07PantheonTrials.HUNT] as Button).pressed.emit()
		"earth":
			(_p.go_keys[P07PantheonTrials.EARTH] as Button).pressed.emit()
			print("EARTH ", _p.child.title if _p.child != null else "none")
		"move":
			var w := _p.child as P07EarthDemoWindow
			if w != null:
				var a := P07EarthDemo.guard_uid(w.current())
				w._begin(a, Vector2i.ZERO, [] as Array[int])
				var cell := w.grid.global_position + (Vector2(1, 2) + Vector2(0.5, 0.5)) * w.grid.cell_px
				w._hover(cell)
				w._drop(cell)
		"esc_earth":
			_esc()
			for i in 3:
				await process_frame
			print("BACK_EARTH picker ", _p.visible, " child ", _p.child, " selected ", _p.selected)
		"hunt":
			(_p.go_keys[P07PantheonTrials.HUNT] as Button).pressed.emit()
			print("HUNT ", _p.child.title if _p.child != null else "none")
		"fight":
			var h := _p.child as P07TrialHuntWindow
			if h != null:
				var second: StringName = h.targets().filter(func(m: StringName) -> bool: return m != h.primary)[0]
				h.pick_secondary(second)
				h.fight()
		"back_hunt":
			var h := _p.child as P07TrialHuntWindow
			if h != null:
				h.back_key.pressed.emit()
			for i in 3:
				await process_frame
			print("BACK_HUNT picker ", _p.visible, " selected ", _p.selected)
		"esc_picker":
			_p.grab_focus()
			_esc()
			for i in 4:
				await process_frame
			print("BACK ", _dir.visible, " ", _dir.group, " scroll ", _dir.scroll().scroll_vertical, "/", _kept, " focus ", _dir.trials_key.has_focus())
	for i in 4:
		await process_frame
	shot("%02d_%s" % [n, s])
	if s == "esc_picker":
		_dir.close_window()
		quit(0)


func _no_coach() -> void:
	if _screen == null:
		return
	for n in _screen.find_children("*", "CoachOverlay", true, false):
		n.free()
