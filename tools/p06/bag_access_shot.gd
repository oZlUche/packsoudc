extends SceneTree
## P06-2A 截图（隔离存档 `user://test_shotp06b_*`，试验开关在本工具里打开，不改设置文件）：
## 基地「仓库」页包架下面的【领取旧背包】→ 确认页 → 领过（键收起、包架上一只）→ 远征没结束时压灰写原因；
## 开局屏棋盘下的牺牲匣预告：空匣 → 装一件 → 两只匣（编号小的标 1）。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p06/bag_access_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "shotp06b"
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _game: Node
var _flow: GameFlow
var _screen: Node
var _box: ItemInstance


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
	var p := "%s/p06_bags_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _small() -> ItemDef:
	var ids: Array = _flow.items.ids()
	ids.sort()
	for id in ids:
		var d: ItemDef = _flow.items.get_def(id)
		if d != null and not d.is_bag and not d.is_commission() and MetaState.keeps(d) and d.shape != null and d.shape.cell_count() == 1:
			return d
	return null


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		Support.cleanup(PREFIX)
		_game = (load("res://ui/game/game.tscn") as PackedScene).instantiate()
		_game.save_path = String(Support.paths(PREFIX)["run"])
		_game.meta_path = String(Support.paths(PREFIX)["meta"])
		_game.settings_path = String(Support.paths(PREFIX)["settings"])
		root.add_child(_game)
		UiText.lang = lang
		_flow = _game.flow
		_flow.settings.p06_entrust = true
		for gch in _flow.chapters:
			if gch.grants_unlock != &"":
				_flow.meta.grant_unlock(gch.grants_unlock)
		_flow.show_meta()
	if _f == 12:
		_screen = _game.base()
		_screen.show_tab("warehouse")
	if _f == 18:
		shot("1_rack_key")
		_screen.show_old_pack()
	if _f == 24:
		shot("2_confirm")
		_screen.confirm_old_pack()
	if _f == 30:
		shot("3_claimed")
		_flow.meta.old_pack_claimed = false
		_flow.meta.rack.remove(_flow.meta.rack.first_of(P06BagAccess.OLD_PACK).uid)
		_flow.meta.departed_run = "run_busy"
		_screen.old_pack_claim().refresh()
	if _f == 36:
		shot("4_in_run")
		_flow.meta.departed_run = ""
		_flow.new_run()
	if _f == 44:
		_screen = _game.base()
		for gi in _screen._chapters.size():
			if _screen._chapters[gi].id == &"free_mode":
				_screen.choose_chapter(gi)
		_screen.close_guide()
		_screen.next_page()     # 第二页：棋盘
	if _f == 50:
		_screen.close_guide()
		var board: GridInventory = _screen.board
		_box = ItemInstance.create(_flow.items.get_def(&"sacrifice_box"))
		_box.uid = _flow.meta.allocate_uid()
		if not board.try_add(_box, true):
			for raw in board.items():
				if not (raw as ItemInstance).def.is_bag and not (raw as ItemInstance).is_pinned():
					board.remove((raw as ItemInstance).uid)
			board.try_add(_box, true)
	if _f == 56:
		shot("5_box_empty")
		var item := ItemInstance.create(_small())
		item.uid = _flow.meta.allocate_uid()
		for c in _box.absolute_cells(_box.def.shape.cells_rotated(_box.rotation)):
			if _screen.board.bag_at(c) == _box.uid and _screen.board.place(item, c, 0):
				break
	if _f == 62:
		shot("6_box_one")
		var second := ItemInstance.create(_flow.items.get_def(&"sacrifice_box"))
		second.uid = _flow.meta.allocate_uid()
		print("SECOND ", _screen.board.try_add(second, true))
	if _f == 68:
		shot("7_two_boxes")
		print("NOTE ", _screen.box_note_text())
		_game.queue_free()
		Support.cleanup(PREFIX)
		return true
	return false
