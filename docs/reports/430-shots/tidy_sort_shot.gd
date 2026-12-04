extends SceneTree
## 430：仓库整理三种排法截图。参数 <outdir>
## 新档拒教程 → 测试辅助往仓库放 30 件随机道具 → 基地仓库页截图（默认按类型）→ 点「大小」「稀有度」各截一张 → 开局屏第二页截一张
const TAG := "TS430"
var out := ""
var _game: Node
var _flow: GameFlow
var _f := 0
var _st := 0
var _wait := 0
var _shots := 0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameDirector.fades_allowed = false
	_game = (load("res://ui/game/game.tscn") as PackedScene).instantiate()
	root.add_child(_game)
	current_scene = _game


func L(s: String) -> void:
	print(TAG + " " + s)


func shot(n: String) -> void:
	_shots += 1
	var img := root.get_texture().get_image()
	if img != null and out != "": img.save_png("%s/%s_%02d_%s.png" % [out, TAG.to_lower(), _shots, n])


func _named(nm: String) -> Control:
	for n in root.find_children(nm, "Control", true, false):
		if (n as Control).is_visible_in_tree(): return n
	return null


func _press(nm: String) -> void:
	var b := _named(nm) as Button
	if b == null: L("（%s 不在）" % nm); return
	L("%s 在 %s" % [nm, str(b.get_global_rect())])
	b.pressed.emit()


func _boot() -> bool:
	match _st:
		0:
			if _f < 60: return false
			_flow.start_new_game(); _st = 1
		1:
			var b = _game.base()
			if b != null and b.has_method("tutorial_ask_open") and b.tutorial_ask_open():
				b.decline_tutorial(); _wait = 30; _st = 2
			elif _f > 240:
				_flow.decline_tutorial(); _wait = 30; _st = 2
		2:
			if _flow.screen == GameFlow.Screen.META: return true
	return false


func _process(_d: float) -> bool:
	_f += 1
	if _flow == null:
		_flow = _game.flow
		return false
	if _f > 6000: L("超时 st %d" % _st); shot("timeout"); quit(1); return true
	if _wait > 0: _wait -= 1; return false
	if _st < 3:
		if _boot(): _st = 3
		return false
	match _st:
		3:
			var ids: Array = _flow.items.ids()
			var rng := RandomNumberGenerator.new()
			rng.seed = 430
			var defs := []
			for i in 30: defs.append(_flow.items.get_def(ids[rng.randi_range(0, ids.size() - 1)]))
			_flow.meta.grant_lossless(defs)
			_flow.save_meta(); _flow.meta.changed.emit()
			_game.base()._tab_btns["warehouse"].pressed.emit(); _wait = 40; _st = 4
		4:
			var wh = _game.base()._wh
			if wh != null: wh.tidy()
			_wait = 20; _st = 5
		5:
			shot("base_kind"); _press("Sort1"); _wait = 20; _st = 6
		6:
			shot("base_size"); _press("Sort2"); _wait = 20; _st = 7
		7:
			shot("base_rarity"); L("记住的排法 %d" % _flow.meta.tidy_sort)
			_flow.new_run(); _wait = 60; _st = 8
		8:
			var s = _game.base()
			if s != null and s.has_method("show_page"): s.show_page(1)
			if s != null and s.has_method("hide_preset_hint"): s.hide_preset_hint.call_deferred()     # 首次提示纸条 10 秒就收，截收了以后的
			_wait = 40; _st = 9
		9:
			shot("setup_page2"); _st = 99
		99:
			quit(0); return true
	return false
