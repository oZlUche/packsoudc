extends SceneTree
## v10.62 真窗口：主菜单出来后马上（第 DELAY 帧）用真鼠标点 TARGET（new / continue / settings），
## 看后面 600 帧里有没有换屏、卡住、报错；记下点的那一刻后台预读做完没有。参数 <outdir>
var out := ""
var _game: Node
var _f := 0
var _menu_f := -1
var _clicked_f := -1
var _clicked_ms := 0
var _last_screen := -1
var _target := ""
var _done := false
var _prev_ms := 0
var _max_gap := 0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	_target = OS.get_environment("TARGET")
	if OS.get_environment("COLD") != "": GameDirector.preloads_allowed = false; _target += "_cold"
	_game = (load("res://ui/game/game.tscn") as PackedScene).instantiate()
	root.add_child(_game)
	current_scene = _game


func L(s: String) -> void:
	print("QC1146 [%s] f%d %s" % [_target, _f, s])


func shot(n: String) -> void:
	var img := root.get_texture().get_image()
	if img != null and out != "": img.save_png("%s/qc1146_%s_%s.png" % [out, _target, n])


func _click(b: Control) -> void:
	var p: Vector2 = root.get_final_transform() * (b.global_position + b.size * 0.5)
	for pressed in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = pressed; e.position = p; e.global_position = p
		root.push_input(e)


func _process(_d: float) -> bool:
	_f += 1
	var now := Time.get_ticks_msec()
	if _clicked_f > 0 and _f <= _clicked_f + 240: _max_gap = maxi(_max_gap, now - _prev_ms)
	_prev_ms = now
	var flow: GameFlow = _game.flow
	if flow == null: return false
	if flow.screen != _last_screen:
		L("屏 %s（%d ms）" % [GameFlow.Screen.keys()[flow.screen], Time.get_ticks_msec()])
		_last_screen = flow.screen
	if _menu_f < 0 and flow.screen == GameFlow.Screen.MAIN_MENU:
		var m: Node = _game.base()
		if m != null and m.has_method("lines") and not m.lines().is_empty():
			_menu_f = _f
			L("主菜单出来了；键：%s" % str(m.lines().map(func(b): return (b as Button).text + ("（灰）" if (b as Button).disabled else ""))))
	var delay := int(OS.get_environment("DELAY")) if OS.get_environment("DELAY") != "" else 3
	if _menu_f > 0 and _clicked_f < 0 and _f >= _menu_f + delay:
		var m: Node = _game.base()
		var want: Array = {"new": ["新的游戏", "New Game"], "continue": ["继续", "Continue"], "settings": ["设置", "Settings"]}[_target.trim_suffix("_cold")]
		for b in m.lines():
			if (b as Button).text in want:
				L("点「%s」（主菜单出来后第 %d 帧；后台预读还在做：%s）" % [(b as Button).text, delay, str(_game.preloading())])
				_click(b); _clicked_f = _f; _clicked_ms = Time.get_ticks_msec()
		if _clicked_f < 0: L("没找到要点的键"); quit(1); return true
		return false
	if _clicked_f > 0:
		if _f == _clicked_f + 2: shot("a_right_after")
		if _f == _clicked_f + 240:
			L("点了 240 帧后：屏 %s；预读还在做 %s；从点击到现在 %d ms；最长一帧 %d ms" % [GameFlow.Screen.keys()[flow.screen], str(_game.preloading()), Time.get_ticks_msec() - _clicked_ms, _max_gap])
			shot("b_after_240")
		if _f >= _clicked_f + 600:
			L("完；最后的屏 %s" % GameFlow.Screen.keys()[flow.screen])
			shot("c_end"); quit(0); return true
	if _f > 3000: L("超时"); quit(1); return true
	return false
