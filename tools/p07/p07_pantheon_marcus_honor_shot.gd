extends SceneTree
## P07-L1-23 A2 截图（隔离存档 `user://p07_pantheon_marcus_honor_shot_*`，候选开关在本工具里打开，不改设置文件）：
## 营地万神院页 → 1 分组目录角色组，焦点在末行「马库斯 · 军功牌放哪一格」→ 2 按【演练】开出换位窗（空包，17）→
## 3 点皮革包中心：17 → 16 → 4 点原位：回 17（写原因）→ 5 换到金阶边角样本 → 6 点左边：K4 新增、K3 保留 →
## 7 换到角落样本 → 8 试出界的格：写原因 → 9 键盘 Esc 关掉：回到军功牌那一行 → 10 开协防：仍从第一面盾 5 → 11 Esc 回协防那一行。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_pantheon_marcus_honor_shot.gd -- <outdir> [zh|en] [narrow]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large；窄屏：xvfb 屏幕 1280x1000 且第三个参数给 narrow（只用于文件名）
const Formal := preload("res://tests/run/p04_formal.gd")
const PREFIX := "p07_pantheon_marcus_honor_shot"
const STEPS := ["roles_last", "honor", "cell:1,2", "cell:3,2", "route:gold_edge", "cell:0,2", "route:corners", "try:8,2", "esc", "guard", "esc2"]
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
	var p := "%s/p07_marcus_honor_%s_%s_%s_%s.png" % [out, lang, tier, wide, n]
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
			var key := _dir.try_key(&"marcus_honor")
			key.grab_focus()
			_dir.scroll().ensure_control_visible(key)
			await process_frame
			_dir.scroll().scroll_vertical = int(_dir.scroll().get_v_scroll_bar().max_value)     # 末行整行看得见
		"honor", "guard":
			_dir.try_key(StringName("marcus_" + s)).pressed.emit()
			print("OPEN ", _dir.practice.get_script().get_global_name() if _dir.practice != null else "none")
			if s == "guard" and _dir.practice != null:
				print("GUARD win ", int(_dir.practice.get("practice").snapshot()["win"]))
		"esc", "esc2":
			var ev := InputEventAction.new()
			ev.action = &"ui_cancel"
			ev.pressed = true
			Input.parse_input_event(ev)
			for i in 3:
				await process_frame
			var row := &"marcus_honor" if s == "esc" else &"marcus_guard"
			print("BACK ", _dir.visible, " ", _dir.group, " ", _dir.try_key(row).has_focus(), " practice ", _dir.practice)
		_:
			var w := _dir.practice
			if w != null:
				var word := s.split(":")
				match word[0]:
					"cell":
						var xy := word[1].split(",")
						var b := (w.get("cell_keys") as Dictionary).get(Vector2i(int(xy[0]), int(xy[1])), null) as Button
						if b != null:
							b.grab_focus()
							b.pressed.emit()
					"route":
						(w.get("route_keys")[word[1]] as Button).pressed.emit()
					"try":
						w.call("act", s)
				print("STEP ", s, " ", w.get("practice").shown())
	for i in 4:
		await process_frame
	shot("%d_%s" % [n, s.replace(":", "_").replace(",", "-")])
	if s == "esc2":
		_dir.close_window()
		quit(0)


func _no_coach() -> void:
	if _screen == null:
		return
	for n in _screen.find_children("*", "CoachOverlay", true, false):
		n.free()
