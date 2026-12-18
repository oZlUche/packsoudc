extends SceneTree
## MOD-29 真实窗口（隔离存档 `user://mod_29_focus_shot_*`，候选开关在本工具里开，不改设置文件）：营地万神院页同一宿主上开分组目录
## （Mod18 开关只在内存）→ 1 鼠标点组键「无信角色」、键盘焦点在协防 → 2 键盘确认开协防窗 → 3 Esc 回目录（第 1 轮）→
## 4 再确认、Esc（同组第 2 轮）→ 5 鼠标点协防开窗，演练中关掉协防，Esc 退出：那一行拿掉、焦点给军功牌 →
## 6 重新打开协防；军功牌入口给不出窗，鼠标点军功牌：不开、目录回来 → 7 入口恢复，鼠标点军功牌开窗、Esc：协防按原位置补回。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/mod_29_focus_shot.gd -- <outdir> [zh|en] [wide|narrow]
## 窄窗：xvfb 屏幕 1280x1000 并给 narrow（只用于文件名）。逐步打印 OK / BAD，全 OK 退出 0
const Formal := preload("res://tests/run/p04_formal.gd")
const K := preload("res://core/run/mod_18/mod18_practice_keys.gd")
const PREFIX := "mod_29_focus_shot"
const GUARD := &"marcus_guard"
const HONOR := &"marcus_honor"
var out := ""
var lang := "zh"
var wide := "wide"
var _f := 0
var _g: Node
var _flow: GameFlow
var _screen: Control
var _panel
var _dir: P07PantheonGroupsWindow = null
var _fail_honor := false
var _bad := 0
var _step := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	if args.size() > 1: lang = args[1]
	if args.size() > 2: wide = args[2]
	DirAccess.make_dir_recursive_absolute(out)
	GameDirector.fades_allowed = false


func shot(n: String) -> void:
	var p := "%s/mod29_%s_%s_%s.png" % [out, lang, wide, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func check(ok: bool, what: String) -> void:
	print(("OK  " if ok else "BAD ") + what)
	if not ok:
		_bad += 1


func _opener(host: Node, id: StringName) -> Window:
	if _fail_honor and id == HONOR:
		return null
	return P07PantheonMarcusOpen.open(host, id)


func click(c: Control) -> void:
	var pos: Vector2 = root.get_final_transform() * (c.get_screen_transform() * (c.size / 2.0))
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = pos
		e.global_position = pos
		Input.parse_input_event(e)


func key(action: StringName) -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)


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
	if _screen != null:
		for n in _screen.find_children("*", "CoachOverlay", true, false):
			n.free()
	if _f < 20 or _f % 15 != 0:
		return false
	_step += 1
	_do(_step)
	return false


func _focus(id: StringName) -> bool:
	var k := _dir.try_key(id)
	return k != null and k.has_focus()


func _do(n: int) -> void:
	match n:
		1:
			_dir = P07PantheonGroupsWindow.open_groups(_panel, _flow, {}, {}, _opener)
			for i in 3:
				await process_frame
			click(_dir.group_key(P07PantheonGroups.ROLES))
			await process_frame
			_dir.try_key(GUARD).grab_focus()
			_dir.scroll().ensure_control_visible(_dir.try_key(GUARD))
			await process_frame
			check(_dir.group == P07PantheonGroups.ROLES, "鼠标点组键：到无信角色组")
		2:
			key(&"ui_accept")
			for i in 3:
				await process_frame
			check(_dir.practice_id == GUARD and not _dir.visible, "键盘确认：开出协防窗，目录让开")
		3, 4:
			if n == 4:
				key(&"ui_accept")
				for i in 3:
					await process_frame
				check(_dir.practice_id == GUARD, "第 2 轮：再开协防")
			key(&"ui_cancel")
			for i in 3:
				await process_frame
			check(_dir.visible and _dir.practice == null and _focus(GUARD) and _dir.host18.open_id == &"", "第 %d 轮 Esc：回目录，焦点回协防" % (n - 2))
		5:
			click(_dir.try_key(GUARD))
			for i in 3:
				await process_frame
			check(_dir.practice_id == GUARD, "鼠标点协防：开窗")
			_dir.practice_dev[K.GUARD_KEY] = false
			key(&"ui_cancel")
			for i in 3:
				await process_frame
			check(not _dir.ids().has(GUARD) and _focus(HONOR), "演练中关掉协防、Esc 退出：那一行拿掉，焦点给军功牌")
		6:
			_dir.practice_dev.erase(K.GUARD_KEY)
			_fail_honor = true
			click(_dir.try_key(HONOR))
			for i in 3:
				await process_frame
			check(_dir.visible and _dir.practice == null, "军功牌入口失效：鼠标点了不开，目录回来")
		7:
			_fail_honor = false
			click(_dir.try_key(HONOR))
			for i in 3:
				await process_frame
			check(_dir.practice_id == HONOR, "入口恢复：鼠标点军功牌开窗")
			key(&"ui_cancel")
			for i in 3:
				await process_frame
			check(_dir.ids().has(GUARD) and _dir.ids().find(GUARD) + 1 == _dir.ids().find(HONOR) and _focus(HONOR) and _dir.practice == null,
				"Esc 回目录：协防按原位置补回，焦点回军功牌，没有自动开窗")
	for i in 3:
		await process_frame
	shot("%d" % n)
	if n == 7:
		_dir.close_window()
		print("DONE bad=", _bad)
		quit(0 if _bad == 0 else 1)
