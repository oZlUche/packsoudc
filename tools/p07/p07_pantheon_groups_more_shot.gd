extends SceneTree
## P07-L1-13 A2 截图（隔离存档 `user://p07_pantheon_groups_more_shot_*`，候选开关在本工具里打开，不改设置文件）：
## 营地万神院页 → 1 分组目录神明组，焦点在末行让手（滚到底）→ 2 开压怒并打一场 → 3 关掉：回到神明组压怒那一行 →
## 4 点「无信角色」，焦点在末行拾荒者（滚到底）→ 5 开占星师改星 → 6 关掉：回到角色组占星师那一行 →
## 7 从角色组直接按让手（跨组）：先停到神明组再开，打一场 → 8 关掉：回到神明组让手那一行。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_pantheon_groups_more_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Formal := preload("res://tests/run/p04_formal.gd")
const PREFIX := "p07_pantheon_groups_more_shot"
const STEPS := ["gods_last", "brute", "back_brute", "roles_last", "star", "back_star", "skill", "back_skill"]
var out := ""
var lang := "zh"
var tier := "medium"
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
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	GameDirector.fades_allowed = false
	var t := OS.get_environment("PACKSDC_TEXT_SIZE")
	if t != "":
		tier = t
		UiTheme.pinned_text_size = StringName(t)
		UiTheme.set_text_size(StringName(t))


func shot(n: String) -> void:
	var p := "%s/p07_groups_more_%s_%s_%s.png" % [out, lang, tier, n]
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
	if _f < 20 or _f % 12 != 0:
		return false
	if _step >= STEPS.size():
		print("DONE ", lang, " ", tier)
		return true
	var s: String = STEPS[_step]
	_step += 1
	_do(s, _step)
	return false


func _do(s: String, n: int) -> void:
	match s:
		"gods_last":
			_dir = _panel.open_play() as P07PantheonGroupsWindow
			await _to_last()
		"brute":
			var w := _dir.open_practice(&"brute")
			w.call("fight")
		"back_brute", "back_star", "back_skill":
			await _close_practice()
			var want := StringName(s.substr(5))
			print("BACK ", want, " ", _dir.group, " ", _dir.try_key(want).has_focus())
		"roles_last":
			_dir.group_key(P07PantheonGroups.ROLES).pressed.emit()
			await _to_last()
		"star":
			_dir.try_key(&"star").pressed.emit()
		"skill":
			_dir.try_key(&"skill").pressed.emit()     # 角色组看着时直接按到神明组的那一行
			print("SKILL group ", _dir.group)
			if _dir.practice != null:
				_dir.practice.call("fight")
	for i in 4:
		await process_frame
	shot("%d_%s" % [n, s])
	if s == "back_skill":
		_dir.close_window()
		quit(0)


## 当前组末行拿焦点、滚到看得见
func _to_last() -> void:
	for i in 3:
		await process_frame
	var s := _dir.shown()
	var key := _dir.try_key(s[s.size() - 1])
	key.grab_focus()
	_dir.scroll().ensure_control_visible(key)
	await process_frame
	var r := key.get_global_rect()
	var view := _dir.scroll().get_global_rect()
	print("LAST ", s[s.size() - 1], " visible ", view.encloses(r), " ", r, " in ", view)


func _close_practice() -> void:
	var w := _dir.practice
	if w == null:
		return
	w.call("close_window")
	await process_frame
	await process_frame


func _no_coach() -> void:
	if _screen == null:
		return
	for n in _screen.find_children("*", "CoachOverlay", true, false):
		n.free()
