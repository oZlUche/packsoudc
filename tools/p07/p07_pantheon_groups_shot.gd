extends SceneTree
## P07-L1-13 截图（隔离存档 `user://p07_pantheon_groups_shot_*`，候选开关在本工具里打开，不改设置文件）：
## 营地万神院页 → 1 分组目录（神明组，焦点在第一项）→ 2 点「无信角色」→ 3 开先手与假退演练 → 4 关掉：回到无信角色组、焦点在那一行 →
## 5 点「神明」、开狩猎 → 6 关掉：回到神明组狩猎那一行 → 7 开日神时日神定义没了（构造），关掉：那一行拿掉、焦点给同组最近的一项（A2 起是压怒）。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_pantheon_groups_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Formal := preload("res://tests/run/p04_formal.gd")
const PREFIX := "p07_pantheon_groups_shot"
const STEPS := ["groups", "roles", "opener", "back", "hunt", "back2", "gone"]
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


## 整个画面（主窗口 + 开着的子窗口：无头 GL 下子窗口嵌在主窗口里）
func shot(n: String) -> void:
	var p := "%s/p07_groups_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		root.gui_embed_subwindows = true
		_g = Formal.game(root, PREFIX)
		_flow = _g.flow
		UiText.lang = lang     # 游戏建好以后再切（建的时候按设置文件设回默认语言）
		_flow.settings.earth_trial = true
		_flow.settings.p07_faith_runs = true
		_flow.settings.p07_battle_coins = true
		_flow.settings.p07_encounter = true
		Formal.open_temple(_flow, &"sun")
		for fl in [&"arrival_seen_pantheon", &"guide_commission_story", &"guide_commission_regular"]:     # 到来公告、首次提示条不挡截图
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
		"groups":
			_dir = _panel.open_play() as P07PantheonGroupsWindow
			print("GROUPS ", _dir.group_ids() if _dir != null else [])
		"roles":
			_dir.group_key(P07PantheonGroups.ROLES).pressed.emit()
		"opener":
			_dir.try_key(&"opener").pressed.emit()
		"back", "back2":
			await _close_practice()
			print("BACK ", _dir.group, " ", _dir.try_key(&"opener" if s == "back" else &"hunt").has_focus())
		"hunt":
			_dir.group_key(P07PantheonGroups.GODS).pressed.emit()
			_dir.try_key(&"hunt").pressed.emit()
		"gone":
			_dir.try_key(&"sun").pressed.emit()
			_flow.faith_defs.erase(&"sun")     # 构造：演练开着时日神定义没了
			await _close_practice()
			var owner := _dir.gui_get_focus_owner()
			print("GONE ", _dir.shown(), " ", String(owner.get_parent().get_parent().get_parent().name) if owner != null else "")
	for i in 4:
		await process_frame
	shot("%d_%s" % [n, s])
	if s == "gone":
		_dir.close_window()
		quit(0)


func _close_practice() -> void:
	var w := _dir.practice
	if w == null:
		return
	if w.has_method("close_window"):
		w.call("close_window")
	else:
		w.call("_close")
	await process_frame
	await process_frame


## 营地教程与提示条不挡截图：开着就收
func _no_coach() -> void:
	if _screen == null:
		return
	for n in _screen.find_children("*", "CoachOverlay", true, false):
		n.free()
