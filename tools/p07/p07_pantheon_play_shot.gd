extends SceneTree
## P07-L1-06 截图（隔离存档 `user://test_p07_pantheon_play_shot_*`，候选开关在本工具里打开，不改设置文件）：
## 营地万神院页（到过万神院、解锁日神、狩猎与日神已发现）→ 1 点狩猎神殿（拜访说明）→ 2 页面上的「免费演练」键 → 3 目录 → 4 大地 →
## 5 回目录（焦点在大地那一行）→ 6 狩猎 → 7 日神 → 8 无信者 → 9 先手与假退 → 10 返回后的万神院页（焦点回入口键）。每一步都从目录点【演练】开，关掉回目录。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_pantheon_play_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Formal := preload("res://tests/run/p04_formal.gd")
const PREFIX := "p07_pantheon_play_shot"
const STEPS := ["visit", "page", "directory", "earth", "back", "hunt", "sun", "faithless", "opener", "closed"]
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _g: Node
var _flow: GameFlow
var _screen: Control
var _panel
var _dir: P07PantheonPlayWindow = null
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
	var p := "%s/p07_play_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		root.gui_embed_subwindows = true
		_g = Formal.game(root, PREFIX)
		_flow = _g.flow
		_flow.settings.earth_trial = true
		_flow.settings.p07_faith_runs = true
		_flow.settings.p07_battle_coins = true
		_flow.settings.p07_encounter = true
		Formal.open_temple(_flow, &"sun")
		_flow.meta.commissions.rep[String(Pantheon.FACTION)] = 30     # A2：25 点那份引导委托接上 = 多一次拜访机会（拍狩猎拜访说明）
		_flow.sync_commissions()
		_flow.meta.hunt_share = {"discovered": true, "prefer": false}     # A2：已发现的两行（狩猎、日神）在万神院页上
		_flow.meta.sun_share = {"discovered": true, "prefer": true}
		UiText.lang = lang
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
		"visit":
			_panel.select(&"hunt")     # A2：点狩猎神殿：「狩猎使用通用选牌，拆解后可试用分标」+【确认拜访】
		"page":
			_panel.select(&"hunt")     # 再点一次取消选中
			var key := _panel.find_child("PlayKey", true, false) as Button
			print("PLAYKEY ", key != null)
			if key != null:
				key.grab_focus()
		"directory":
			_dir = _panel.open_play()
		"earth", "hunt", "sun", "faithless", "opener":
			await _close_practice()
			print("OPEN ", s, " ", _dir.open_practice(StringName(s)) != null)
		"back":
			await _close_practice()
		"closed":
			await _close_practice()
			_dir.close_window()
	for i in 4:
		await process_frame
	shot("%d_%s" % [n, s])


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
