extends SceneTree
## P07-L1-23 截图（隔离存档 `user://p07_pantheon_marcus_shot_*`，候选开关在本工具里打开，不改设置文件）：
## 营地万神院页 → 1 分组目录角色组，焦点在末行「马库斯 · 多一面盾能多挡多少」→ 2 按【演练】开出协防窗（一面一面加圆盾，5）→
## 3/4/5 依次放三面圆盾 7 → 9 → 11 → 6 切到别人（同盘原规则 5）→ 7 切回马库斯 11 → 8 撤一面 9 → 9 键盘 Esc 关掉：回到角色组那一行。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_pantheon_marcus_shot.gd -- <outdir> [zh|en] [narrow]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large；窄屏：xvfb 屏幕 1280x1000 且第三个参数给 narrow（只用于文件名）
const Formal := preload("res://tests/run/p04_formal.gd")
const PREFIX := "p07_pantheon_marcus_shot"
const STEPS := ["roles_last", "guard", "put:2:3,1", "put:3:1,3", "put:4:3,3", "ch:andreus", "ch:marcus", "take:4", "esc"]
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
var _step := 0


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
	var p := "%s/p07_marcus_%s_%s_%s_%s.png" % [out, lang, tier, wide, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		root.gui_embed_subwindows = true
		_g = Formal.game(root, PREFIX)
		_flow = _g.flow
		UiText.lang = lang
		_flow.settings.earth_trial = true
		_flow.settings.p07_faith_runs = true
		_flow.settings.p07_battle_coins = true
		_flow.settings.p07_encounter = true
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


func _do(s: String, n: int) -> void:
	match s:
		"roles_last":
			_dir = _panel.open_play() as P07PantheonGroupsWindow
			for i in 3:
				await process_frame
			_dir.group_key(P07PantheonGroups.ROLES).pressed.emit()
			await process_frame
			var key := _dir.try_key(&"marcus_guard")
			key.grab_focus()
			_dir.scroll().ensure_control_visible(key)
			await process_frame
			_dir.scroll().scroll_vertical = int(_dir.scroll().get_v_scroll_bar().max_value)     # 末行整行看得见
		"guard":
			_dir.try_key(&"marcus_guard").pressed.emit()
			print("OPEN ", _dir.practice.get_script().get_global_name() if _dir.practice != null else "none")
		"esc":
			var ev := InputEventAction.new()
			ev.action = &"ui_cancel"
			ev.pressed = true
			Input.parse_input_event(ev)
			for i in 3:
				await process_frame
			print("BACK ", _dir.visible, " ", _dir.group, " ", _dir.try_key(&"marcus_guard").has_focus(), " practice ", _dir.practice)
		_:
			var w := _dir.practice
			if w != null:
				var keys: Dictionary = w.get("act_keys")
				var b := keys.get(s, null) as Button
				if b != null:
					b.pressed.emit()
				print("STEP ", s, " win ", int(w.get("practice").snapshot()["win"]))
	for i in 4:
		await process_frame
	shot("%d_%s" % [n, s.replace(":", "_").replace(",", "-")])
	if s == "esc":
		_dir.close_window()
		quit(0)


func _no_coach() -> void:
	if _screen == null:
		return
	for n in _screen.find_children("*", "CoachOverlay", true, false):
		n.free()
