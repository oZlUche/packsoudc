extends SceneTree
## 441：事件结果页截图 —— 给了一件（金属旧物池按进阶十二抽），收获行有它、背包不自动打开；双击后进包、背包仍不开。参数 <outdir>
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
var out := ""
var _f := 0
var _screen: Control
var _run: RunState


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameDirector.fades_allowed = false


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		var c = NodeScreens._content()
		var kit: LoadoutDef = NodeScreens._kit(c)
		var f := Support.flow(c, "shot441")
		_run = f.begin(c.chapter, kit, 1)
		f.pick_spawn(_run.map.entry_ids[0])
		for inst in _run.storage.items():
			_run.storage.remove((inst as ItemInstance).uid)
		var detail := {"items": ["gilded_goblet"], "log": ["你清开碎石，把{item:gilded_goblet}放到脚边，余物滑入了更深的缝隙。"]}
		_run.events.event_resolved.emit(null, &"清开底座", detail)
		_screen = load("res://ui/game/event_screen.gd").new()
		_screen.flow = f
		_screen.font = UiPalette.cjk_font()
		_screen.size = Vector2(1600, 1000)
		root.add_child(_screen)
		_screen.open({"detail": detail, "outcome": "清开底座"})
	if _f == 40:
		root.get_texture().get_image().save_png("%s/1_result_no_bag.png" % out)
		var row = _screen.harvest_row()
		if row != null and not row.shown().is_empty():
			row.item_double_clicked.emit(row, row.shown()[0])
	if _f == 70:
		root.get_texture().get_image().save_png("%s/2_after_double_click.png" % out)
		print("bag_open=%s board_has=%s" % [_screen.bag_open(), _run.board.items().any(func(i): return (i as ItemInstance).def.id == &"gilded_goblet")])
		Support.cleanup("shot441")
		quit(0)
		return true
	return false
