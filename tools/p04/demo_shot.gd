extends SceneTree
## P04-4（A10 前半）「试试留空」截图：新版废墟开局 → 真开一次普通搜索并结算 → 右下角入口卡 → 试试 → 演示窗（起点、放纱布、换挎包、展开详情）。
## xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p04/demo_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Demo := preload("res://tests/run/test_p04_demo.gd")
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _game: Node
var _flow: GameFlow
var _map: Node
var _win: Window
var _ids := {}


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	if a.size() > 1: lang = a[1]
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	GameDirector.fades_allowed = false
	var t := OS.get_environment("PACKSDC_TEXT_SIZE")
	if t != "":
		tier = t
		UiTheme.pinned_text_size = StringName(t)
		UiTheme.set_text_size(StringName(t))


func shot(n: String) -> void:
	var p := "%s/p04_demo_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		var c = NodeScreens._content()
		Support.cleanup("shotp04d")
		_game = (load("res://ui/game/game.tscn") as PackedScene).instantiate()
		_game.save_path = String(Support.paths("shotp04d")["run"])
		_game.meta_path = String(Support.paths("shotp04d")["meta"])
		_game.settings_path = String(Support.paths("shotp04d")["settings"])
		root.add_child(_game)
		UiText.lang = lang
		_flow = _game.flow
		_flow.chapters = [c.chapter] as Array[ChapterDef]
		_flow.meta.coach_seen.append(String(c.chapter.coach_for(&"map")))     # 地图讲解另有截图，这里先跳过
		var run := _flow.begin(c.chapter, NodeScreens._kit(c), 7)
		_map = _game.base()
		if _map.rules_open():
			_map.close_rules()
		if run.phase == RunState.Phase.PICK_SPAWN:
			_map.pick_spawn(run.map.entry_ids[0])
	if _f == 12:
		var lp = _map.level_pick_panel()
		if lp != null:
			lp.choose(0)
		var co = _map.coach()
		if co != null:
			co.queue_free()
	if _f == 15:
		var s := _flow.run
		Demo._search_once(s, preload("res://tests/run/test_p04_flow.gd")._search_node(s))
		print("OFFER ", _map.demo_offer() != null)
	if _f == 30:
		shot("1_offer")
		var card: EmptySlotOffer = _map.demo_offer()
		if card != null:
			print("CARD ", card.get_global_rect())
			card.try_button.pressed.emit()
	if _f == 40:
		var wins := Demo._windows(_map)
		print("WINS ", wins.size())
		if wins.is_empty():
			quit(1)
			return true
		_win = wins[0]
		_ids = EmptySlotDemo.uids(_win._run)
	if _f == 50:
		shot("2_start")
		_win.trial.move(_ids["filler"], Vector2i(2, 0), 0)
		_win._refresh()
	if _f == 60:
		shot("3_gauze")
		_win.trial.undo()
		_win.trial.move(_ids["satchel"], Vector2i.ZERO, 0)
		_win._refresh()
	if _f == 70:
		shot("4_satchel")
		_win._toggle()
	if _f == 80:
		shot("5_details")
		_win._finish()
	if _f == 90:
		shot("6_source")
		print("HANDLED ", EmptySlotDemo.handled(_flow.meta), " DONE ", EmptySlotDemo.done(_flow.meta))
		Support.cleanup("shotp04d")
		quit(0)
	return false
