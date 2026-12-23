extends SceneTree
## P07-1R 截图（隔离存档 `user://p07_1r_shot*`，候选开关在本工具里打开，不改设置文件）：自由模式真实新局（种子 38，奉大地，不跳开局选牌）
## → 1 开局大地质变选牌下的「用背包试摆」→ 2 试摆窗点最后一张牌 → 3 挪一件装备看变化 → 4 返回选牌（打印本局快照是否一致）
## → 5 本局有变化关窗后同一页写「请重新试摆」。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/pack_layout_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const T := preload("res://tests/ui/test_p07_1r_pack_layout.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "p07_1r_shot"
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _o := {}
var _panel: LevelPickPanel
var _w: P07EarthLayoutWindow
var _before := ""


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
	var p := "%s/p07_1r_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		_o = T.to_qual(root, PREFIX, TempLayers.EARTH, true, lang)
		_panel = _o["panel"]
		print("PANEL ", _panel != null)
		if _panel == null:
			quit(1)
			return true
	if _f == 25:
		shot("1_entry")
		_before = T.snapshot(_o["run"])
		_panel.layout_key.pressed.emit()
		_w = _panel.layout_window
		print("WINDOW ", _w != null)
		_w.look_card(_w.practice().cards.back())     # 最后一张（种子 38 是【支柱】，按件给随机增益）
	if _f == 45:
		shot("2_card")
		var bd := _w.practice().board
		var done := false
		for inst: ItemInstance in bd.items():
			if inst.def.is_bag or done or inst.def.id != &"shortsword":
				continue
			for y in bd.size.y:
				for x in range(bd.size.x - 1, -1, -1):
					if not done and Vector2i(x, y) != inst.origin and _w.move_piece(inst.uid, Vector2i(x, y)):
						done = true
		print("MOVED ", done)
	if _f == 65:
		shot("3_moved")
		_w.back_key.pressed.emit()
	if _f == 85:
		shot("4_back")
		print("SAME ", T.snapshot(_o["run"]) == _before)
		_panel.open_layout()
		var run: RunState = _o["run"]
		for inst: ItemInstance in run.board.items():
			if inst.def.id == &"whetstone":
				run.board.remove(inst.uid)     # 本局的东西动了
				break
	if _f == 105:
		shot("5_stale")
		R._free(_o["g"])
		Support.cleanup(PREFIX)
		quit(0)
	return false
